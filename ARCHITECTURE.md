# TaskFlow — Architecture Document

## 1. Layering

```mermaid
flowchart TB
    subgraph Presentation
        Screens["Screens (Login, ProjectList, TaskDetail, ...)"]
        Controllers["Riverpod StateNotifier controllers\n(AuthController, ProjectListController, TaskListController, ...)"]
        ViewState["ViewState<T>\nInitial / Loading / Success / Empty / Error"]
    end

    subgraph Domain
        Entities["Entities\n(Project, Task, Session, AppUser, ...)"]
        RepoInterfaces["Repository interfaces\n(ProjectRepository, TaskRepository, AuthRepository, ...)"]
        Services["Pure services\n(TaskFilterService)"]
    end

    subgraph Data
        RepoImpls["Repository implementations"]
        DataSource["MockDataSource\n(in-memory JSON store)"]
        Models["DTO models (fromJson/toJson)"]
        Mappers["Entity mappers"]
    end

    subgraph Core
        DI["Riverpod providers.dart\n(composition root)"]
        NetSim["NetworkSimulator\n(delay / offline / forced errors)"]
        Storage["SecureStorageService / LocalCacheService"]
        Result["Result<T> = Ok | Err(Failure)"]
    end

    Screens --> Controllers
    Controllers --> ViewState
    Controllers --> RepoInterfaces
    RepoInterfaces -.implemented by.-> RepoImpls
    RepoImpls --> DataSource
    RepoImpls --> Mappers
    Mappers --> Models
    Mappers --> Entities
    DataSource --> NetSim
    RepoImpls --> Storage
    RepoImpls --> Result
    DI -.wires.-> Controllers
    DI -.wires.-> RepoImpls
```

Dependencies point inward only: **presentation → domain ← data**. The
domain layer (entities, repository interfaces, `TaskFilterService`) has no
import of Flutter, Riverpod, or `dart:convert` — it is plain Dart. This is
what makes "swap the mock data source for a real HTTP client" a data-layer
change only: a new `RemoteDataSource` + repository implementation would
satisfy the same interfaces (`ProjectRepository`, `TaskRepository`, …) that
controllers already depend on.

## 2. State management

Every list/detail screen is backed by a `StateNotifier<ViewState<T>>`
(`lib/presentation/common/view_state.dart`):

```
ViewState<T>
├── ViewInitial<T>
├── ViewLoading<T>
├── ViewSuccess<T>(data, isStale)
├── ViewEmpty<T>
└── ViewError<T>(message)
```

Controllers are the *only* place that talks to a repository. A screen's
`build()` does one `ref.watch(someControllerProvider(id))` and a Dart 3
`switch` expression over the five cases — no `setState`, no business logic,
no direct data access in a widget. Mutating actions (create/update/delete/
assign) live on the controller too, and each one reloads the underlying
list on success so the UI reflects the latest server-confirmed state
rather than being optimistically patched client-side.

`.family` providers key each controller by id (`projectId`, `taskId`, org
id, user id), so navigating to a different project/task gets its own
controller instance and its own `ViewState` lifecycle — no stale state
leaking between screens.

## 3. Data layer

`MockDataSource` (interface) / `MockLocalDataSource` (implementation) loads
`assets/mock_data/TaskFlow-MockData.json` once and keeps typed, mutable
in-memory lists — one per top-level JSON key. It exposes plain
method-call CRUD (`getProjects(orgId)`, `createTask(...)`,
`markNotificationRead(id)`, …) with no hint anywhere in its public API that
the data comes from a JSON asset rather than an HTTP endpoint.

Two "network-shaped" hooks are threaded through every call:

- `simulateNetwork()` — offline check → artificial 300–800ms delay →
  forced-error check. Used by all project/task/notification calls.
- `simulateAuthNetwork()` — same delay/forced-error behavior, but skips the
  offline check (a login screen should stay reachable while "offline").

Repository implementations (`ProjectRepositoryImpl`, `TaskRepositoryImpl`,
…) catch the specific exceptions these hooks throw
(`OfflineException`, `NetworkTimeoutException`, `NotFoundException`,
`ValidationException`) and translate them into typed `Failure`s returned
inside a `Result<T>` (`Ok`/`Err`) — the repository interface's return type
never changes based on where the data actually comes from.

DTO models (`ProjectModel`, `TaskModel`, …) own `fromJson`/`toJson` and are
mapped to domain entities (`Project`, `Task`, …) via extension methods in
`lib/data/mappers/entity_mappers.dart`, keeping "shape of the wire format"
separate from "shape the rest of the app reasons about."

## 4. Simulated auth flow

```mermaid
sequenceDiagram
    participant UI as LoginScreen
    participant AC as AuthController
    participant AR as AuthRepositoryImpl
    participant DS as MockDataSource
    participant SS as SecureStorage

    UI->>AC: login(email, password)
    AC->>AR: login(email, password)
    AR->>DS: getTestCredentials()
    DS-->>AR: List<TestCredentialModel>
    AR->>AR: match email+password
    AR->>DS: getLoginResponseTemplate()
    AR->>AR: derive SessionTokens (now + expires_in)
    AR->>SS: write(session envelope)
    AR-->>AC: Ok(Session)
    AC-->>UI: AuthAuthenticated(session)
    Note over AC: starts 15s periodic timer

    loop every 15s while authenticated
        AC->>AC: session.isAccessTokenExpired?
        AC->>AR: refreshSession(session) (only if expired)
        AR->>SS: read + rewrite envelope with new access token
        AR-->>AC: Ok(new Session)
    end
```

Access tokens are treated as expired 15 minutes after issuance
(`access_token_expires_in_seconds` from the mock JSON); refresh tokens
after 7 days. Restoring a session on app launch (`AuthController._restoreSession`)
reads secure storage directly — no simulated network call — and triggers an
immediate refresh if the access token already expired while the app was
closed. If the *refresh* token has also expired, the session is discarded
and the user is routed to Login.

## 5. Local storage

| Data | Mechanism | Why |
|---|---|---|
| Access/refresh tokens, org id, role | `flutter_secure_storage` | Tokens are sensitive; never in SharedPreferences or plaintext files. Passwords are never persisted anywhere. |
| Last-loaded project/task JSON (offline cache) | `SharedPreferences` (`LocalCacheService`) | Non-sensitive, needs to survive process restart, simple key/value is sufficient. |
| Debug toggles (offline, error simulation) | In-memory (`NetworkSimulator` singleton) mirrored into Riverpod state | Reviewer-only controls; deliberately *not* persisted so every fresh run starts online with no forced errors. |

## 6. Error handling

`Failure` is a sealed class (`NetworkTimeoutFailure`, `NotFoundFailure`,
`ValidationFailure`, `UnauthorizedFailure`, `OfflineFailure`,
`AuthenticationFailure`, `UnknownFailure`). Repositories never throw across
their public API — they return `Result<T>` — so every controller can
handle a closed set of outcomes with `result.when(ok: ..., err: ...)`
without a `try/catch` in the presentation layer. `ViewState.ViewError`
carries `failure.message`, which is what screens display directly (plus a
Retry button wired back to the controller's `load()`/`refresh()`).

## 7. Navigation

Root-level navigation in `app.dart` is driven entirely by `AuthState`: a
`switch` picks Splash / Login / HomeShell based on the current auth state,
so logging out — which sets `AuthState` to `AuthUnauthenticated` — instantly
unmounts every authenticated screen; there's no route guard to forget to
add. Within `HomeShell`, an `IndexedStack` + `NavigationBar` hosts Dashboard
/ Projects / Notifications / Profile; deeper navigation (project → tasks →
task detail → edit) uses standard `Navigator.push` with `MaterialPageRoute`.

## 8. Key decisions & trade-offs

- **Riverpod over Bloc/Provider**: `.family` providers give per-entity
  controller instances for free, and `ProviderScope` overrides make
  dependency substitution in tests trivial without a separate service
  locator.
- **In-memory mutable data source, not a re-written JSON file**: mutations
  persist for the process lifetime (matching "no persistence to a real
  backend required" in the brief) without the complexity/fragility of
  rewriting a bundled asset from within the app sandbox.
- **Result<T> instead of exceptions crossing the repository boundary**:
  keeps `ViewState` mapping mechanical and makes every possible outcome of
  a repository call visible in its return type.
- **Authorization enforced in the repository, not the controller**: the
  assignment explicitly asks that a non-admin calling the underlying action
  directly (bypassing the UI) still be rejected — putting the check in
  `ProjectRepositoryImpl`/`TaskRepositoryImpl` means it can't be
  accidentally bypassed by a future screen that forgets to check
  `session.isAdmin` before showing a button.

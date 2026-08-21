# TaskFlow (Mock Data Edition)

A lightweight project-management mobile app: organizations, projects, tasks,
role-based task assignment, and simulated authentication — built entirely
against a bundled mock JSON dataset (no live backend), per the assignment
brief.

## Contents

- [Overview & architecture](#overview--architecture)
- [Folder structure](#folder-structure)
- [State management](#state-management)
- [Mock data layer](#mock-data-layer)
- [Auth / token flow](#auth--token-flow-simulated)
- [Authorization rules](#authorization-rules)
- [Offline simulation](#offline-simulation)
- [Local setup](#local-setup)
- [Testing](#testing)
- [Triggering simulated errors/offline (for reviewers)](#triggering-simulated-errorsoffline-for-reviewers)
- [Test credentials](#test-credentials)
- [Known limitations & trade-offs](#known-limitations--trade-offs)

## Overview & architecture

The app follows a layered/clean architecture with one-way dependencies:

```
presentation  →  domain  →  data
   (UI,           (entities,   (models, mock data source,
   Riverpod        repository   repository implementations,
   controllers)    interfaces)  mappers)
```

- **presentation/** — screens, reusable widgets, and Riverpod
  `StateNotifier` controllers. Widgets never read data directly; they only
  read `ViewState<T>` from a controller and call controller methods.
- **domain/** — pure Dart: entities (`Project`, `Task`, `Session`, …),
  repository *interfaces*, and small business-logic services
  (`TaskFilterService`). Nothing here knows about JSON, Riverpod, or Flutter
  widgets.
- **data/** — DTO models with `fromJson`/`toJson`, the `MockDataSource`
  (reads/writes the bundled JSON asset in memory), repository
  *implementations* of the domain interfaces, and mappers from DTOs to
  entities.

This split means the mock data source is the *only* class that knows data
lives in a JSON asset. Swapping it for a real backend later would mean
writing a new `RemoteDataSource` behind the same `MockDataSource`-shaped
contract and wiring a new repository implementation — the domain and
presentation layers would not change.

Dependency injection is done via Riverpod `Provider`s in
`lib/core/di/providers.dart`, which wire concrete implementations to their
interfaces. Screens/controllers depend on the interfaces
(`ProjectRepository`, `TaskRepository`, …), never the concrete classes —
which is what makes it possible to override them with fakes in tests
without touching production code.

## Folder structure

```
lib/
  core/
    di/providers.dart          Riverpod provider graph (composition root)
    error/                     Failure + Exception types
    network/network_simulator.dart   Artificial delay / offline / forced-error toggle
    storage/                   Secure storage + SharedPreferences wrappers
    utils/                     Result<T> (Ok/Err), validators
  domain/
    entities/                  Pure business objects (Project, Task, Session, ...)
    repositories/               Abstract repository interfaces
    services/task_filter_service.dart   Pure task-filtering logic
  data/
    datasources/mock_local_data_source.dart   In-memory mock "API"
    models/                    JSON DTOs (OrganizationModel, TaskModel, ...)
    mappers/                   DTO -> domain entity mapping
    repositories/               Repository implementations
  presentation/
    auth/                      Login, Register, AuthController/AuthState
    splash/                    Splash / session-check screen
    home/                      Dashboard + bottom-nav shell
    projects/                  Project list/detail, create/edit dialog
    tasks/                     Task list/detail, create/edit, filter, assign sheets
    users/                     Org member list controller
    notifications/             Notification inbox (bonus)
    profile/                   Profile + reviewer debug tools (offline/error toggles)
    common/                    Shared ViewState, widgets (loading/empty/error/etc.)
  app.dart                     Root MaterialApp + auth-state-based routing
  main.dart                    Composition root / entry point
assets/mock_data/TaskFlow-MockData.json
test/
  unit/                        Repository, validator, and filter-logic tests
  widget/                      Screen-level widget tests
  fakes/                       In-memory fake repositories used by widget/integration tests
integration_test/app_test.dart Full user-flow tests
```

## State management

**Riverpod** (`StateNotifier` + `StateNotifierProvider`), chosen for:
compile-time-safe DI, first-class support for `.family` providers (one
controller instance per project/task id), and easy provider overriding in
tests without a service locator.

Every list/detail controller exposes the same generic state shape
(`lib/presentation/common/view_state.dart`):

```
ViewState<T>
├── ViewInitial
├── ViewLoading
├── ViewSuccess(data, isStale)
├── ViewEmpty
└── ViewError(message)
```

Screens pattern-match on this with a `switch` expression and render the
matching state widget (`LoadingView`, `EmptyStateView`, `ErrorStateView`, or
the real content). No widget calls a repository directly, and no widget
contains branching business logic beyond "which state am I in."

## Mock data layer

`assets/mock_data/TaskFlow-MockData.json` is bundled as a Flutter asset and
parsed once by `MockLocalDataSource` into typed, in-memory lists (one per
top-level JSON key). All reads/writes for the lifetime of the app process go
through this in-memory copy — nothing is written back to the asset file, so
a hot restart resets the data to the shipped mock state (see
[Known limitations](#known-limitations--trade-offs)).

Every call from a repository into the data source funnels through
`MockDataSource.simulateNetwork()` (or `simulateAuthNetwork()` for auth
calls, which skip the offline check), which:

1. Throws `OfflineException` if the offline toggle is on (auth calls are
   exempt).
2. Awaits an artificial 300–800ms delay, so every loading state is visible
   even on a fast connection.
3. Throws a forced `NotFoundException` / `NetworkTimeoutException` /
   `ValidationException` if the reviewer has turned on error simulation.

Repositories catch these specific exceptions and map them to typed
`Failure`s (`NetworkTimeoutFailure`, `NotFoundFailure`, `ValidationFailure`,
`UnauthorizedFailure`, `OfflineFailure`) returned as `Result<T>` — never
thrown across the repository boundary — so the presentation layer can
`switch`/`when` on a closed set of outcomes.

## Auth / token flow (simulated)

- **Login** matches the entered email/password against
  `auth_mock.test_credentials` (read through the data layer, never
  hardcoded in a widget). On success, a token pair is derived from
  `auth_mock.mock_login_response`, given real expiry timestamps
  (`now + access_token_expires_in_seconds`, `now + refresh_token_expires_in_seconds`),
  and persisted via `flutter_secure_storage` — **passwords are never
  stored**, and tokens are never written to logs.
- **Register** creates a new user + `org_member` row in memory only (per
  the brief), then logs the new user in as a `member` of the chosen org.
- **Session restore** (splash screen) reads the persisted token envelope
  from secure storage without any "network" call. If the refresh token has
  expired, the session is cleared and the user lands on Login.
- **Token refresh**: `AuthController` starts a 15-second periodic timer
  while authenticated; each tick checks `session.isAccessTokenExpired` and,
  if the 15-minute access token has actually expired, calls
  `AuthRepository.refreshSession`, which mints a new access token/expiry
  and re-persists it. A reviewer doesn't have to wait 15 real minutes to see
  this — see the trigger instructions below.
- **Logout** deletes the persisted session and the router (in `app.dart`,
  driven by `AuthState`) immediately falls back to the Login screen,
  blocking all authenticated routes.

## Authorization rules

Enforced in the **repository layer**, not just the UI, so a non-admin
calling the method directly (simulating a deep link) is still rejected:

- `ProjectRepository.deleteProject` checks the requesting user's
  `org_members` role for that project's org and returns
  `UnauthorizedFailure` unless it's `org_admin`. Covered by
  `test/unit/project_authorization_test.dart`.
- `TaskRepository.assignUser` checks that the candidate user is actually an
  `org_members` row for the task's org, returning `ValidationFailure`
  otherwise — independent of whatever the UI's member picker already
  filtered. Covered by `test/unit/task_assignment_test.dart`.

## Offline simulation

- Every successful `getProjects`/`getTasksByProject` call caches the raw
  JSON response in `SharedPreferences` (`LocalCacheService`).
- Toggling **Simulate offline** in Profile & Settings flips
  `NetworkSimulator.instance.isOffline`. The next read throws
  `OfflineException`; the repository catches it and returns the last cached
  page wrapped in `OfflineAware(data, isStale: true)` if one exists,
  otherwise `OfflineFailure`.
- Screens that receive `isStale: true` show an `OfflineBanner` ("You're
  offline — showing the last data that was loaded.") above the list, and
  pull-to-refresh remains available to retry.

## Local setup

**Flutter 3.44.8 · Dart 3.12.2** (stable channel). Any recent stable Flutter
3.x should work.

```bash
flutter pub get
flutter run                 # run on a connected device/emulator
flutter test                # unit + widget tests
flutter test integration_test/app_test.dart   # integration tests
flutter build apk --release # release APK
```

No `.env` file, secrets, or backend URL configuration is needed — the app
runs immediately after `flutter pub get`.

## Testing

- **Unit** (`test/unit/`): validators, `TaskFilterService` filtering logic,
  `AuthRepositoryImpl` (login/register/restore/refresh/logout against the
  real bundled asset + an in-memory secure storage fake), and the
  authorization/assignment business rules above.
- **Widget** (`test/widget/`): login form validation, `TaskListScreen`
  rendering all four states (loading/empty/error/success) via
  `test/fakes/FakeTaskRepository`, and a task-status-update interaction
  test.
- **Integration** (`integration_test/app_test.dart`): login flow (success +
  failure), project listing, task listing, create task, update task, and
  task assignment — driven through the real widget tree with fake
  repositories injected via `ProviderScope` overrides, so they don't depend
  on execution order, plugins, or a real network connection.

Fakes live in `test/fakes/` and implement the same domain repository
interfaces as production code, so widget/integration tests exercise real
controllers and real screens against controlled, deterministic data.

## Triggering simulated errors/offline (for reviewers)

Open **Profile → Reviewer / debug tools**:

- **Simulate offline** switch — flips the app into the offline state
  described above. Turn it on *after* opening a project/task list once, so
  there's cached data to fall back to.
- **Simulate an error** dropdown — forces the *next* (and all subsequent,
  until turned off) data-layer calls to raise:
  - **Simulated 404** — `NotFoundFailure` (e.g. try opening a task or
    project again with this on).
  - **Simulated network timeout** — `NetworkTimeoutFailure`.
  - **Simulated validation error** — `ValidationFailure` (visible when
    creating/editing a project or task).
- **Expire access token now (demo refresh)** — forces the persisted access
  token to look expired and immediately triggers the mock refresh flow, so
  you can see a new token get issued without waiting 15 minutes.

## Test credentials

All passwords: `Password123!`

| Org | Role | Email |
|---|---|---|
| Nimbus Digital (Org A) | org_admin | `ava.admin@nimbusdigital.test` |
| Nimbus Digital (Org A) | member | `marcus.member@nimbusdigital.test` |
| Harborlight Studios (Org B) | org_admin | `daniel.admin@harborlightstudios.test` |
| Harborlight Studios (Org B) | member | `elena.member@harborlightstudios.test` |

Log in as an Org A admin vs. member to see the delete-project authorization
rule in action (the member's delete attempt is rejected by the repository).

## Known limitations & trade-offs

- **No persistence across process restart for mutations.** Created/edited
  projects and tasks live in the `MockLocalDataSource`'s in-memory lists,
  which reset on a full app restart (not just hot reload). Only the last
  *read* project/task list is persisted (for offline viewing). Persisting
  mutations too was judged out of scope for a mock data layer whose main
  purpose is to look and behave like a real API.
- **Comments** (`comments` in the mock JSON) are parsed and mapped but have
  no dedicated UI — not called out as a required screen or feature, so it
  was deprioritized in favor of the required auth/projects/tasks/assignment
  flows.
- **Notifications** are implemented (list + tap-to-navigate) since the
  brief calls this out as bonus polish, not because it was required.
- **Biometric unlock and automatic idle-timeout** (both explicitly listed
  as bonus) were not implemented, to keep scope focused on the required
  items plus the offline/error simulation and testing requirements.
- **No tablet-specific layout or dark-mode toggle UI**; the app does
  respect the system dark theme (a `darkTheme` is registered in
  `MaterialApp`), but there's no in-app override.
- **Project org-scoping** assumes one org per session (matching the mock
  data and the brief); multi-org membership per user isn't modeled.

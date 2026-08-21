import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/presentation/auth/login_screen.dart';

import '../fakes/fake_auth_repository.dart';

Widget _wrap(Widget child, FakeAuthRepository repo) {
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('shows validation errors when submitting an empty form', (tester) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });

  testWidgets('shows an error for a malformed email', (tester) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_email_field')), 'not-an-email');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'Password123!');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('shows a snackbar with the failure message on invalid credentials', (tester) async {
    final repo = FakeAuthRepository()..failNextLogin = true;
    await tester.pumpWidget(_wrap(const LoginScreen(), repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_email_field')), 'ava.admin@nimbusdigital.test');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'Password123!');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
  });

  testWidgets('valid credentials do not show a validation error', (tester) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_email_field')), 'ava.admin@nimbusdigital.test');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'Password123!');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsNothing);
    expect(find.text('Password is required.'), findsNothing);
  });
}

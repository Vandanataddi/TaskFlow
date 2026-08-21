// Smoke test: the app boots to the splash screen without throwing.
//
// The full auth/projects/tasks flows are covered by the widget and
// integration tests under test/widget and test/integration, which override
// the repository providers with fakes instead of hitting the real asset
// bundle + secure storage plugin.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/app.dart';
import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/core/storage/secure_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App boots to the splash/login screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          secureStorageServiceProvider.overrideWithValue(InMemorySecureStorageService()),
        ],
        child: const TaskFlowApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

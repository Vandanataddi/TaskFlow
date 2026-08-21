import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/presentation/auth/auth_controller.dart';
import 'package:flutter_application/presentation/auth/auth_state.dart';
import 'package:flutter_application/presentation/auth/login_screen.dart';
import 'package:flutter_application/presentation/home/home_shell.dart';
import 'package:flutter_application/presentation/splash/splash_screen.dart';
import 'package:flutter_application/presentation/theme/app_theme.dart';

class TaskFlowApp extends ConsumerWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: switch (authState) {
        AuthInitial() || AuthCheckingSession() => const SplashScreen(),
        AuthAuthenticated() => const HomeShell(),
        AuthLoading() || AuthUnauthenticated() => const LoginScreen(),
      },
    );
  }
}

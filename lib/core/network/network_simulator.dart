import 'dart:math';

import 'package:flutter_application/core/error/exceptions.dart';

/// Debug toggle for the kind of error the mock data layer should raise on
/// its next call(s). Surfaced in the Profile/Settings screen so reviewers
/// can demonstrate error-handling UI without touching source code.
enum SimulatedErrorMode { none, notFound, timeout, validation }

/// Centralises the "network-ish" behaviour of the mock data layer:
/// artificial latency, forced error injection, and an offline switch.
///
/// This is intentionally the *only* place that knows about simulated
/// delay/errors/offline so the rest of the data layer reads like a real
/// networking client and could be swapped for one later.
class NetworkSimulator {
  NetworkSimulator._internal();
  static final NetworkSimulator instance = NetworkSimulator._internal();

  final Random _random = Random();

  bool isOffline = false;
  SimulatedErrorMode errorMode = SimulatedErrorMode.none;

  /// Artificial latency so loading states are demonstrable (300-800ms).
  Future<void> simulateDelay() async {
    final ms = 300 + _random.nextInt(500);
    await Future<void>.delayed(Duration(milliseconds: ms));
  }

  /// Throws when offline. Call sites decide whether to fall back to cache.
  void throwIfOffline() {
    if (isOffline) {
      throw const OfflineException();
    }
  }

  /// Throws the currently configured simulated error, if any. This is a
  /// one-shot mechanism for validation errors triggered by a specific
  /// input, but the debug toggle (errorMode) persists until changed so it
  /// can be exercised repeatedly by reviewers.
  void maybeThrowSimulatedError() {
    switch (errorMode) {
      case SimulatedErrorMode.none:
        return;
      case SimulatedErrorMode.notFound:
        throw const NotFoundException('Simulated 404 — resource not found.');
      case SimulatedErrorMode.timeout:
        throw const NetworkTimeoutException('Simulated network timeout.');
      case SimulatedErrorMode.validation:
        throw const ValidationException('Simulated validation error from the server.');
    }
  }
}

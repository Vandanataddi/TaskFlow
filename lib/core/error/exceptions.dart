/// Exceptions thrown by the data-source layer. The repository layer
/// catches these and maps them to [Failure]s for the rest of the app.
class NetworkTimeoutException implements Exception {
  final String message;
  const NetworkTimeoutException([this.message = 'Simulated network timeout.']);
}

class NotFoundException implements Exception {
  final String message;
  const NotFoundException([this.message = 'Resource not found.']);
}

class ValidationException implements Exception {
  final String message;
  const ValidationException(this.message);
}

class UnauthorizedException implements Exception {
  final String message;
  const UnauthorizedException([this.message = 'Not authorized.']);
}

class OfflineException implements Exception {
  final String message;
  const OfflineException([this.message = 'Device is offline.']);
}

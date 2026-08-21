/// Business-level failures surfaced to the presentation layer.
///
/// Kept independent of any transport so this layer would not need to
/// change if the mock data source were later replaced with real HTTP calls.
sealed class Failure {
  final String message;
  const Failure(this.message);
}

class NetworkTimeoutFailure extends Failure {
  const NetworkTimeoutFailure([super.message = 'Simulated network timeout. Please try again.']);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'The requested resource was not found.']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'You do not have permission to perform this action.']);
}

class AuthenticationFailure extends Failure {
  const AuthenticationFailure(super.message);
}

class OfflineFailure extends Failure {
  const OfflineFailure([super.message = 'You are offline. Showing the last data available.']);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong. Please try again.']);
}

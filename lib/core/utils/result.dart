import 'package:flutter_application/core/error/failures.dart';

/// A small Either-style result type so repository calls can return either
/// data or a [Failure] without throwing across layers.
sealed class Result<T> {
  const Result();

  R when<R>({
    required R Function(T data) ok,
    required R Function(Failure failure) err,
  }) {
    final self = this;
    if (self is Ok<T>) return ok(self.data);
    if (self is Err<T>) return err(self.failure);
    throw StateError('Unreachable');
  }

  bool get isOk => this is Ok<T>;

  T? get dataOrNull => this is Ok<T> ? (this as Ok<T>).data : null;
  Failure? get failureOrNull => this is Err<T> ? (this as Err<T>).failure : null;
}

class Ok<T> extends Result<T> {
  final T data;
  const Ok(this.data);
}

class Err<T> extends Result<T> {
  final Failure failure;
  const Err(this.failure);
}

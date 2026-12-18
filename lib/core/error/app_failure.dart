sealed class AppFailure {
  const AppFailure(this.message);
  final String message;
}

final class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

final class SimulationFailure extends AppFailure {
  const SimulationFailure(super.message);
}

sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppFailure error;
}

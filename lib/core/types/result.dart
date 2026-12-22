sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;
  bool get isErr => this is Err<T, E>;

  R fold<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) {
    return switch (this) {
      Ok(value: final value) => ok(value),
      Err(err: final val) => err(val),
    };
  }

  E unwrapError() {
    return switch (this) {
      Ok() => throw StateError('Called unwrapError() on Ok'),
      Err(err: final val) => val,
    };
  }

  T unwrap() {
    return switch (this) {
      Ok(value: final val) => val,
      Err(err: final val) => throw StateError('Called unwrap() on Err: $val'),
    };
  }

  T unwrapOr(T fallback) {
    return switch (this) {
      Ok(value: final val) => val,
      Err() => fallback,
    };
  }

  void onResult({
    required void Function(E err) onErr,
    required void Function(T val) onOk,
  }) => switch (this) {
    Ok<T, E>(value: final val) => onOk(val),
    Err<T, E>(err: final err) => onErr(err),
  };
}

class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);
  final T value;
}

class Err<T, E> extends Result<T, E> {
  const Err(this.err);
  final E err;
}

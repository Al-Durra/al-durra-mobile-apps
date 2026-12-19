/// One status per async operation on a state (technique §3).
enum BaseStatus { initial, loading, success, error, empty }

extension BaseStatusX on BaseStatus {
  bool get isInitial => this == BaseStatus.initial;
  bool get isLoading => this == BaseStatus.loading;
  bool get isSuccess => this == BaseStatus.success;
  bool get isError => this == BaseStatus.error;
  bool get isEmpty => this == BaseStatus.empty;

  /// Loaded, with or without results.
  bool get isDone => this == BaseStatus.success || this == BaseStatus.empty;

  T when<T>({
    required T Function() initial,
    required T Function() loading,
    required T Function() success,
    required T Function() error,
    T Function()? empty,
  }) {
    switch (this) {
      case BaseStatus.initial:
        return initial();
      case BaseStatus.loading:
        return loading();
      case BaseStatus.success:
        return success();
      case BaseStatus.error:
        return error();
      case BaseStatus.empty:
        return (empty ?? success)();
    }
  }
}

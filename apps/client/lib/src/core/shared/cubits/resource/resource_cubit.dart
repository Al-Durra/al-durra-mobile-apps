import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// One read-only resource (a store page): load, keep it on a failed refresh.
class ResourceCubit<T> extends Cubit<ResourceState<T>> {
  ResourceCubit(this._fetch) : super(ResourceState<T>());

  final Future<Result<T, Failure>> Function() _fetch;

  @override
  void emit(ResourceState<T> state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(ResourceState<T>(status: BaseStatus.loading, data: state.data));
    final result = await _fetch();
    result.when(
      (data) => emit(ResourceState<T>(status: BaseStatus.success, data: data)),
      (failure) => emit(
        ResourceState<T>(
          status: silent && state.data != null ? BaseStatus.success : BaseStatus.error,
          data: state.data,
          errorMessage: failure.message,
          notFound: failure is NotFoundFailure,
        ),
      ),
    );
  }
}

class ResourceState<T> extends Equatable {
  const ResourceState({this.status = BaseStatus.initial, this.data, this.errorMessage, this.notFound = false});

  final BaseStatus status;
  final T? data;
  final String? errorMessage;
  final bool notFound;

  @override
  List<Object?> get props => [status, data, errorMessage, notFound];
}

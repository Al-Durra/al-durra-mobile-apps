import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repositories/app_repository.dart';

part 'app_config_state.dart';

/// `GET /config`: store details, sign-in methods, and whether this version may run.
class AppConfigCubit extends Cubit<AppConfigState> {
  AppConfigCubit({AppRepository? repository}) : _repo = repository ?? AppRepository(), super(const AppConfigState());

  final AppRepository _repo;

  @override
  void emit(AppConfigState state) {
    if (!isClosed) super.emit(state);
  }

  /// A failed load keeps the defaults: browsing must not wait on the config.
  Future<void> load() async {
    emit(state.copyWith(status: BaseStatus.loading));
    final result = await _repo.config(platform: AppInfo.platform);
    result.when(
      (config) => emit(
        state.copyWith(
          status: BaseStatus.success,
          config: config,
          updateRequired: config.updateRequired || state.updateRequired,
          storeUrl: config.storeUrl,
        ),
      ),
      (failure) => emit(state.copyWith(status: BaseStatus.error)),
    );
  }

  /// Another server: its config replaces all of this one's.
  void reset() => emit(const AppConfigState());

  /// Any 426, from any request (ConfigurationInterceptor).
  void requireUpdate(String? storeUrl) =>
      emit(state.copyWith(updateRequired: true, storeUrl: storeUrl ?? state.storeUrl));
}

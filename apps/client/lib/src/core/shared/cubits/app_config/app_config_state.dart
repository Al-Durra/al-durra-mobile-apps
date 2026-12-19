part of 'app_config_cubit.dart';

class AppConfigState extends Equatable {
  const AppConfigState({
    this.status = BaseStatus.initial,
    this.config = AppConfig.empty,
    this.updateRequired = false,
    this.storeUrl,
  });

  final BaseStatus status;
  final AppConfig config;
  final bool updateRequired;
  final String? storeUrl;

  StoreInfo get store => config.store;

  AppConfigState copyWith({BaseStatus? status, AppConfig? config, bool? updateRequired, String? storeUrl}) =>
      AppConfigState(
        status: status ?? this.status,
        config: config ?? this.config,
        updateRequired: updateRequired ?? this.updateRequired,
        storeUrl: storeUrl ?? this.storeUrl,
      );

  @override
  List<Object?> get props => [status, config, updateRequired, storeUrl];
}

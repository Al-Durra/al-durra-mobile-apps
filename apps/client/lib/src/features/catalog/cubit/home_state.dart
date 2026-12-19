part of 'home_cubit.dart';

class HomeState extends Equatable {
  const HomeState({this.status = BaseStatus.initial, this.data, this.errorMessage});

  final BaseStatus status;
  final HomeData? data;
  final String? errorMessage;

  HomeState copyWith({BaseStatus? status, HomeData? data, String? errorMessage}) =>
      HomeState(status: status ?? this.status, data: data ?? this.data, errorMessage: errorMessage);

  @override
  List<Object?> get props => [status, data, errorMessage];
}

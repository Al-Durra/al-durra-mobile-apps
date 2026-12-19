part of 'session_cubit.dart';

enum SessionStatus { unknown, signedOut, signedIn }

class SessionState extends Equatable {
  const SessionState({this.status = SessionStatus.unknown, this.driver});

  final SessionStatus status;

  /// Null while signed in only when `/driver/me` couldn't be read at launch.
  final DriverModel? driver;

  bool get isSignedIn => status == SessionStatus.signedIn;

  SessionState copyWith({SessionStatus? status, DriverModel? driver}) =>
      SessionState(status: status ?? this.status, driver: driver ?? this.driver);

  @override
  List<Object?> get props => [status, driver];
}

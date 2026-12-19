part of 'session_cubit.dart';

enum SessionStatus { unknown, guest, signedIn }

class SessionState extends Equatable {
  const SessionState({this.status = SessionStatus.unknown, this.user});

  final SessionStatus status;

  /// Null while signed in only when `/me` couldn't be read at launch.
  final UserModel? user;

  bool get isSignedIn => status == SessionStatus.signedIn;
  bool get isGuest => status == SessionStatus.guest;

  SessionState copyWith({SessionStatus? status, UserModel? user}) =>
      SessionState(status: status ?? this.status, user: user ?? this.user);

  @override
  List<Object?> get props => [status, user];
}

import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../core/helpers/identity_proof.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../../../core/shared/models/user_model.dart';
import '../data/repositories/auth_repository.dart';

/// What the auth screens are waiting on.
enum AuthAction { none, login, twoFactor, sendCode, verifyCode, register, resetLink, resetPassword }

class AuthState extends Equatable {
  const AuthState({
    this.action = AuthAction.none,
    this.status = BaseStatus.initial,
    this.failure,
    this.verificationToken,
    this.needsCode = false,
  });

  final AuthAction action;
  final BaseStatus status;
  final Failure? failure;

  /// From a checked code; spent by the next call.
  final String? verificationToken;

  /// The password was right and the account asks for a code from its app.
  final bool needsCode;

  bool busy(AuthAction a) => action == a && status.isLoading;
  bool get isBusy => status.isLoading;
  bool done(AuthAction a) => action == a && status.isSuccess;

  @override
  List<Object?> get props => [action, status, failure, verificationToken, needsCode];
}

/// One flow's calls (sign in, register, reset). Screen-scoped; the session
/// itself lives in [SessionCubit].
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({AuthRepository? repository, SessionCubit? session})
    : _repo = repository ?? AuthRepository(),
      _session = session ?? GetIt.I<SessionCubit>(),
      super(const AuthState());

  final AuthRepository _repo;
  final SessionCubit _session;

  /// Waiting for the code. In memory only, and never in [AuthState].
  TwoFactorChallenge? _challenge;

  @override
  void emit(AuthState state) {
    if (!isClosed) super.emit(state);
  }

  void _start(AuthAction action) =>
      emit(AuthState(action: action, status: BaseStatus.loading, verificationToken: state.verificationToken));

  void _fail(AuthAction action, Failure failure) => emit(
    AuthState(action: action, status: BaseStatus.error, failure: failure, verificationToken: state.verificationToken),
  );

  void _succeed(AuthAction action, {String? token}) =>
      emit(AuthState(action: action, status: BaseStatus.success, verificationToken: token ?? state.verificationToken));

  void clearError() {
    if (state.failure != null) emit(AuthState(verificationToken: state.verificationToken));
  }

  Future<void> login({required String login, required String password}) async {
    if (state.isBusy) return;
    _start(AuthAction.login);
    final result = await _repo.login(login: login, password: password);
    await result.when((step) async {
      switch (step) {
        case TwoFactorChallenge():
          _challenge = step;
          emit(const AuthState(action: AuthAction.login, status: BaseStatus.success, needsCode: true));
        case AuthSession():
          await _session.signedIn(step);
          _succeed(AuthAction.login);
      }
    }, (failure) async => _fail(AuthAction.login, failure));
  }

  /// The code after the password. `twoFactor.challengeExpired` ends the wait.
  Future<void> twoFactor(SecondFactor factor) async {
    final challenge = _challenge;
    if (state.isBusy || challenge == null) return;
    _start(AuthAction.twoFactor);
    final result = await _repo.twoFactor(challenge: challenge, factor: factor);
    await result.when(
      (session) async {
        _challenge = null;
        await _session.signedIn(session);
        _succeed(AuthAction.twoFactor);
      },
      (failure) async {
        if (failure.hasCode('twoFactor.challengeExpired')) _challenge = null;
        _fail(AuthAction.twoFactor, failure);
      },
    );
  }

  Future<void> sendCode({required CodePurpose purpose, String? phone}) async {
    if (state.isBusy) return;
    _start(AuthAction.sendCode);
    final result = await _repo.sendCode(purpose: purpose, phone: phone);
    result.when((_) => _succeed(AuthAction.sendCode), (failure) => _fail(AuthAction.sendCode, failure));
  }

  Future<void> verifyCode({required CodePurpose purpose, required String code, String? phone}) async {
    if (state.isBusy) return;
    _start(AuthAction.verifyCode);
    final result = await _repo.verifyCode(purpose: purpose, code: code, phone: phone);
    result.when(
      (token) => _succeed(AuthAction.verifyCode, token: token),
      (failure) => _fail(AuthAction.verifyCode, failure),
    );
  }

  Future<void> register({required String name, required String phone, required String password, String? email}) async {
    final token = state.verificationToken;
    if (state.isBusy || token == null) return;
    _start(AuthAction.register);
    final result = await _repo.register(
      name: name,
      phone: phone,
      password: password,
      email: email,
      verificationToken: token,
    );
    await result.when((session) async {
      await _session.signedIn(session);
      _succeed(AuthAction.register);
    }, (failure) async => _fail(AuthAction.register, failure));
  }

  Future<void> sendResetLink(String email) async {
    if (state.isBusy) return;
    _start(AuthAction.resetLink);
    final result = await _repo.sendResetLink(email);
    result.when((_) => _succeed(AuthAction.resetLink), (failure) => _fail(AuthAction.resetLink, failure));
  }

  Future<void> resetPassword({required String phone, required String password}) async {
    final token = state.verificationToken;
    if (state.isBusy || token == null) return;
    _start(AuthAction.resetPassword);
    final result = await _repo.resetPassword(phone: phone, verificationToken: token, password: password);
    result.when((_) => _succeed(AuthAction.resetPassword), (failure) => _fail(AuthAction.resetPassword, failure));
  }
}

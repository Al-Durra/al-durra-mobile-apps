import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../config/res/constants_manager.dart';
import '../../../../features/auth/data/repositories/auth_repository.dart';
import '../../models/user_model.dart';
import '../../repositories/app_repository.dart';

part 'session_state.dart';

/// Who is shopping: a guest (with a guest token for the cart and wishlist)
/// or a signed-in customer (technique §12, BUILD-PLAN §7.3).
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({AuthRepository? auth, AppRepository? app})
    : _auth = auth ?? AuthRepository(),
      _app = app ?? AppRepository(),
      super(const SessionState());

  final AuthRepository _auth;
  final AppRepository _app;
  NetworkService get _network => GetIt.I<NetworkService>();

  String? _guestToken;

  /// Sent as `X-Guest-Token` while signed out and on sign-in calls.
  String? get guestToken => _guestToken;

  bool get isSignedIn => state.status == SessionStatus.signedIn;

  @override
  void emit(SessionState state) {
    if (!isClosed) super.emit(state);
  }

  /// Launch: the guest token, then the saved session. Never throws.
  Future<void> restore() async {
    _guestToken = await SecureStorage.read(ConstantManager.guestTokenKey);
    if (_guestToken == null) await renewGuestToken();

    final token = await SecureStorage.read(ConstantManager.tokenKey);
    if (token == null || token.isEmpty) {
      emit(const SessionState(status: SessionStatus.guest));
      return;
    }
    _network.setToken(token);
    final result = await _auth.me();
    await result.when((user) async => emit(SessionState(status: SessionStatus.signedIn, user: user)), (failure) async {
      if (failure is UnauthorizedFailure || failure is ForbiddenFailure) {
        await _clear();
        return;
      }
      // Offline or a server hiccup: keep the session; the account tab reloads the user.
      emit(const SessionState(status: SessionStatus.signedIn));
    });
  }

  /// A new guest token (first launch, or the API answered `guest.tokenRequired`).
  Future<bool> renewGuestToken() async {
    final result = await _app.guestToken();
    return result.when((token) async {
      if (token.isEmpty) return false;
      _guestToken = token;
      await SecureStorage.write(ConstantManager.guestTokenKey, token);
      return true;
    }, (_) => false);
  }

  /// After sign-in or register. The cart and wishlist listen and reload.
  Future<void> signedIn(AuthSession session) async {
    await SecureStorage.write(ConstantManager.tokenKey, session.token);
    _network.setToken(session.token);
    emit(SessionState(status: SessionStatus.signedIn, user: session.user));
  }

  void updateUser(UserModel user) => emit(state.copyWith(user: user));

  Future<void> refreshUser() async {
    if (!isSignedIn) return;
    final result = await _auth.me();
    result.when((user) => emit(state.copyWith(user: user)), (_) {});
  }

  Future<void> signOut({String? deviceToken}) async {
    if (!isSignedIn) return;
    await _auth.logout(deviceToken: deviceToken); // while the token still works
    await _clear();
  }

  /// The account is gone (deleted, or reset elsewhere): back to guest, quietly.
  Future<void> ended() => _clear();

  bool _handlingUnauthorized = false;

  /// A 401 from any request: one sign-out for a burst of them.
  void handleUnauthorized() {
    if (_handlingUnauthorized || !isSignedIn) return;
    _handlingUnauthorized = true;
    MyLogger.warning('Session ended (401): signing out.');
    MessageUtils.showSnackBar(LocaleKeys.errors_auth_unauthenticated, type: MessageType.warning);
    _clear().whenComplete(() => _handlingUnauthorized = false);
  }

  /// Back to "not known yet", for the next server's [restore]. The saved
  /// sign-in goes too when [forget].
  Future<void> leaveServer({required bool forget}) async {
    if (forget) {
      await SecureStorage.delete(ConstantManager.tokenKey);
      await SecureStorage.delete(ConstantManager.guestTokenKey);
    }
    _guestToken = null;
    _network.removeToken();
    emit(const SessionState());
  }

  Future<void> _clear() async {
    await SecureStorage.delete(ConstantManager.tokenKey);
    _network.removeToken();
    emit(const SessionState(status: SessionStatus.guest));
  }
}

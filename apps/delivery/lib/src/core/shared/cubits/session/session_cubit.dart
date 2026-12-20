import 'package:durra_core/durra_core.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../config/language/locale_keys.g.dart';
import '../../../../config/res/constants_manager.dart';
import '../../../../features/auth/data/auth_repository.dart';

part 'session_state.dart';

/// The signed-in driver. No guest mode: signed out means the sign-in screen.
/// The token is the only thing this app keeps on the phone.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({AuthRepository? auth}) : _auth = auth ?? AuthRepository(), super(const SessionState());

  final AuthRepository _auth;
  NetworkService get _network => GetIt.I<NetworkService>();

  bool get isSignedIn => state.status == SessionStatus.signedIn;

  @override
  void emit(SessionState state) {
    if (!isClosed) super.emit(state);
  }

  /// Launch: the saved token, checked with `/driver/me`. Never throws.
  Future<void> restore() async {
    final token = await SecureStorage.read(ConstantManager.tokenKey);
    if (token == null || token.isEmpty) {
      emit(const SessionState(status: SessionStatus.signedOut));
      return;
    }
    _network.setToken(token);
    final result = await _auth.me();
    await result.when((driver) async => emit(SessionState(status: SessionStatus.signedIn, driver: driver)), (
      failure,
    ) async {
      if (failure is UnauthorizedFailure || failure is ForbiddenFailure) {
        await _clear();
        return;
      }
      // Offline or a server hiccup: keep the session; the profile reloads the driver.
      emit(const SessionState(status: SessionStatus.signedIn));
    });
  }

  Future<void> signedIn(DriverSession session) async {
    await SecureStorage.write(ConstantManager.tokenKey, session.token);
    _network.setToken(session.token);
    emit(SessionState(status: SessionStatus.signedIn, driver: session.driver));
  }

  Future<void> refreshDriver() async {
    if (!isSignedIn) return;
    final result = await _auth.me();
    result.when((driver) => emit(state.copyWith(driver: driver)), (_) {});
  }

  Future<void> signOut({String? deviceToken}) async {
    if (!isSignedIn) return;
    await _auth.logout(deviceToken: deviceToken); // while the token still works
    await _clear();
  }

  bool _handlingUnauthorized = false;

  /// A 401 from any request (expired after 30 days, deactivated, new password).
  void handleUnauthorized() {
    if (_handlingUnauthorized || !isSignedIn) return;
    _handlingUnauthorized = true;
    MyLogger.warning('Driver session ended (401): signing out.');
    MessageUtils.showSnackBar(LocaleKeys.errors_auth_unauthenticated, type: MessageType.warning);
    _clear().whenComplete(() => _handlingUnauthorized = false);
  }

  /// Back to "not known yet", for the next server's [restore]. The saved
  /// sign-in goes too when [forget].
  Future<void> leaveServer({required bool forget}) async {
    if (forget) {
      await SecureStorage.delete(ConstantManager.tokenKey);
    }
    _network.removeToken();
    emit(const SessionState());
  }

  Future<void> _clear() async {
    await SecureStorage.delete(ConstantManager.tokenKey);
    _network.removeToken();
    emit(const SessionState(status: SessionStatus.signedOut));
  }
}

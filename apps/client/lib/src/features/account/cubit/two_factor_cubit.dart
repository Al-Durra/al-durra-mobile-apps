import 'package:durra_core/durra_core.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../core/helpers/identity_proof.dart';
import '../../../core/shared/cubits/session/session_cubit.dart';
import '../data/two_factor_repository.dart';

/// Off (who is asking) → the key and its first code → the recovery codes → on.
enum TwoFactorStep { start, setup, codes, manage }

enum TwoFactorAction { none, begin, confirm, replaceCodes, disable }

class TwoFactorState extends Equatable {
  const TwoFactorState({
    required this.step,
    this.action = TwoFactorAction.none,
    this.status = BaseStatus.initial,
    this.failure,
    this.setup,
    this.codes = const [],
  });

  final TwoFactorStep step;

  /// The last call, and how it went.
  final TwoFactorAction action;
  final BaseStatus status;
  final Failure? failure;
  final TwoFactorSetup? setup;

  /// New recovery codes, on screen once.
  final List<String> codes;

  bool get isBusy => status.isLoading;
  bool busy(TwoFactorAction a) => action == a && isBusy;
  bool done(TwoFactorAction a) => action == a && status.isSuccess;

  /// The key and the codes stay out of logs and crash reports.
  @override
  bool get stringify => false;

  @override
  List<Object?> get props => [step, action, status, failure, setup, codes];
}

/// Turning two-factor login on or off, and new recovery codes. The key and
/// the codes live only here, so leaving the screen drops them.
class TwoFactorCubit extends Cubit<TwoFactorState> {
  TwoFactorCubit({TwoFactorRepository? repository, SessionCubit? session})
    : this._(repository ?? TwoFactorRepository(), session ?? GetIt.I<SessionCubit>());

  TwoFactorCubit._(this._repo, this._session) : super(TwoFactorState(step: _resting(_session)));

  final TwoFactorRepository _repo;
  final SessionCubit _session;

  static TwoFactorStep _resting(SessionCubit session) =>
      (session.state.user?.twoFactorEnabled ?? false) ? TwoFactorStep.manage : TwoFactorStep.start;

  @override
  void emit(TwoFactorState state) {
    if (!isClosed) super.emit(state);
  }

  Future<void> begin(IdentityProof proof) => _run(
    TwoFactorAction.begin,
    () => _repo.begin(proof),
    (setup) => TwoFactorState(step: TwoFactorStep.setup, setup: setup),
  );

  Future<void> confirm(String code) => _run(
    TwoFactorAction.confirm,
    () => _repo.confirm(SecondFactor.app(code)),
    (codes) => TwoFactorState(step: TwoFactorStep.codes, codes: codes),
    reload: true,
  );

  Future<void> replaceCodes(IdentityProof proof, SecondFactor factor) => _run(
    TwoFactorAction.replaceCodes,
    () => _repo.replaceRecoveryCodes(proof, factor),
    (codes) => TwoFactorState(step: TwoFactorStep.codes, codes: codes),
    reload: true,
  );

  Future<void> disable(IdentityProof proof, SecondFactor factor) => _run(
    TwoFactorAction.disable,
    () => _repo.disable(proof, factor),
    (_) => const TwoFactorState(step: TwoFactorStep.start),
    reload: true,
  );

  /// The customer has the recovery codes: drop them.
  void codesSaved() => emit(const TwoFactorState(step: TwoFactorStep.manage));

  void clearError() {
    if (state.failure != null) emit(TwoFactorState(step: state.step, setup: state.setup, codes: state.codes));
  }

  Future<void> _run<T>(
    TwoFactorAction action,
    Future<Result<T, Failure>> Function() call,
    TwoFactorState Function(T value) next, {
    bool reload = false,
  }) async {
    if (state.isBusy) return;
    emit(TwoFactorState(step: state.step, setup: state.setup, action: action, status: BaseStatus.loading));
    final result = await call();
    await result.when(
      (value) async {
        final after = next(value);
        emit(
          TwoFactorState(
            step: after.step,
            setup: after.setup,
            codes: after.codes,
            action: action,
            status: BaseStatus.success,
          ),
        );
        if (reload) await _session.refreshUser();
      },
      (failure) async {
        var step = state.step;
        if (failure.hasCode('twoFactor.setupExpired')) step = TwoFactorStep.start;
        if (failure.hasCode('twoFactor.alreadyEnabled') || failure.hasCode('twoFactor.notEnabled')) {
          // Changed on another device: show how it is now.
          await _session.refreshUser();
          step = _resting(_session);
        }
        emit(
          TwoFactorState(
            step: step,
            setup: step == TwoFactorStep.setup ? state.setup : null,
            action: action,
            status: BaseStatus.error,
            failure: failure,
          ),
        );
      },
    );
  }
}

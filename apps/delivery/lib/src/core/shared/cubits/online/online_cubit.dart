import 'dart:async';

import 'package:durra_core/durra_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Online or not (BUILD-PLAN §8.1): the step controls lock while offline,
/// because there is no offline queue.
class OnlineCubit extends Cubit<bool> {
  OnlineCubit(this._status) : super(true) {
    _sub = _status.changes.listen(emit);
    unawaited(_status.isOnline.then(emit));
  }

  final NetworkStatus _status;
  late final StreamSubscription<bool> _sub;

  @override
  void emit(bool state) {
    if (!isClosed) super.emit(state);
  }

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}

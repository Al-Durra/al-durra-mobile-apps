import 'dart:async';

import 'package:durra_server/durra_server.dart';
import 'package:durra_ui/durra_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/di/service_locator.dart';
import '../core/network/api_constants.dart';
import 'app_gate.dart';

/// Test builds only: picks the server, then starts the app again on it.
class ServerSetupScreen extends StatelessWidget {
  const ServerSetupScreen({super.key, this.lost = false, this.onSkip});

  final bool lost;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final address = serverAddress;
    return ServerScreen(
      current: address.isEmpty ? null : address,
      configPath: ApiConstants.config,
      lost: lost,
      onSkip: onSkip,
      onConnect: (address) async {
        await switchServer(address);
        unawaited(Go.fadeOffAll<void>(const AppGate()));
      },
    );
  }
}

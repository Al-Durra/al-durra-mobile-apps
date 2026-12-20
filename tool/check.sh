#!/usr/bin/env bash
# The one gate, locally and in CI (technique §1.3).
# Locally Flutter comes from FVM (.fvmrc); CI installs that same version and has no fvm.
set -euo pipefail
cd "$(dirname "$0")/.."

if command -v fvm > /dev/null 2>&1; then
  flutter() { fvm flutter "$@"; }
  dart() { fvm dart "$@"; }
fi

flutter pub get
dart run tool/l10n_check.dart
dart format --output=none --set-exit-if-changed packages apps/client/lib apps/client/test apps/delivery/lib apps/delivery/test tool
flutter analyze packages apps
for member in packages/durra_core packages/durra_ui packages/durra_push packages/durra_server apps/client apps/delivery; do
  (cd "$member" && flutter test)
done

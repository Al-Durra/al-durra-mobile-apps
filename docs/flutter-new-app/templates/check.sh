#!/usr/bin/env bash
# The one gate, locally and in CI. Locally Flutter comes from FVM (.fvmrc);
# CI installs the same version and has no fvm.
set -euo pipefail
cd "$(dirname "$0")/.."

if command -v fvm > /dev/null 2>&1; then
  flutter() { fvm flutter "$@"; }
  dart() { fvm dart "$@"; }
fi

flutter pub get
# Translation key parity across languages (technique §15). Remove if the project has no such tool yet.
if [ -f tool/l10n_check.dart ]; then dart run tool/l10n_check.dart; fi
dirs=(lib test); [ -d tool ] && dirs+=(tool)
dart format --output=none --set-exit-if-changed "${dirs[@]}"
flutter analyze
flutter test

# Monorepo (pub workspace): replace the last three lines with
#   dart format --output=none --set-exit-if-changed packages apps tool
#   flutter analyze packages apps
#   for m in packages/* apps/*; do (cd "$m" && flutter test); done

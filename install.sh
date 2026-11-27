#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

./build.sh

DEST="$HOME/Applications"
mkdir -p "$DEST"
pkill -x WindowSwitch || true
rm -rf "$DEST/WindowSwitch.app"
cp -R build/WindowSwitch.app "$DEST/"
open "$DEST/WindowSwitch.app"
echo "Installed $DEST/WindowSwitch.app"

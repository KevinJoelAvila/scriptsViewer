#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="${1:-$HOME/.config/omarchy/plugins/io.github.kevinjoelavila.script-viewer}"
: "${OMARCHY_PATH:?OMARCHY_PATH is not set}"

echo "== validate =="
omarchy plugin validate "$PLUGIN_DIR"

echo "== qmllint =="
/usr/lib/qt6/bin/qmllint -I "$OMARCHY_PATH/shell" "$PLUGIN_DIR"/shell/*.qml

echo "== rescan =="
omarchy-shell shell rescanPlugins
omarchy plugin list --json | grep -i 'script-viewer' || echo "NOT FOUND"

echo "OK"

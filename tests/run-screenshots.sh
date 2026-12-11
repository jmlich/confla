#!/bin/bash
# Start the app with a new home folder, so that it has no cache and no settings. Used by the ui_screenshots test.
# Exits with the exit code of the app.
# Usage: run-screenshots.sh APP
set -u
APP=$1

HOME=$(mktemp -d "${TMPDIR:-/tmp}/confla-home.XXXXXX")
export HOME
export XDG_DATA_HOME=$HOME/.local/share
export XDG_CONFIG_HOME=$HOME/.config

# The KDE desktop style reads its colors from kdeglobals; Plasma copies the color scheme there.
SCHEME_FILE=/usr/share/color-schemes/${CONFLA_COLOR_SCHEME:-}.colors
if [[ -n ${CONFLA_COLOR_SCHEME:-} && -f $SCHEME_FILE ]]; then
    mkdir -p "$HOME/.config"
    cp "$SCHEME_FILE" "$HOME/.config/kdeglobals"
fi

"$APP"

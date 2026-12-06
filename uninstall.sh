#!/usr/bin/env bash
set -euo pipefail
uuid=spotify-adblock@local
dest="${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$uuid"
gnome-extensions disable "$uuid" 2>/dev/null || true
rm -rf -- "$dest"
echo 'Extension removed. Your Spotify files and compiled backend were preserved.'
echo 'To stop injection in a currently running Spotify session, close it and launch Spotify normally.'

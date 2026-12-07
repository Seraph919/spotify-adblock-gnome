#!/usr/bin/env bash
set -euo pipefail
uuid=spotify-adblock@local
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
dest="${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$uuid"
backend="$HOME/.var/app/com.spotify.Client/config/spotify-adblock"
if [[ $EUID -eq 0 ]]; then echo "Run as your normal desktop user, not root." >&2; exit 1; fi
for cmd in flatpak gnome-extensions flock; do command -v "$cmd" >/dev/null || { echo "Missing command: $cmd" >&2; exit 1; }; done
flatpak info com.spotify.Client >/dev/null
if [[ $# -gt 1 ]]; then echo "Usage: $0 [path-to-compiled-spotify-adblock-repo]" >&2; exit 2; fi
if [[ $# -eq 1 ]]; then
    repo=$1
    [[ -r "$repo/target/release/libspotifyadblock.so" && -r "$repo/config.toml" ]] || { echo 'Compiled library or config missing in repository.' >&2; exit 1; }
    mkdir -p "$backend"
    install -m 644 "$repo/target/release/libspotifyadblock.so" "$backend/libspotifyadblock.so"
    if [[ -f "$backend/config.toml" ]]; then
	cp "$backend/config.toml" "$backend/config.toml.bak"
    fi
    install -m 644 "$repo/config.toml" "$backend/config.toml"
fi
[[ -r "$backend/libspotifyadblock.so" && -r "$backend/config.toml" ]] || { echo "Backend not found in $backend. Pass the compiled repository path." >&2; exit 1; }
if [[ "$here" != "$dest" ]]; then
    gnome-extensions disable "$uuid" 2>/dev/null || true
    mkdir -p "$dest/scripts"
    install -m 644 "$here/metadata.json" "$here/extension.js" "$here/stylesheet.css" "$here/README.md" "$dest/"
    install -m 755 "$here/scripts/control.sh" "$dest/scripts/control.sh"
    install -m 755 "$here/uninstall.sh" "$dest/uninstall.sh"
fi
# GNOME 42 restricts remote Eval; use the shell's own Run dialog on X11.
if [[ ${XDG_SESSION_TYPE:-} == x11 ]]; then
    if command -v xdotool >/dev/null && [[ -n ${DISPLAY:-} ]]; then
        echo 'Reloading GNOME Shell (Alt+F2, r, Enter)...'
        if xdotool key --clearmodifiers alt+F2 && sleep 0.5 && xdotool type r && xdotool key Return; then
            sleep 3
            for ((i=0; i<30; i++)); do
                if gnome-extensions enable "$uuid" 2>/dev/null; then
                    echo 'Extension enabled after reload.'
                    exit 0
                fi
                sleep 1
            done
        fi
    fi
    if gnome-extensions enable "$uuid" 2>/dev/null; then
        echo 'Extension enabled. Press Alt+F2, type r, and press Enter to reload the shell.'
    else
        echo 'Press Alt+F2, type r, and press Enter to reload GNOME Shell.'
        echo "Then run: gnome-extensions enable $uuid"
    fi
else
    if gnome-extensions enable "$uuid" 2>/dev/null; then
        echo 'Extension enabled. If the icon is absent, log out and back in.'
    else
        echo "Extension installed. On Wayland, log out and back in, then run: gnome-extensions enable $uuid"
    fi
fi

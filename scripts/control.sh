#!/usr/bin/env bash
set -euo pipefail
app=com.spotify.Client
state_dir="${XDG_CONFIG_HOME:-$HOME/.config}/spotify-adblock-gnome"
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/spotify-adblock-gnome"
backend="$HOME/.var/app/$app/config/spotify-adblock"
mkdir -p "$state_dir" "$cache_dir"
mode() { if [[ -f "$state_dir/mode" ]] && [[ $(cat "$state_dir/mode") == off ]]; then echo off; else echo on; fi; }
ready() { [[ -r "$backend/libspotifyadblock.so" && -r "$backend/config.toml" ]]; }
running() { flatpak ps --columns=application | grep -Fxq "$app"; }
stop() {
    if running; then flatpak kill "$app"; fi
    for ((i=0;i<40;i++)); do
        if ! running; then return 0; fi
        sleep 0.2
    done
    echo 'Spotify did not stop.' >&2; return 1
}
launch() {
    local selected="${1:-$(mode)}"
    if [[ "$selected" == on ]] && ! ready; then
        echo 'Backend missing. Run install.sh with the compiled repository path.' >&2; return 1
    fi
    if running; then return 0; fi
    if [[ "$selected" == on ]]; then
        nohup flatpak run --command=sh "$app" -c '
            export LD_PRELOAD="$XDG_CONFIG_HOME/spotify-adblock/libspotifyadblock.so${LD_PRELOAD:+:$LD_PRELOAD}"
            exec /app/bin/spotify --audio-api=pulseaudio
        ' 9>&- </dev/null >"$cache_dir/spotify.log" 2>&1 &
    else
        nohup flatpak run "$app" --audio-api=pulseaudio 9>&- </dev/null >"$cache_dir/spotify.log" 2>&1 &
    fi
    # The upstream launcher may return before its child exits. Check the sandbox, not the launcher PID.
    for ((i=0;i<30;i++)); do
        if running; then return 0; fi
        sleep 0.2
    done
    echo "Spotify did not start. Check $cache_dir/spotify.log" >&2; return 1
}
command -v flatpak >/dev/null || { echo 'Flatpak not found.' >&2; exit 1; }
case "${1:-status}" in
    status)
        current=$(mode); state=stopped; availability=missing
        if running; then state=running; fi
        if ready; then availability=ready; fi
        printf '%s %s %s\n' "$current" "$state" "$availability"
        ;;
    launch|restart|stop|mode)
        # Serialize mutations from multiple launchers.
        exec 9>"$state_dir/control.lock"
        flock -x 9
        case "$1" in
            launch) launch ;;
            restart) stop; launch ;;
            stop) stop ;;
            mode)
                selected=${2:-}; [[ "$selected" == on || "$selected" == off ]] || exit 2
                if [[ "$selected" == on ]] && ! ready; then echo 'Backend missing.' >&2; exit 1; fi
                previous=$(mode)
                if [[ "$selected" == "$previous" ]]; then exit 0; fi
                was_running=false; if running; then was_running=true; stop; fi
                printf '%s\n' "$selected" > "$state_dir/mode"
                if $was_running; then launch "$selected"; fi
                ;;
        esac
        ;;
    *) echo 'Usage: control.sh {status|launch|restart|stop|mode on|mode off}' >&2; exit 2 ;;
esac

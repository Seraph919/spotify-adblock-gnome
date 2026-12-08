# Spotify AdBlock for GNOME

A lightweight GNOME Shell extension for Spotify Flatpak that provides application-level ad blocking and playback controls directly from the GNOME top bar.

No root access, system-wide DNS modifications, or permanent Spotify client patches.

## Features

- Enable or disable ad blocking from the GNOME top bar.
- Launch, restart, and stop Spotify.
- Automatic restart when switching ad-blocking modes.
- Persistent user preferences.
- Spotify process status detection.
- Automatic backend installation and checksum verification.
- Automatic GNOME Shell reload on X11 when `xdotool` is available.
- PulseAudio support to prevent playback issues.
- No Rust or Cargo required for the default installation.

## Requirements

- GNOME Shell 42
- Linux x86_64
- Spotify installed through Flatpak (`com.spotify.Client`)
- GNU Make
- Bash
- curl
- sha256sum
- flock
- Internet connection during installation

`xdotool` is optional and enables automatic GNOME Shell reloading on X11.

## Installation

Clone the repository:

```bash
git clone https://github.com/Seraph919/spotify-adblock-gnome.git
cd spotify-adblock-gnome
```

Install the extension:

```bash
make install
```

The installation automatically:

1. Downloads the upstream ad-blocking library.
2. Verifies the library's SHA-256 checksum.
3. Downloads the matching configuration.
4. Installs the backend inside Spotify's Flatpak configuration directory.
5. Installs the GNOME Shell extension.
6. Reloads GNOME Shell on X11 when `xdotool` is available.
7. Enables the extension.

No `sudo` is required.

### Manual GNOME Shell reload

If the extension does not appear on X11:

1. Press `Alt + F2`.
2. Type `r`.
3. Press Enter.

Then enable the extension:

```bash
gnome-extensions enable spotify-adblock@local
```

On Wayland, logging out and back in may be necessary.

## Usage

Click the music icon in the GNOME top bar.

| Control | Description |
|---|---|
| Enable ad blocking | Switch between normal and ad-blocking modes |
| Launch Spotify | Start Spotify using the selected mode |
| Restart Spotify | Restart the Spotify client |
| Stop Spotify | Terminate the running Spotify instance |
| Open launch log | View backend logs |

Launch Spotify through the extension to ensure the ad-blocking library is loaded.

## How it works

The extension uses the open-source [spotify-adblock](https://github.com/abba23/spotify-adblock) engine.

The shared library is injected into the Spotify process using the Linux dynamic linker's `LD_PRELOAD` mechanism.

```text
GNOME Shell Extension
          |
          v
    Bash Launcher
          |
          v
   Spotify Flatpak Sandbox
   +-------------------------+
   | LD_PRELOAD              |
   | libspotifyadblock.so    |
   |         |               |
   |         v               |
   | Spotify Client          |
   +-------------------------+
```

The injected library intercepts selected network-related function calls and filters requests using its configuration.

The extension preserves Spotify's original Flatpak preload library and does not modify the original Spotify executable.

Both launch modes use the `--audio-api=pulseaudio` option to address observed playback compatibility issues.

## Build from source

Alternatively, compile the backend locally:

```bash
make install-source
```

This method requires Git, Rust, Cargo and a compatible build toolchain.

Rust and Cargo are only required during compilation, not at runtime.

## Makefile commands

| Command | Description |
|---|---|
| `make` | Download and verify the backend |
| `make install` | Install the backend and extension |
| `make install-source` | Compile the backend and install |
| `make uninstall` | Uninstall the extension |
| `make clean` | Remove downloaded and compiled build files |
| `make check` | Run syntax checks |
| `make help` | Display available commands |

## Project structure

```text
spotify-adblock-gnome/
├── extension.js
├── metadata.json
├── stylesheet.css
├── scripts/
│   └── control.sh
├── Makefile
├── install.sh
├── uninstall.sh
├── .gitignore
├── LICENSE
└── README.md
```

## Installation paths

### GNOME extension

```text
~/.local/share/gnome-shell/extensions/spotify-adblock@local/
```

### Ad-blocking backend

```text
~/.var/app/com.spotify.Client/config/spotify-adblock/
├── libspotifyadblock.so
└── config.toml
```

### User preferences

```text
~/.config/spotify-adblock-gnome/
```

### Logs

```text
~/.cache/spotify-adblock-gnome/spotify.log
```

The extension, preferences and log paths respect the corresponding XDG environment variables.

## Technologies

- JavaScript / GJS
- GNOME Shell Extension API
- Rust (upstream backend)
- Bash
- GNU Make
- Flatpak
- Linux dynamic linking

## Compatibility

| Component | Supported version |
|---|---|
| GNOME Shell | 42 |
| Architecture | x86_64 |
| Spotify Flatpak | 1.2.95.453 |
| Flatpak runtime | Freedesktop 25.08 (tested) |
| Ad-blocking backend | v1.1.1 |

### Version protection

The extension checks the installed Spotify version before injecting the ad-blocking library.

If an untested version is detected:

- A desktop notification is displayed, if supported.
- Spotify launches without ad blocking.
- The user's saved ad-blocking preference is preserved.

Spotify updates are not automatically disabled.

Newer or older Spotify versions may be incompatible with the upstream backend.

## Troubleshooting
### Spotify does not launch through the extension

Check your installed Spotify version:

```bash
flatpak info --show-version com.spotify.Client
```

The confirmed working version is `1.2.95.453`.

Spotify updates may introduce incompatibilities with the ad-blocking backend.

Check the launch logs:

```bash
tail -f ~/.cache/spotify-adblock-gnome/spotify.log
```
### Ad blocking is enabled but advertisements still appear

The installed Spotify version may be unsupported. The extension automatically falls back to normal Spotify in this case.

The toggle represents the saved user preference, not necessarily the actual running mode.
### Extension does not appear

Reload GNOME Shell or enable the extension manually:

```bash
gnome-extensions enable spotify-adblock@local
```

### Spotify cannot play the current song

Restart Spotify through the extension. The launcher automatically applies the PulseAudio compatibility option.

### Advertisements are not blocked

Make sure Spotify was launched through the extension and that ad blocking is enabled.

Check the backend logs:

```bash
tail -f ~/.cache/spotify-adblock-gnome/spotify.log
```

Spotify updates may introduce compatibility issues with the upstream backend.

### Check extension status

```bash
gnome-extensions info spotify-adblock@local
```

## Uninstallation

```bash
make uninstall
```

Remove downloaded build files:

```bash
make clean
```

Uninstallation preserves Spotify's configuration, user data and the installed backend.

Restart Spotify normally to stop using the injected library.

## Contributing

Issues and pull requests are welcome.

When reporting an issue, include your GNOME Shell version, Spotify version, Flatpak runtime, session type and relevant logs.

## Credits

- [abba23/spotify-adblock](https://github.com/abba23/spotify-adblock) — Original ad-blocking engine.
- [Seraph919](https://github.com/Seraph919) — GNOME Shell integration, Flatpak support and installation automation.

This project extends the upstream engine with a GNOME Shell interface. It does not claim ownership of the original ad-blocking implementation.

## License

This project is licensed under the **GNU General Public License v3.0**.

See the [LICENSE](LICENSE) file for details.

The upstream ad-blocking engine is separately licensed under the GNU GPL v3.0.

## Disclaimer

This is an unofficial, independent project. It is not affiliated with, endorsed by, or maintained by Spotify or GNOME.

Modifying Spotify's client behavior may conflict with its terms of service. Use this software at your own discretion.
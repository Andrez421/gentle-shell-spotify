# Gentle Shell · Spotify build

Gentle Shell with **Spotify** built into the Music panel: search Spotify
playlists, see the current playlist or queue, reorder the songs and control
playback through Spotify Connect. The native ♪ Music panel can't be changed by
a Pi extension, so this is a patched build of Gentle Shell (not an extension).

## About Gentle Shell

Gentle Shell is an open-source desktop project created and maintained by
[Gentleman Programming](https://gentlemanprogramming.com). Official source and
releases: [github.com/Gentleman-Programming/gentle-shell-gpui](https://github.com/Gentleman-Programming/gentle-shell-gpui).
This repository is the installer and documentation for a community Spotify
build of Gentle Shell; the Spotify build source is at
[Andrez421/gentle-shell-gpui-spotify](https://github.com/Andrez421/gentle-shell-gpui-spotify).

## Install (Linux)

One command (after the first release is published):

```bash
curl -fsSL https://raw.githubusercontent.com/Andrez421/gentle-shell-spotify/main/install.sh | bash
```

Or clone this repo and run `./install.sh`. Options: `--client-id ID`,
`--asset PATH|URL`, `--prefix DIR`, `--repo OWNER/REPO`, `--uninstall`.

Manual alternative: download `gentle-shell-gpui-<version>-linux-x86_64.tar.gz`
from the release page, extract it and run
`gentle-shell-gpui-<version>/gentle-shell-gpui`.

Runtime requirement on Linux: WebKitGTK 4.1 (`libwebkit2gtk-4.1-0` on
Debian/Ubuntu, `webkit2gtk-4.1` on Arch, `webkit2gtk4.1` on Fedora).

## Connect Spotify (one click, once)

1. Keep the **Spotify desktop app open and signed in** on this computer (or
   use your phone's Spotify app) with a **Spotify Premium** account, so there
   is a device to play on.
2. Open Gentle Shell and click the **♪** button in the top bar. On a fresh
   install **Spotify** is selected.
3. Click **Connect Spotify**: your browser opens the Spotify consent page, you
   accept once, and the panel connects. The token is stored under the app data
   folder (`spotify-token.json`, owner-only) and refreshed automatically.
4. Audio plays on this computer's Spotify device (matched by the computer
   name). To pick another device name, set `GENTLE_SHELL_SPOTIFY_DEVICE`
   (for example `GENTLE_SHELL_SPOTIFY_DEVICE="My Phone"`).

The app asks for only these scopes:
`user-read-playback-state user-modify-playback-state playlist-read-private`.
No Client Secret is needed (Authorization Code + PKCE, loopback redirect
`http://127.0.0.1:8888/callback`).

## Sharing with anyone: Spotify Developer app

This build ships with the public Client ID
`15adeb22389244c7aeb5dd7935dda045`, whose Redirect URI
`http://127.0.0.1:8888/callback` is already registered. Users don't need to
create a Spotify app or touch the dashboard.

**Important — Spotify's quota rules:** in Spotify's Personal/Development tier
only the app owner and up to **5 allowlisted users** (User Management in the
Developer Dashboard) can connect; everyone else gets `403`. The app owner also
needs Premium. To let anyone use the shared Client ID, open the Spotify
Developer Dashboard for this app and request **Extended Quota Mode / business
access** (<https://developer.spotify.com/business/apply>). While it is
pending, add up to 5 testers in User Management or give each user their own
Client ID (below).

Override the Client ID without rebuilding (a Client ID is not a secret):

- write it to `<app data dir>/spotify-client-id` (Linux:
  `~/.local/share/gentle-shell-gpui/spotify-client-id`), or
- set `GENTLE_SHELL_SPOTIFY_CLIENT_ID`, or
- run `./install.sh --client-id YOUR_CLIENT_ID`.

Users with their own Spotify app must add the Redirect URI
`http://127.0.0.1:8888/callback` there, and the app owner needs Premium.

## macOS

The same code is portable to macOS (the Rust change only branches on
`cfg(windows)` vs Unix and adds a `hostname` fallback for the local Spotify
device name). The fork's release workflow builds
`gentle-shell-gpui-<version>-macos-aarch64.dmg` and `…-macos-x86_64.dmg`.
Download the matching DMG, drag Gentle Shell to Applications, and on first
launch right-click the app → **Open** → **Open** (it is not notarized).
macOS support still needs a build verified on Apple hardware; Linux is the
tested target today.

## Windows

Deferred. The same Spotify pieces are cross-platform; the Music panel is
already unlocked on Windows (Spotify is the default provider there), so only
the build/installer remains to be validated on Windows.

## Publishing this build

1. Create a public fork of `Gentleman-Programming/gentle-shell-gpui` under
   your account with the `feat/spotify-music-toggle` branch.
2. Bump the workspace version for the fork (for example
   `0.1.37-spotify.1` in `Cargo.toml`), commit, tag `v0.1.37-spotify.1` and
   push the tag. The repo's **Release** workflow builds Linux/macOS/Windows
   artifacts and publishes the GitHub release.
3. Create a public repo for this folder, add the GitHub topic
   `gentle-shell-package` (that is how Gentle Hub discovers it) and use the
   raw `install.sh` URL above. Gentle Hub: <https://gentlemanprogramming.com/gentle-hub/>.
4. Until the feature is merged upstream, don't use the in-app updater from
   this build: an official update points at upstream releases and would
   replace it with a version without the Spotify toggle. Opening an upstream
   PR is the cleanest long-term path so everyone gets it in the official app.

## Limits and troubleshooting

- **No device / no sound**: open the Spotify desktop app on this computer (or
  the phone) and sign in; check the output device in your system mixer.
  “No Spotify device is available” is shown when Spotify lists no Connect
  device.
- **403 Forbidden**: the account is not on the app's allowlist, the app owner
  has no Premium, a scope is missing, or the user has no Premium; see the
  quota section above.
- **Spotify-owned editorial playlists**: Spotify returns 404 for their track
  list, so they play by context without a song list; user playlists list all
  their songs (first 100).
- **Reordering** applies to the app's ordered playlist list when you tap a
  song; Spotify's live queue itself cannot be reordered through its API.
- **Token/Client ID paths**: Linux app data `~/.local/share/gentle-shell-gpui/`
  (macOS `~/Library/Application Support/gentle-shell-gpui/`). Files:
  `spotify-token.json` (owner-only), `spotify-client-id` (optional).

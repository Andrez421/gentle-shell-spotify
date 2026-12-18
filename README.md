# Gentle Shell · Spotify build

Gentle Shell with **Spotify** in the Music panel: search Spotify playlists,
play one, see the current playlist or queue, reorder the songs in your local
playback list, control play/pause, next and volume on your own Spotify
Connect device, and open the current track from the Spotify logo/link.

The native ♪ Music panel can't be changed by a Pi extension, so this is a
community build of Gentle Shell (not an extension). The official Gentle Shell
project is created and maintained by [Gentleman Programming](https://gentlemanprogramming.com);
official source and releases: [github.com/Gentleman-Programming/gentle-shell-gpui](https://github.com/Gentleman-Programming/gentle-shell-gpui).
The Spotify build source is [Andrez421/gentle-shell-gpui-spotify](https://github.com/Andrez421/gentle-shell-gpui-spotify).

## 1. Create your own Spotify Client ID (required, one time)

Each user configures their own free Spotify Developer app (Spotify's Personal
mode is fine because it is your own app and your own account). It takes about
two minutes:

1. Open <https://developer.spotify.com/dashboard> and sign in with your Spotify
   account. The owner of the app needs **Spotify Premium** for playback
   control.
2. Click **Create app** (Create an app):
   - **App name**: for example `Gentle Shell Personal`
   - **App description**: for example `Spotify player inside Gentle Shell`
   - **Redirect URI**: add exactly
     `http://127.0.0.1:8888/callback`
     (loopback IP with port and `/callback`; do not use `localhost` or a
     wildcard)
   - If asked which API/SDKs you plan to use, tick **Web API**.
   - Accept the terms and **Save**.
3. Open the app you just created → **Settings** → copy the **Client ID**
   (32 letters/digits). You do **not** need a Client Secret.
4. Give that Client ID to Gentle Shell in one of these ways:
   - **On install**:
     ```bash
     curl -fsSL https://raw.githubusercontent.com/Andrez421/gentle-shell-spotify/main/install.sh | bash -s -- --client-id YOUR_CLIENT_ID
     ```
   - **Inside the app**: open the music button **♪**; if no Client ID is set,
     the panel shows the setup steps. Paste the Client ID and click **Save
     Client ID**. (The same screen has an **Open Spotify Developer Dashboard**
     button.)
   - **From a terminal** (file used by the app):
     ```bash
     mkdir -p ~/.local/share/gentle-shell-gpui
     printf '%s\n' YOUR_CLIENT_ID > ~/.local/share/gentle-shell-gpui/spotify-client-id
     ```
   - Or set the environment variable `GENTLE_SHELL_SPOTIFY_CLIENT_ID`.

The same three OAuth scopes are requested when you connect:
`user-read-playback-state user-modify-playback-state playlist-read-private`.
No Client Secret is stored or needed (Authorization Code + PKCE, loopback
redirect `http://127.0.0.1:8888/callback`).

> Why own Client ID? A Spotify app in Personal/Development mode only lets the
> app owner and up to 5 allowlisted accounts use it, so a shared Client ID
> cannot serve arbitrary users and Spotify's Business Access request was
> rejected. Creating your own app makes you the owner; no allowlist is needed
> for your own account.

## 2. Install (Linux)

One command (with your Client ID; you can omit `--client-id` and paste it in
the app instead):

```bash
curl -fsSL https://raw.githubusercontent.com/Andrez421/gentle-shell-spotify/main/install.sh | bash -s -- --client-id YOUR_CLIENT_ID
```

Options: `--client-id ID`, `--homes MODE` (see below), `--prefix DIR`
(default `~/.local/opt/gentle-shell-gpui`), `--asset PATH|URL`
(local/custom release tarball), `--repo OWNER/REPO`, `--uninstall` (keeps
app data).

### Safe update: only adds Spotify, never changes your Gentle Shell configuration

Updating to this build **does not copy, move, delete or rewrite** your
existing Gentle Shell profiles, MCP servers, skills, sessions, settings or
provider sign-ins. The only files the installer writes are its own:

- the app folder `~/.local/opt/gentle-shell-gpui/` (binaries and a generated
  launcher);
- the command `~/.local/bin/gentle-shell-gpui` (symlink to that launcher);
- the desktop entry `~/.local/share/applications/gentle-shell-gpui.desktop`;
- and, only if you pass `--client-id`, the new file
  `~/.local/share/gentle-shell-gpui/spotify-client-id`.

Why a generated launcher? Some Gentle Shell versions use isolated homes in
`~/.gentle-shell/agent` + `~/.gentle-shell/gentle-ai`, while newer ones (or
gentle-ai's managed install) use homes under `~/.local/share/gentle-shell/install`
or `~/.pi`. The installer reads your existing data read-only and pins the same
homes for the Spotify build so nothing switches behind your back. It detects
them, in order, from: active `GENTLE_SHELL_HOME`/`GENTLE_PI_CONFIG_HOME`, the
sessions referenced by your app's `workspaces.json`, `~/.gentle-shell/config.json`,
and existing legacy vs managed data. It also never writes to the managed
install config directory.

If your setup is unusual, force a mode with `--homes`:

- `auto` (default): detect and preserve the existing homes.
- `legacy`: pin `~/.gentle-shell/agent` + `~/.gentle-shell/gentle-ai`.
- `natural` / `managed`: let the app use its default homes (for example a
  gentle-ai managed install keeps using its own homes).

Re-running the installer is safe and idempotent for your configuration; it
only refreshes the app files and generated launcher. If you later change your
Gentle Shell homes, run the installer again with `--homes auto`.

After installing, close any running Gentle Shell window and reopen it from the
launcher so new sessions start with the preserved homes. If a tab still shows
empty profiles, close Gentle Shell completely and reopen it (old background
sessions keep the environment they started with; conversations are saved).

Manual alternative (fresh installs; for an existing Gentle Shell use the installer above so
its homes are preserved): download
`gentle-shell-gpui-<version>-linux-x86_64.tar.gz` from the
[releases page](https://github.com/Andrez421/gentle-shell-gpui-spotify/releases/latest),
extract it and run `gentle-shell-gpui-<version>/gentle-shell-gpui`.

Runtime requirement on Linux: WebKitGTK 4.1 (`libwebkit2gtk-4.1-0` on
Debian/Ubuntu, `webkit2gtk-4.1` on Arch, `webkit2gtk4.1` on Fedora).

## 3. Connect Spotify and use the panel

1. Keep the **Spotify desktop app open and signed in** on this computer, or
   open Spotify on your phone with the same Spotify account, so a Spotify
   Connect device is available. Spotify Premium is required to control
   playback.
2. Open Gentle Shell and click the **♪** button in the top bar. On a fresh
   install **Spotify** is selected.
3. Click **Connect Spotify**: your browser opens Spotify's consent page; sign
   in with your own account and accept once. The token is stored only on this
   computer (`spotify-token.json`, owner-only permissions) and refreshed
   automatically.
4. Playback goes to your own Spotify Connect device. The app prefers the
   Spotify app on this computer (matched by the computer name), otherwise the
   active phone or desktop device. To force one, set
   `GENTLE_SHELL_SPOTIFY_DEVICE="Device name"` (for example your phone name)
   before launching, or write the same name to
   `~/.local/share/gentle-shell-gpui/spotify-device` (if supported by your
   build) / use the environment variable.
5. In the panel:
   - type in **“Buscar playlists en Spotify…”** and press Enter to search
     playlists; click one to play it (the search results close);
   - **Lista de reproducción** shows the playlist/queue songs; use
     **Mostrar/Ocultar**, the ↑/↓ buttons to reorder your local playback
     order, and click a song to play from there in that order;
   - play/pause, next and volume control your active Spotify device;
   - the Spotify logo with **“Reproducción desde Spotify”** is a link that
     opens the current track on `open.spotify.com`.

## 4. YouTube Music (third Ymusic button)

The Music panel has a third provider, **Ymusic**, with a one-click-style
connection similar to Spotify:

1. In the panel choose **Ymusic**. Click **Abrir YouTube Music** (or
   **Conectar YouTube Music**) and sign in at <https://music.youtube.com> in
   your usual browser (Chrome, Chromium, Brave, Edge or Firefox).
2. Back in the panel click **Conectar YouTube Music**. The app reads only the
   YouTube session from that browser (via `yt-dlp`), validates it, and stores
   the request headers and a private cookies file for playback in the app data
   folder, owner-only (`youtube-headers.json`, `youtube-cookies.txt`).
   If no signed-in session is found, the panel opens YouTube Music and asks you
   to sign in and click Connect again. Browser cookies are read only when you
   click **Conectar** (or when a browser-connected session expires and Ymusic
   refreshes it from the same browser while you use the panel); never at
   startup or while idle. `youtube-auth-source.txt` records whether the
   session came from a browser or from manual headers.
3. If browser import does not work (for example a locked keyring or an
   unsupported browser), expand **Usar cabeceras manuales**, copy the request
   headers from an authenticated `POST` to `youtubei/v1/browse` in DevTools
   (F12 → Network) and paste them there. Both flows use the same local storage.

Your library playlists load in the panel; click one to load and play its songs
(local audio through `mpv`, resolved by `yt-dlp`). The mood/search field
searches **songs** in YouTube Music: type any artist or song, pick a result and
it plays directly without needing a playlist (the search results become the
queue, so next moves through them). **Mis playlists** reloads your library.
The panel has play/pause, next, volume, a collapsible songs list, and a
**Reproducción desde YouTube Music** link to the current track. The first connection installs `ytmusicapi`, `yt-dlp` and
`secretstorage` into the app's own music toolchain Python (under
`~/.local/share/gentle-shell-gpui/toolchain/music/ytmusic-venv`), so it needs
network access once. Requirements: `mpv` on `PATH` for local playback and the
app's music toolchain (`uv`, installed when Music / gentle-stream is set up in
Configuration → Music); a missing dependency is reported in the panel.

To disconnect or clear YouTube Music data, delete `youtube-headers.json` and
`youtube-cookies.txt` from the app data folder.

## macOS and Windows

- **macOS**: the same code is portable (it includes a `hostname` fallback for
  the Spotify device name, and normalizes names like `MacBook Pro` ↔
  `MacBook-Pro.local`). Download the macOS `.dmg` from the release page once a
  macOS build is published; drag Gentle Shell to Applications and on first
  launch right-click → **Open** (not notarized). It still needs a Mac build
  validated on Apple hardware; Linux is the tested target today.
- **Windows**: deferred; the same Spotify pieces are cross-platform and the
  Music panel defaults to Spotify on Windows, but the build/installer still
  needs to be verified there.

## Limits and troubleshooting

- **No Client ID / setup screen**: create the app as in section 1 and paste
  the Client ID in the panel (or install with `--client-id`). If the app shows
  a 403 from Spotify, check that the Redirect URI is exactly
  `http://127.0.0.1:8888/callback`, that the app owner account has Spotify
  Premium, and that you are using the Client ID of your own app.
- **No device / no sound**: open the Spotify desktop app on this computer (or
  Spotify on your phone) and sign in; check your system audio output device
  (for example with `wiremix`/`pavucontrol` on Linux). “No Spotify device is
  available” means Spotify lists no Connect device.
- **Spotify-owned editorial playlists**: Spotify returns 404 for their track
  list, so they play by context without a song list; user and third-party
  playlists list their songs (first 100).
- **Reordering** applies to the app's ordered playback list when you tap a
  song; Spotify's live queue itself cannot be reordered through its API.
- **Token/Client ID paths**: Linux app data
  `~/.local/share/gentle-shell-gpui/`; macOS `~/Library/Application Support/gentle-shell-gpui/`.
  Files: `spotify-token.json` (owner-only), `spotify-client-id` (your Client
  ID).
- **YouTube Music no conecta / no lee el navegador**: iniciá sesión en
  `music.youtube.com` en Chrome/Chromium/Brave/Edge/Firefox y pulsá
  **Conectar YouTube Music** de nuevo; si el llavero está bloqueado o el
  navegador no se detecta, usá **Usar cabeceras manuales** (F12 → Red en una
  petición `POST` a `youtubei/v1/browse`). El audio local necesita `mpv` en el
  `PATH`; la primera conexión necesita red para instalar `ytmusicapi`/`yt-dlp`
  en el toolchain de música de la app.
- **YouTube Music sin playlists**: la lista sale de la biblioteca de la cuenta
  conectada (`Mis playlists` recarga la biblioteca). El campo de mood busca
  playlists de YouTube Music.
- **Privacy**: see [PRIVACY.md](PRIVACY.md). The app has no backend; tokens
  and listening metadata stay on your computer, are not used for profiling,
  recommendations, analytics or AI training, and Spotify is attributed with
  its logo and a link back to the current track.

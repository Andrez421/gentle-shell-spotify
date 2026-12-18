# Privacy

Gentle Shell (Spotify build) is a local desktop application. It has no server
operated by the project for Spotify data.

## Spotify data

- When you click **Connect Spotify**, the app uses Spotify's Authorization Code
  with PKCE flow and opens Spotify's consent page in your browser. The resulting
  OAuth token is stored only on your computer, in the app data folder
  (`spotify-token.json`, owner-only permissions on Unix) and refreshed locally.
- The app sends requests directly from your computer to the Spotify Web API to
  read your playback state, control playback on your own Spotify Connect device,
  search playlists, and read the tracks of a playlist you choose or that is
  currently playing.
- Playback metadata (track/artist names, queue, playlist names) is shown in the
  app and cached in memory for at most about one second to respect rate limits.
  It is not sent to this project, is not stored in a profile, is not used for
  recommendations, analytics or marketing, and is never used to train or feed
  machine learning or AI models.
- The app does not show or modify album artwork; when metadata is shown it
  carries the Spotify logo and a link back to the current track on
  open.spotify.com.

## YouTube Music data

- YouTube Music is optional (the **Ymusic** provider). The app does not read
  your browser at startup or while idle. When you explicitly click **Conectar
  YouTube Music**, it reads only the YouTube session cookies from your installed
  browser (Chrome, Chromium, Brave, Edge or Firefox) through the bundled
  `yt-dlp` reader, validates the account, and stores the request headers and a
  private cookies file locally in the app data folder (`youtube-headers.json`,
  `youtube-cookies.txt`, owner-only permissions on Unix). If that
  browser-sourced session later expires (YouTube rotates session cookies), the
  app may re-read the same browser session while you use Ymusic to refresh it;
  `youtube-auth-source.txt` records `browser` or `manual`. Manual headers are
  never refreshed from a browser. No browser password is read and no full
  browser database is kept.
- Alternatively you can paste the request headers manually; they are stored in
  the same owner-only file.
- Requests go directly from your computer to YouTube Music / ytmusicapi /
  yt-dlp to read your library playlists, playlist songs and song search results
  and to resolve audio streams for local playback with `mpv`. Nothing is sent to
  this project, stored in a profile, used for recommendations, analytics or
  marketing, or used to train or feed machine learning or AI models.
- YouTube Music content is attributed with a **Reproducción desde YouTube
  Music** link to the current track (`music.youtube.com`).

## Controls

- You can revoke the app's access at any time in your Spotify account
  (<https://www.spotify.com/account/apps/>).
- You can delete the local token file from `<app data dir>/spotify-token.json`.
  Linux: `~/.local/share/gentle-shell-gpui/`; macOS:
  `~/Library/Application Support/gentle-shell-gpui/`.
- For YouTube Music, delete `youtube-headers.json` and `youtube-cookies.txt`
  from the same app data folder (and sign out of `music.youtube.com` in the
  browser if desired).

## Contact

Open an issue in the project repository for any privacy question.

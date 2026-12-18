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

## Controls

- You can revoke the app's access at any time in your Spotify account
  (<https://www.spotify.com/account/apps/>).
- You can delete the local token file from `<app data dir>/spotify-token.json`.
  Linux: `~/.local/share/gentle-shell-gpui/`; macOS:
  `~/Library/Application Support/gentle-shell-gpui/`.

## Contact

Open an issue in the project repository for any privacy question.

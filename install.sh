#!/usr/bin/env bash
# Installs or removes the Gentle Shell (Spotify build) for the current Linux user.
set -euo pipefail

REPO="${GENTLE_SPOTIFY_REPO:-Andrez421/gentle-shell-gpui-spotify}"
PREFIX="${GENTLE_SPOTIFY_PREFIX:-$HOME/.local/opt/gentle-shell-gpui}"
BIN_DIR="${GENTLE_SPOTIFY_BIN_DIR:-$HOME/.local/bin}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DATA_DIR="${GENTLE_SHELL_GPUI_DATA_DIR:-$DATA_HOME/gentle-shell-gpui}"
APPS_DIR="$DATA_HOME/applications"
CLIENT_ID="${GENTLE_SHELL_SPOTIFY_CLIENT_ID:-}"
ASSET=""
UNINSTALL=0

usage() {
  cat <<'USAGE'
Usage: install.sh [options]

Installs the Gentle Shell (Spotify build) for the current Linux user.

Options:
  --client-id ID    Write ID to the app's spotify-client-id file (otherwise
                    the build's built-in Client ID is used).
  --prefix DIR      Install directory (default: ~/.local/opt/gentle-shell-gpui).
  --asset PATH|URL  Use a specific release tarball instead of downloading the
                    latest release from GitHub.
  --repo OWNER/REPO GitHub repo with the release (default: Andrez421/gentle-shell-gpui-spotify).
  --uninstall       Remove the app, launcher and desktop entry (keeps app data).
  -h, --help        Show this help.
USAGE
}

while (($# > 0)); do
  case "$1" in
    --client-id)
      CLIENT_ID="${2:-}"
      shift 2
      ;;
    --prefix)
      PREFIX="${2:-}"
      shift 2
      ;;
    --asset)
      ASSET="${2:-}"
      shift 2
      ;;
    --repo)
      REPO="${2:-}"
      shift 2
      ;;
    --uninstall)
      UNINSTALL=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "This installer is for Linux. On macOS, download the .dmg from the release page." >&2
  exit 1
fi

desktop_file="$APPS_DIR/gentle-shell-gpui.desktop"
icon_file="$PREFIX/gentle-shell-gpui.png"
link_file="$BIN_DIR/gentle-shell-gpui"

if [[ $UNINSTALL == 1 ]]; then
  rm -f "$desktop_file" "$link_file"
  rm -rf "$PREFIX"
  echo "Removed Gentle Shell (Spotify build). App data in $DATA_DIR was kept."
  exit 0
fi

case "$(uname -m)" in
  x86_64 | amd64) arch=x86_64 ;;
  aarch64 | arm64) arch=aarch64 ;;
  *)
    echo "unsupported architecture: $(uname -m)" >&2
    exit 2
    ;;
esac

fetch() { # url dest
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$2" "$1"
  else
    echo "need curl or wget to download the release" >&2
    exit 1
  fi
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
asset_file=""

if [[ -n "$ASSET" ]]; then
  if [[ -f "$ASSET" ]]; then
    asset_file="$ASSET"
  else
    asset_file="$tmp/$(basename "${ASSET%%\?*}")"
    echo "Downloading $ASSET"
    fetch "$ASSET" "$asset_file"
  fi
else
  latest="$(curl -fsSIL -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest" || true)"
  tag="${latest##*/tag/}"
  if [[ -z "$tag" || "$tag" == "$latest" ]]; then
    echo "Could not find a published release at https://github.com/$REPO/releases" >&2
    echo "Download a release tarball manually and pass it with --asset PATH." >&2
    exit 1
  fi
  version="${tag#v}"
  name="gentle-shell-gpui-${version}-linux-${arch}.tar.gz"
  url="https://github.com/$REPO/releases/download/${tag}/${name}"
  asset_file="$tmp/$name"
  echo "Downloading $name"
  fetch "$url" "$asset_file"
fi

tar -C "$tmp" -xzf "$asset_file"
pkg_dir="$(find "$tmp" -mindepth 1 -maxdepth 1 -type d -name 'gentle-shell-gpui-*' | head -n 1)"
if [[ -z "$pkg_dir" ]]; then
  echo "The tarball has no gentle-shell-gpui-* folder." >&2
  exit 1
fi

mkdir -p "$PREFIX" "$BIN_DIR" "$APPS_DIR"
install -m 755 "$pkg_dir/gentle-shell-gpui" "$PREFIX/gentle-shell-gpui"
install -m 755 "$pkg_dir/gentle-shell-server" "$PREFIX/gentle-shell-server"
if [[ -f "$pkg_dir/gentle-shell-gpui.png" ]]; then
  install -m 644 "$pkg_dir/gentle-shell-gpui.png" "$icon_file"
fi
ln -sf "$PREFIX/gentle-shell-gpui" "$link_file"

cat >"$desktop_file" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Gentle Shell
GenericName=AI Coding Shell
Comment=Gentle Shell with Spotify in the Music panel
Exec=$PREFIX/gentle-shell-gpui %f
Icon=$icon_file
Terminal=false
Categories=Development;IDE;
Keywords=terminal;ai;agent;shell;spotify;
StartupNotify=true
StartupWMClass=dev.gentle-shell.gpui
EOF
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APPS_DIR" >/dev/null 2>&1 || true
fi

if [[ -n "$CLIENT_ID" ]]; then
  mkdir -p "$DATA_DIR"
  printf '%s\n' "$CLIENT_ID" >"$DATA_DIR/spotify-client-id"
fi

if command -v ldconfig >/dev/null 2>&1 && ! ldconfig -p 2>/dev/null | grep -q 'libwebkit2gtk-4.1'; then
  cat >&2 <<'WARN'
Warning: WebKitGTK 4.1 runtime was not found; the app needs it to start.
  Debian/Ubuntu: sudo apt install libwebkit2gtk-4.1-0
  Arch:          sudo pacman -S webkit2gtk-4.1
  Fedora:        sudo dnf install webkit2gtk4.1
WARN
fi

cat <<EOF
Installed Gentle Shell (Spotify build) at $PREFIX
Launcher: $desktop_file
Command:  $link_file

Next (one-time Spotify setup, about two minutes):
  1. Open https://developer.spotify.com/dashboard and create your own free app.
     Add the Redirect URI: http://127.0.0.1:8888/callback
     Select Web API if asked, save, then copy the app's Client ID.
  2. Give that Client ID to Gentle Shell:
     - if you did not pass --client-id, open Gentle Shell, click the music
       button (top bar), paste the Client ID in the setup screen and Save; or
     - re-run this installer with: --client-id YOUR_CLIENT_ID
  3. Keep the Spotify desktop app open on this computer (or Spotify on your
     phone) signed in with Spotify Premium, then click Connect Spotify.
EOF

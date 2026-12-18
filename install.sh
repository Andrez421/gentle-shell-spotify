#!/usr/bin/env bash
# Installs or removes the Gentle Shell (Spotify build) for the current Linux
# user. It only adds this build and its launcher; existing Gentle Shell
# homes (profiles, MCP, skills, sessions, settings) are read, never changed.
set -euo pipefail

REPO="${GENTLE_SPOTIFY_REPO:-Andrez421/gentle-shell-gpui-spotify}"
PREFIX="${GENTLE_SPOTIFY_PREFIX:-$HOME/.local/opt/gentle-shell-gpui}"
BIN_DIR="${GENTLE_SPOTIFY_BIN_DIR:-$HOME/.local/bin}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DATA_DIR="${GENTLE_SHELL_GPUI_DATA_DIR:-$DATA_HOME/gentle-shell-gpui}"
APPS_DIR="$DATA_HOME/applications"
CLIENT_ID="${GENTLE_SHELL_SPOTIFY_CLIENT_ID:-}"
HOMES_MODE="${GENTLE_SPOTIFY_HOMES:-auto}"
ASSET=""
UNINSTALL=0

usage() {
  cat <<'USAGE'
Usage: install.sh [options]

Installs the Gentle Shell (Spotify build) for the current Linux user.

Options:
  --client-id ID    Write ID to the app's spotify-client-id file (otherwise
                    configure it in Music -> setup screen).
  --homes MODE      How to keep the existing Gentle Shell homes (default: auto):
                    auto    detect the homes the current app/data uses
                    legacy  use ~/.gentle-shell/agent + ~/.gentle-shell/gentle-ai
                    natural let the app choose (fresh install / managed install)
                    managed same as natural (managed install keeps its homes)
  --prefix DIR      Install directory (default: ~/.local/opt/gentle-shell-gpui).
  --asset PATH|URL  Use a specific release tarball instead of downloading the
                    latest release from GitHub.
  --repo OWNER/REPO GitHub repo with the release (default: Andrez421/gentle-shell-gpui-spotify).
  --uninstall       Remove the app, launcher and desktop entry (keeps app data).
  -h, --help        Show this help.

Existing Gentle Shell profiles, MCP servers, skills, sessions, settings and
provider sign-ins are never modified. The installer only writes its own
prefix, launcher, desktop entry and (with --client-id) the Spotify Client ID.
USAGE
}

while (($# > 0)); do
  case "$1" in
    --client-id)
      CLIENT_ID="${2:-}"
      shift 2
      ;;
    --homes)
      HOMES_MODE="${2:-}"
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

case "$HOMES_MODE" in
  auto | legacy | natural | managed) ;;
  *)
    echo "invalid --homes value: $HOMES_MODE (use auto, legacy, natural or managed)" >&2
    exit 2
    ;;
esac

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "This installer is for Linux. On macOS, download the .dmg from the release page." >&2
  exit 1
fi

desktop_file="$APPS_DIR/gentle-shell-gpui.desktop"
icon_file="$PREFIX/gentle-shell-gpui.png"
link_file="$BIN_DIR/gentle-shell-gpui"
launch_file="$PREFIX/gentle-shell-spotify-launch"
managed_root="${GENTLE_SHELL_MANAGED_ROOT:-$HOME/.local/share/gentle-shell/install}"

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

sh_quote() { # single-quote a string for sh
  printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

# -- homes detection (read-only) --------------------------------------------

nonempty_dir() {
  [[ -d "$1" ]] && [[ -n "$(ls -A "$1" 2>/dev/null | head -n 1)" ]]
}

has_user_content() { # agent_dir config_dir
  local agent="$1" cfg="$2"
  [[ -f "$agent/settings.json" ]] && grep -qE '"defaultProvider"|"defaultModel"|"defaultThinkingLevel"|"skills"' "$agent/settings.json" 2>/dev/null && return 0
  [[ -f "$agent/mcp.json" ]] && grep -qE '"(chrome-devtools|playwright|codegraph|open-design)"' "$agent/mcp.json" 2>/dev/null && return 0
  nonempty_dir "$agent/sessions" && return 0
  [[ -f "$cfg/profiles.json" ]] && grep -q '"model"' "$cfg/profiles.json" 2>/dev/null && return 0
  return 1
}

legacy_has_content() {
  has_user_content "$HOME/.gentle-shell/agent" "$HOME/.gentle-shell/gentle-ai"
}

managed_is_active() { # root
  local root="$1"
  [[ -f "$root/installation.json" ]] || return 1
  has_user_content "$root/agent" "$root/config"
}

newest_content_mtime() { # agent_dir config_dir
  local agent="$1" cfg="$2"
  local list=""
  local f
  for f in "$agent/settings.json" "$agent/mcp.json" "$cfg/profiles.json" "$cfg/models.json"; do
    [[ -f "$f" ]] && list="$list $f"
  done
  if [[ -d "$agent/sessions" ]]; then
    list="$list $(find "$agent/sessions" -type f -name '*.jsonl' 2>/dev/null | head -n 3 | tr '\n' ' ')"
  fi
  [[ -n "$list" ]] || return 1
  # shellcheck disable=SC2086
  stat -c '%Y' $list 2>/dev/null | sort -nr | head -n 1
}

config_home_for_agent() { # agent_dir
  local agent="${1%/}" parent cfg
  case "$agent" in
    "$HOME/.gentle-shell/agent") printf '%s\n' "$HOME/.gentle-shell/gentle-ai" && return 0 ;;
    "$HOME/.pi/agent") printf '%s\n' "$HOME/.pi/gentle-ai" && return 0 ;;
  esac
  parent="$(dirname "$agent")"
  if [[ -d "$parent/config/gentle-ai" ]]; then
    printf '%s\n' "$parent/config/gentle-ai"
  elif [[ -d "$parent/config" ]] && [[ -f "$parent/config/gentle-shell.json" || -f "$parent/config/profiles.json" ]]; then
    printf '%s\n' "$parent/config"
  elif [[ -d "$parent/gentle-ai" ]]; then
    printf '%s\n' "$parent/gentle-ai"
  else
    printf '%s\n' "$parent/gentle-ai"
  fi
}

detect_agent_from_workspaces() {
  local ws="$1" path base best="" best_m=-1 m
  [[ -f "$ws" ]] || return 1
  while IFS= read -r path; do
    case "$path" in
      */sessions/*) base="${path%/sessions/*}" ;;
      *) continue ;;
    esac
    [[ -d "$base" ]] || continue
    m="$(stat -c '%Y' "$path" 2>/dev/null || echo 0)"
    if (( m >= best_m )); then
      best="$base"
      best_m=$m
    fi
  done < <(grep -oE '"(/|[A-Za-z]:)[^"]*/sessions/[^"]*\.jsonl"' "$ws" 2>/dev/null | tr -d '"')
  [[ -n "$best" ]] || return 1
  printf '%s\n' "$best"
}

# Prints:
#   legacy|<agent>|<config>   isolated/link/custom homes: wrapper must pin them
#   managed                   managed install keeps its own homes
#   natural                   no override (fresh install, app default)
detect_homes() {
  local ws="$DATA_DIR/workspaces.json"
  local agent cfg mode

  if [[ "$HOMES_MODE" == "legacy" ]]; then
    printf 'legacy|%s|%s\n' "$HOME/.gentle-shell/agent" "$HOME/.gentle-shell/gentle-ai"
    return 0
  fi
  if [[ "$HOMES_MODE" == "managed" || "$HOMES_MODE" == "natural" ]]; then
    printf 'natural\n'
    return 0
  fi

  # 1. Explicit active environment (e.g. installer run from a Gentle Shell tab).
  if [[ -n "${GENTLE_SHELL_HOME:-}" && -n "${GENTLE_PI_CONFIG_HOME:-}" && -d "${GENTLE_SHELL_HOME}" ]]; then
    agent="${GENTLE_SHELL_HOME%/}"
    cfg="${GENTLE_PI_CONFIG_HOME%/}"
    if [[ "$agent" == "$managed_root/agent" || ( -f "$(dirname "$agent")/installation.json" && -f "$cfg/gentle-shell.json" ) ]]; then
      printf 'managed\n'
    else
      printf 'legacy|%s|%s\n' "$agent" "$cfg"
    fi
    return 0
  fi

  # 2. Sessions saved in workspaces.json point at the real agent home.
  agent="$(detect_agent_from_workspaces "$ws" || true)"
  if [[ -n "$agent" && -d "$agent" ]]; then
    cfg="$(config_home_for_agent "$agent")"
    if [[ "$agent" == "$managed_root/agent" || ( -f "$(dirname "$agent")/installation.json" && -f "$cfg/gentle-shell.json" ) ]]; then
      printf 'managed\n'
    else
      printf 'legacy|%s|%s\n' "$agent" "$cfg"
    fi
    return 0
  fi

  # 3. ~/.gentle-shell/config.json home mode (read-only).
  if [[ -f "$HOME/.gentle-shell/config.json" ]]; then
    mode="$(tr -d '\n\r' <"$HOME/.gentle-shell/config.json" \
      | sed -n 's/.*"home"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
    case "$mode" in
      "" | isolated)
        agent="$HOME/.gentle-shell/agent"
        cfg="$HOME/.gentle-shell/gentle-ai"
        ;;
      link)
        agent="$HOME/.pi/agent"
        cfg="$HOME/.pi/gentle-ai"
        ;;
      /*)
        agent="${mode%/}"
        cfg="$(config_home_for_agent "$agent")"
        ;;
      *)
        agent="$HOME/.gentle-shell/agent"
        cfg="$HOME/.gentle-shell/gentle-ai"
        ;;
    esac
    if [[ -d "$agent" ]] && has_user_content "$agent" "$cfg"; then
      if [[ "$agent" == "$managed_root/agent" || ( -f "$(dirname "$agent")/installation.json" && -f "$cfg/gentle-shell.json" ) ]]; then
        printf 'managed\n'
      else
        printf 'legacy|%s|%s\n' "$agent" "$cfg"
      fi
      return 0
    fi
  fi

  # 4. Existing legacy data vs managed install defaults.
  local legacy=0 managed=0
  legacy_has_content && legacy=1
  managed_is_active "$managed_root" && managed=1
  if [[ $legacy == 1 && $managed == 0 ]]; then
    printf 'legacy|%s|%s\n' "$HOME/.gentle-shell/agent" "$HOME/.gentle-shell/gentle-ai"
    return 0
  fi
  if [[ $managed == 1 && $legacy == 0 ]]; then
    printf 'managed\n'
    return 0
  fi
  if [[ $legacy == 1 && $managed == 1 ]]; then
    local lm=0 mm=0
    lm="$(newest_content_mtime "$HOME/.gentle-shell/agent" "$HOME/.gentle-shell/gentle-ai" || echo 0)"
    mm="$(newest_content_mtime "$managed_root/agent" "$managed_root/config" || echo 0)"
    if [[ "$lm" -gt "$mm" ]]; then
      printf 'legacy|%s|%s\n' "$HOME/.gentle-shell/agent" "$HOME/.gentle-shell/gentle-ai"
    else
      printf 'managed\n'
    fi
    return 0
  fi

  printf 'natural\n'
}

is_managed_launcher() { # launcher managed_root
  local path="$1" root="$2" real
  real="$(readlink -f "$path" 2>/dev/null || printf '%s' "$path")"
  case "$real" in
    "$root"/* | */gentle-shell/install/* | */gentle-shell/install/supervisor) return 0 ;;
  esac
  if grep -q "shell launch" "$path" 2>/dev/null && grep -q "shell install" "$path" 2>/dev/null; then
    return 0
  fi
  return 1
}

find_nonmanaged_launcher() { # prefix managed_root
  local prefix="$1" root="$2" cand js node
  local candidates=()
  candidates+=("${GENTLE_SHELL_BIN:-}")
  candidates+=("$(command -v gentle-shell 2>/dev/null || true)")
  candidates+=("$HOME/.local/bin/gentle-shell" "$HOME/.local/share/mise/shims/gentle-shell" "/usr/bin/gentle-shell" "/usr/local/bin/gentle-shell")
  for cand in "${candidates[@]}"; do
    [[ -n "$cand" && -x "$cand" ]] || continue
    if ! is_managed_launcher "$cand" "$root"; then
      printf '%s\n' "$cand"
      return 0
    fi
  done

  # No user-wide launcher: run an installed gentle-pi JS directly (never the
  # managed supervisor binding, which would force the managed homes).
  for js in \
    "$HOME/.pi/agent/npm/node_modules/gentle-pi/bin/gentle-shell.mjs" \
    "$HOME/.local/lib/node_modules/gentle-pi/bin/gentle-shell.mjs" \
    "$root/prefix/lib/node_modules/gentle-pi/bin/gentle-shell.mjs"; do
    [[ -f "$js" ]] && break
    js=""
  done
  if [[ -n "$js" ]]; then
    if [[ -x "$js" ]]; then
      printf '%s\n' "$js"
      return 0
    fi
    for node in "$root/runtime/node/bin/node" \
      "$(command -v node 2>/dev/null || true)" \
      "$HOME/.local/share/mise/shims/node" \
      "/usr/bin/node"; do
      if [[ -n "$node" && -x "$node" ]]; then
        mkdir -p "$prefix"
        cat >"$prefix/gentle-shell-spotify-agent" <<EOF
#!/bin/sh
exec $(sh_quote "$node") $(sh_quote "$js") "\$@"
EOF
        chmod +x "$prefix/gentle-shell-spotify-agent"
        printf '%s\n' "$prefix/gentle-shell-spotify-agent"
        return 0
      fi
    done
  fi
  return 1
}

# -- download/install --------------------------------------------------------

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

# Build a launcher that preserves the existing homes without editing them.
detected="$(detect_homes)"
homes_kind="${detected%%|*}"
detected_agent=""
detected_config=""
if [[ "$homes_kind" == "legacy" ]]; then
  IFS='|' read -r _ detected_agent detected_config <<<"$detected"
  detected_launcher="$(find_nonmanaged_launcher "$PREFIX" "$managed_root" || true)"
  if [[ -z "$detected_launcher" ]]; then
    echo "Could not find a gentle-shell launcher for the existing homes in $detected_agent." >&2
    echo "Install gentle-pi/gentle-shell or set GENTLE_SHELL_BIN, then run the installer again." >&2
    exit 1
  fi
fi

{
  echo '#!/bin/sh'
  echo '# Generated by the Gentle Shell Spotify installer. It only exports the'
  echo '# existing homes so the app keeps its profiles, MCP, skills and settings.'
  if [[ "$homes_kind" == "legacy" ]]; then
    if [[ -n "${detected_launcher:-}" ]]; then
      printf 'export GENTLE_SHELL_BIN=%s\n' "$(sh_quote "$detected_launcher")"
    fi
    printf 'export GENTLE_SHELL_HOME=%s\n' "$(sh_quote "$detected_agent")"
    printf 'export GENTLE_PI_CONFIG_HOME=%s\n' "$(sh_quote "$detected_config")"
    printf 'export GENTLE_PI_AGENT_HOME=%s\n' "$(sh_quote "$detected_agent")"
  fi
  printf 'exec %s "$@"\n' "$(sh_quote "$PREFIX/gentle-shell-gpui")"
} >"$launch_file"
chmod 755 "$launch_file"

ln -sf "$launch_file" "$link_file"

cat >"$desktop_file" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Gentle Shell
GenericName=AI Coding Shell
Comment=Gentle Shell with Spotify in the Music panel
Exec=$launch_file %f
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

if ! command -v mpv >/dev/null 2>&1; then
  echo "Note: YouTube Music local playback (Ymusic) needs mpv on PATH." >&2
fi

if command -v ldconfig >/dev/null 2>&1 && ! ldconfig -p 2>/dev/null | grep -q 'libwebkit2gtk-4.1'; then
  cat >&2 <<'WARN'
Warning: WebKitGTK 4.1 runtime was not found; the app needs it to start.
  Debian/Ubuntu: sudo apt install libwebkit2gtk-4.1-0
  Arch:          sudo pacman -S webkit2gtk-4.1
  Fedora:        sudo dnf install webkit2gtk4.1
WARN
fi

case "$homes_kind" in
  legacy)
    homes_note="preserving existing homes: $detected_agent + $detected_config"
    ;;
  managed)
    homes_note="using the detected gentle-ai managed install homes (left untouched)"
    ;;
  *)
    homes_note="using the app's default homes (left untouched)"
    ;;
esac

cat <<EOF
Installed Gentle Shell (Spotify build) at $PREFIX
Launcher: $desktop_file
Command:  $link_file
Config:   $homes_note

If Gentle Shell was open, close all its windows and reopen it from the
launcher so its sessions start with these homes (your data is not moved).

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

Optional YouTube Music (third button, Ymusic):
  Choose Ymusic, open YouTube Music, sign in in Chrome/Chromium/Brave/Edge/
  Firefox, then click Connect YouTube Music. First connect installs its helper;
  local playback needs mpv on PATH.
EOF

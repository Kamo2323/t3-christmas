#!/usr/bin/env bash
# T3 Code Christmas Edition installer for macOS and Linux
# Background auto-updates are OFF by default (opt-in only).
#
# Standard install (auto-update OFF):
#   curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash
# Non-interactive install (for AI agents, auto-update OFF):
#   curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash -s -- --no-auto-update
# Opt-in background auto-updates (checks manifest.json every 6 hours + login):
#   curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash -s -- --auto-update
# Uninstall:
#   curl -fsSL https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.sh | bash -s -- --uninstall

set -euo pipefail

INSTALL_DIR="${HOME}/.t3-christmas"
THEME_DIR="${HOME}/.t3/userdata/themes"
REPO="Kamo2323/t3-christmas"
BRANCH="main"
AUTO_UPDATE=0
NO_AUTO_UPDATE=0
WITH_THEME=0
CHECK_ONLY=0
UNINSTALL=0
LOCAL_ZIP=""
LOCAL_THEME=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --install-dir) INSTALL_DIR="$2"; shift 2 ;;
    --theme-dir) THEME_DIR="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    --branch) BRANCH="$2"; shift 2 ;;
    --auto-update) AUTO_UPDATE=1; shift ;;
    --no-auto-update) NO_AUTO_UPDATE=1; shift ;;
    --with-theme) WITH_THEME=1; shift ;;
    --check-only) CHECK_ONLY=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    --local-zip) LOCAL_ZIP="$2"; shift 2 ;;
    --local-theme) LOCAL_THEME="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

DIST_DIR="${INSTALL_DIR}/dist"
VERSION_FILE="${INSTALL_DIR}/version.txt"
SELF_SCRIPT="${INSTALL_DIR}/install.sh"
LAUNCH_AGENT_LABEL="com.kamo2323.t3-christmas"
LAUNCH_AGENT_PLIST="${HOME}/Library/LaunchAgents/${LAUNCH_AGENT_LABEL}.plist"

log() {
  if [ "$CHECK_ONLY" -eq 0 ]; then
    printf '%s\n' "$*"
  fi
}

if [ "$UNINSTALL" -eq 1 ]; then
  if [ "$(uname -s)" = "Darwin" ] && [ -f "$LAUNCH_AGENT_PLIST" ]; then
    launchctl unload "$LAUNCH_AGENT_PLIST" 2>/dev/null || true
    rm -f "$LAUNCH_AGENT_PLIST"
  elif command -v crontab >/dev/null 2>&1; then
    (crontab -l 2>/dev/null | grep -v "t3-christmas/install.sh" || true) | crontab - 2>/dev/null || true
  fi
  rm -rf "$INSTALL_DIR"
  rm -f "${THEME_DIR}/t3-christmas-dark.json"
  printf 'Removed T3 Code Christmas Edition files and any scheduled auto-updater.\n'
  printf 'In T3 Code, click View > Restore Bundled Frontend to return to the stock build.\n'
  exit 0
fi

MANIFEST_URL="https://raw.githubusercontent.com/${REPO}/${BRANCH}/manifest.json"
SCRIPT_URL="https://raw.githubusercontent.com/${REPO}/${BRANCH}/install.sh"
TARGET_VERSION="local"
ZIP_URL=""
THEME_URL=""

json_field() {
  local json="$1"
  local key="$2"
  printf '%s\n' "$json" | awk -v k="\"${key}\"" '
    index($0, k) {
      s = substr($0, index($0, k) + length(k))
      sub(/^[[:space:]]*:[[:space:]]*"/, "", s)
      sub(/".*$/, "", s)
      print s
      exit
    }
  '
}

if [ -z "$LOCAL_ZIP" ]; then
  MANIFEST_JSON="$(curl -fsSL -H 'Cache-Control: no-cache' "$MANIFEST_URL")"
  TARGET_VERSION="$(json_field "$MANIFEST_JSON" "version")"
  ZIP_URL="$(json_field "$MANIFEST_JSON" "zipUrl")"
  THEME_URL="$(json_field "$MANIFEST_JSON" "themeUrl")"

  if [ -z "$TARGET_VERSION" ] || [ -z "$ZIP_URL" ]; then
    echo "Failed to read manifest from ${MANIFEST_URL}" >&2
    exit 1
  fi

  if [ "$CHECK_ONLY" -eq 1 ] && [ -f "$VERSION_FILE" ] && [ -f "${DIST_DIR}/index.html" ]; then
    CURRENT_VERSION="$(cat "$VERSION_FILE")"
    if [ "$CURRENT_VERSION" = "$TARGET_VERSION" ]; then
      exit 0
    fi
  fi
else
  TARGET_VERSION="local-test"
fi

mkdir -p "$INSTALL_DIR" "$DIST_DIR"

TMP_WORK="$(mktemp -d "${INSTALL_DIR}/staging.XXXXXX")"
cleanup() {
  rm -rf "$TMP_WORK"
}
trap cleanup EXIT

TMP_ZIP="${TMP_WORK}/payload.zip"
EXTRACT_DIR="${TMP_WORK}/extracted"
mkdir -p "$EXTRACT_DIR"

if [ -n "$LOCAL_ZIP" ]; then
  cp "$LOCAL_ZIP" "$TMP_ZIP"
else
  log "Downloading T3 Code Christmas Edition v${TARGET_VERSION}..."
  curl -fsSL "$ZIP_URL" -o "$TMP_ZIP"
fi

UNZIP_RC=0
unzip -q "$TMP_ZIP" -d "$EXTRACT_DIR" || UNZIP_RC=$?
if [ "$UNZIP_RC" -gt 1 ]; then
  echo "Failed to extract archive (unzip exit code ${UNZIP_RC})." >&2
  exit "$UNZIP_RC"
fi

SRC_ROOT="$EXTRACT_DIR"
if [ ! -f "${SRC_ROOT}/index.html" ]; then
  if [ -f "${EXTRACT_DIR}/dist/index.html" ]; then
    SRC_ROOT="${EXTRACT_DIR}/dist"
  else
    echo "Archive did not contain index.html." >&2
    exit 1
  fi
fi

# Copy new assets first so T3 Code's index.html watcher reloads cleanly with every chunk present.
if [ -d "${SRC_ROOT}/assets" ]; then
  mkdir -p "${DIST_DIR}/assets"
  cp -Rf "${SRC_ROOT}/assets/." "${DIST_DIR}/assets/"
fi

for entry in "${SRC_ROOT}"/*; do
  [ -e "$entry" ] || continue
  name="$(basename "$entry")"
  if [ "$name" = "index.html" ] || [ "$name" = "assets" ]; then
    continue
  fi
  cp -Rf "$entry" "${DIST_DIR}/"
done

# Replace index.html atomically last to trigger a single clean hot-reload.
cp -f "${SRC_ROOT}/index.html" "${DIST_DIR}/.index.html.tmp"
mv -f "${DIST_DIR}/.index.html.tmp" "${DIST_DIR}/index.html"

# Prune old hashed asset files no longer referenced by this build.
if [ -d "${SRC_ROOT}/assets" ] && [ -d "${DIST_DIR}/assets" ]; then
  for existing in "${DIST_DIR}/assets"/*; do
    [ -f "$existing" ] || continue
    base="$(basename "$existing")"
    if [ ! -f "${SRC_ROOT}/assets/${base}" ]; then
      rm -f "$existing"
    fi
  done
fi

# Only install standalone theme JSON if explicitly requested (--with-theme or --local-theme).
if [ "$WITH_THEME" -eq 1 ] || [ -n "$LOCAL_THEME" ]; then
  mkdir -p "$THEME_DIR"
  TMP_THEME="${THEME_DIR}/.t3-christmas-dark.json.tmp"
  if [ -n "$LOCAL_THEME" ]; then
    cp -f "$LOCAL_THEME" "$TMP_THEME"
  elif [ -n "$THEME_URL" ]; then
    curl -fsSL "$THEME_URL" -o "$TMP_THEME"
  fi
  if [ -f "$TMP_THEME" ]; then
    mv -f "$TMP_THEME" "${THEME_DIR}/t3-christmas-dark.json"
  fi
fi

printf '%s\n' "$TARGET_VERSION" > "$VERSION_FILE"

# Ask once when running interactively in a terminal (default: No).
if [ "$CHECK_ONLY" -eq 0 ] && [ "$AUTO_UPDATE" -eq 0 ] && [ "$NO_AUTO_UPDATE" -eq 0 ] && [ -t 0 ]; then
  printf 'Enable optional background auto-updates every 6 hours? [y/N] '
  read -r REPLY || REPLY=""
  case "$REPLY" in
    y|Y|yes|YES) AUTO_UPDATE=1 ;;
  esac
fi

if [ "$AUTO_UPDATE" -eq 1 ]; then
  if [ -z "$LOCAL_ZIP" ]; then
    curl -fsSL "$SCRIPT_URL" -o "$SELF_SCRIPT"
    chmod +x "$SELF_SCRIPT"
  fi

  if [ -f "$SELF_SCRIPT" ]; then
    if [ "$(uname -s)" = "Darwin" ]; then
      mkdir -p "${HOME}/Library/LaunchAgents"
      cat > "$LAUNCH_AGENT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${LAUNCH_AGENT_LABEL}</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/env</string>
    <string>bash</string>
    <string>${SELF_SCRIPT}</string>
    <string>--check-only</string>
    <string>--install-dir</string>
    <string>${INSTALL_DIR}</string>
    <string>--theme-dir</string>
    <string>${THEME_DIR}</string>
    <string>--repo</string>
    <string>${REPO}</string>
    <string>--branch</string>
    <string>${BRANCH}</string>
  </array>
  <key>StartInterval</key>
  <integer>21600</integer>
  <key>RunAtLoad</key>
  <true/>
</dict>
</plist>
EOF
      launchctl unload "$LAUNCH_AGENT_PLIST" 2>/dev/null || true
      launchctl load "$LAUNCH_AGENT_PLIST"
      log "Background auto-updates enabled via launchd (checks manifest.json every 6 hours and on login)."
    elif command -v crontab >/dev/null 2>&1; then
      CRON_LINE="0 */6 * * * ${SELF_SCRIPT} --check-only --install-dir \"${INSTALL_DIR}\" --theme-dir \"${THEME_DIR}\" --repo \"${REPO}\" --branch \"${BRANCH}\" >/dev/null 2>&1"
      (crontab -l 2>/dev/null | grep -v "t3-christmas/install.sh" || true; printf '%s\n' "$CRON_LINE") | crontab -
      log "Background auto-updates enabled via user crontab (checks manifest.json every 6 hours)."
    fi
  fi
fi

if [ "$CHECK_ONLY" -eq 0 ]; then
  CLIP_NOTE=""
  if command -v pbcopy >/dev/null 2>&1; then
    printf '%s' "$DIST_DIR" | pbcopy
    CLIP_NOTE=" (copied to your clipboard)"
  elif command -v wl-copy >/dev/null 2>&1; then
    printf '%s' "$DIST_DIR" | wl-copy
    CLIP_NOTE=" (copied to your clipboard)"
  elif command -v xclip >/dev/null 2>&1; then
    printf '%s' "$DIST_DIR" | xclip -selection clipboard
    CLIP_NOTE=" (copied to your clipboard)"
  fi

  printf '\nT3 Code Christmas Edition v%s installed.\n\n' "$TARGET_VERSION"
  printf '1. In T3 Code Desktop, open View > Use Custom Frontend...\n'
  printf '2. Paste this path%s and click Trust and Use:\n   %s\n\n' "$CLIP_NOTE" "$DIST_DIR"
  printf 'Use the stock T3 Code dark theme (use one mode at a time).\n'
  if [ "$AUTO_UPDATE" -eq 0 ]; then
    printf 'Background auto-updates are OFF. Re-run this command anytime to update, or pass --auto-update to opt in.\n'
  fi
fi

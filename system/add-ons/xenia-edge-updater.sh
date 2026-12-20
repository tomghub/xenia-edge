#!/usr/bin/env bash
set -eu

URL="https://github.com/dcwestra/xenia-edge/releases/latest/download/xenia-edge-batocera-x86_64.tar.xz"
DEST_DIR="/userdata/system/add-ons"
DEST_BIN="$DEST_DIR/xenia_edge"
USR_DIR="/usr/bin/xenia-edge"
USR_BIN="$USR_DIR/xenia_edge"
STAMP=$(date +%Y%m%d-%H%M%S)

TMP=$(mktemp -d /userdata/system/.xenia-edge-upd.XXXXXX)
trap 'rm -rf "$TMP"' EXIT

ARCHIVE="$TMP/xenia-edge-batocera-x86_64.tar.xz"

echo "Downloading latest xenia-edge release..."
curl -fL --retry 3 --progress-bar -o "$ARCHIVE" "$URL"

echo "Extracting xenia_edge..."
BIN_PATH=$(tar -tJf "$ARCHIVE" | grep -E '(^|/)xenia_edge$' | head -n 1)
[ -n "$BIN_PATH" ] || { echo "ERROR: xenia_edge not found in archive." >&2; read -r _; exit 1; }
tar -C "$TMP" -xJf "$ARCHIVE" "$BIN_PATH"

mkdir -p "$DEST_DIR"
if [ -f "$DEST_BIN" ]; then
  cp -a "$DEST_BIN" "$DEST_BIN.bak-$STAMP"
fi
cp -f "$TMP/$BIN_PATH" "$DEST_BIN"
chmod 755 "$DEST_BIN"

echo "Copying binary to $USR_DIR..."
REMOTED_RW=0
if ! mkdir -p "$USR_DIR" 2>/dev/null; then
  mount -o remount,rw /
  REMOTED_RW=1
  mkdir -p "$USR_DIR"
fi

cp -f "$DEST_BIN" "$USR_BIN"
chmod 755 "$USR_BIN"

if [ "$REMOTED_RW" -eq 1 ]; then
  mount -o remount,ro / || true
fi

echo "Update complete: $DEST_BIN and $USR_BIN"
echo "Press Enter or wait 5 seconds to exit..."
read -r -t 5 _ || true


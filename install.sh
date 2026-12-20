#!/bin/sh
set -eu

URL="https://github.com/dcwestra/xenia-edge/releases/latest/download/xenia-edge-batocera-x86_64.tar.xz"
DEST_DIR="/userdata/system/add-ons"
DEST_BIN="$DEST_DIR/xenia_edge"

SERVICE_URL="https://raw.githubusercontent.com/tomghub/xenia-edge/edge-linux/system/services/xenia_edge"
SERVICE_DIR="/userdata/system/services"
SERVICE_DEST="$SERVICE_DIR/xenia_edge"

STAMP=$(date +%Y%m%d-%H%M%S)
TMP=$(mktemp -d /userdata/system/.xenia-edge-dl.XXXXXX)
trap 'rm -rf "$TMP"' EXIT

ARCHIVE="$TMP/xenia-edge-batocera-x86_64.tar.xz"

echo "Get actual release..."
curl -fL --retry 3 --progress-bar -o "$ARCHIVE" "$URL"

echo "Unpack xenia_edge..."
BIN_PATH=$(tar -tJf "$ARCHIVE" | grep -E '(^|/)xenia_edge$' | head -n 1)
[ -n "$BIN_PATH" ] || { echo "xenia_edge im Archiv nicht gefunden." >&2; exit 1; }
tar -C "$TMP" -xJf "$ARCHIVE" "$BIN_PATH"

echo "Get service file..."
curl -fL --retry 3 -o "$TMP/service_xenia_edge" "$SERVICE_URL"

mkdir -p "$DEST_DIR" "$SERVICE_DIR"

if [ -f "$DEST_BIN" ]; then
  cp -a "$DEST_BIN" "$DEST_BIN.bak-$STAMP"
fi
cp -f "$TMP/$BIN_PATH" "$DEST_BIN"
chmod 755 "$DEST_BIN"

if [ -f "$SERVICE_DEST" ]; then
  cp -a "$SERVICE_DEST" "$SERVICE_DEST.bak-$STAMP"
fi
cp -f "$TMP/service_xenia_edge" "$SERVICE_DEST"
chmod 755 "$SERVICE_DEST"

echo "Installed:"
echo "  Binary:  $DEST_BIN"
echo "  Service: $SERVICE_DEST"

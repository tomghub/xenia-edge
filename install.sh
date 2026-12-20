#!/bin/sh
set -eu

URL="https://github.com/dcwestra/xenia-edge/releases/latest/download/xenia-edge-batocera-x86_64.tar.xz"
DEST_DIR="/userdata/system/add-ons"
DEST_BIN="$DEST_DIR/xenia_edge"

SERVICE_NAME="xenia_edge"
SERVICE_URL="https://raw.githubusercontent.com/tomghub/xenia-edge/edge-linux/system/services/${SERVICE_NAME}"
SERVICE_DIR="/userdata/system/services"
SERVICE_DEST="$SERVICE_DIR/$SERVICE_NAME"

START_SERVICE=${START_SERVICE:-0}
STAMP=$(date +%Y%m%d-%H%M%S)
TMP=$(mktemp -d /userdata/system/.xenia-edge-dl.XXXXXX)
trap 'rm -rf "$TMP"' EXIT

ARCHIVE="$TMP/xenia-edge-batocera-x86_64.tar.xz"

echo "Downloading latest release..."
curl -fL --retry 3 --progress-bar -o "$ARCHIVE" "$URL"

echo "Extracting xenia_edge..."
BIN_PATH=$(tar -tJf "$ARCHIVE" | grep -E '(^|/)xenia_edge$' | head -n 1)
[ -n "$BIN_PATH" ] || { echo "xenia_edge not found in archive." >&2; exit 1; }
tar -C "$TMP" -xJf "$ARCHIVE" "$BIN_PATH"

echo "Downloading service file..."
curl -fL --retry 3 -o "$TMP/service_${SERVICE_NAME}" "$SERVICE_URL"
sed -i 's/\r$//' "$TMP/service_${SERVICE_NAME}"

mkdir -p "$DEST_DIR" "$SERVICE_DIR"

if [ -f "$DEST_BIN" ]; then
  cp -a "$DEST_BIN" "$DEST_BIN.bak-$STAMP"
fi
cp -f "$TMP/$BIN_PATH" "$DEST_BIN"
chmod 755 "$DEST_BIN"

if [ -f "$SERVICE_DEST" ]; then
  cp -a "$SERVICE_DEST" "$SERVICE_DEST.bak-$STAMP"
fi
cp -f "$TMP/service_${SERVICE_NAME}" "$SERVICE_DEST"
chmod 755 "$SERVICE_DEST"

if command -v batocera-services >/dev/null 2>&1; then
  batocera-services enable "$SERVICE_NAME"
  echo "Service enabled: $SERVICE_NAME"
  if [ "$START_SERVICE" = 1 ]; then
    batocera-services start "$SERVICE_NAME"
    echo "Service started: $SERVICE_NAME"
  fi
else
  echo "Note: batocera-services not found; please enable manually." >&2
fi

echo "Installed:"
echo "  Binary:  $DEST_BIN"
echo "  Service: $SERVICE_DEST"

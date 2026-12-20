#!/bin/sh
set -eu

RAW_BASE="https://raw.githubusercontent.com/tomghub/xenia-edge/edge-linux"

SERVICE_NAME="xenia_edge"
SERVICE_URL="$RAW_BASE/system/services/${SERVICE_NAME}"
SERVICE_DIR="/userdata/system/services"
SERVICE_DEST="$SERVICE_DIR/$SERVICE_NAME"

UPDATER_URL="$RAW_BASE/system/add-ons/xenia-edge-updater.sh"
UPDATER_DIR="/userdata/system/add-ons"
UPDATER_DEST="$UPDATER_DIR/xenia-edge-updater.sh"

PORT_URL="$RAW_BASE/roms/ports/Xenia-Edge%20Updater.sh"
PORT_DIR="/userdata/roms/ports"
PORT_DEST="$PORT_DIR/Xenia-Edge Updater.sh"

START_SERVICE=${START_SERVICE:-0}
STAMP=$(date +%Y%m%d-%H%M%S)
TMP=$(mktemp -d /userdata/system/.xenia-edge-inst.XXXXXX)
trap 'rm -rf "$TMP"' EXIT

echo "Downloading service file..."
curl -fL --retry 3 -o "$TMP/service" "$SERVICE_URL"
sed -i 's/\r$//' "$TMP/service"

echo "Downloading updater script..."
curl -fL --retry 3 -o "$TMP/updater.sh" "$UPDATER_URL"
sed -i 's/\r$//' "$TMP/updater.sh"

echo "Downloading port launcher script..."
curl -fL --retry 3 -o "$TMP/port.sh" "$PORT_URL"
sed -i 's/\r$//' "$TMP/port.sh"

mkdir -p "$SERVICE_DIR" "$UPDATER_DIR" "$PORT_DIR"

if [ -f "$SERVICE_DEST" ]; then
  cp -a "$SERVICE_DEST" "$SERVICE_DEST.bak-$STAMP"
fi
cp -f "$TMP/service" "$SERVICE_DEST"
chmod 755 "$SERVICE_DEST"

if [ -f "$UPDATER_DEST" ]; then
  cp -a "$UPDATER_DEST" "$UPDATER_DEST.bak-$STAMP"
fi
cp -f "$TMP/updater.sh" "$UPDATER_DEST"
chmod 755 "$UPDATER_DEST"

if [ -f "$PORT_DEST" ]; then
  cp -a "$PORT_DEST" "$PORT_DEST.bak-$STAMP"
fi
cp -f "$TMP/port.sh" "$PORT_DEST"
chmod 755 "$PORT_DEST"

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

echo "Running updater..."
sh "$UPDATER_DEST"

echo "Installed:"
echo "  Service: $SERVICE_DEST"
echo "  Updater: $UPDATER_DEST"
echo "  Port:    $PORT_DEST"

# reload gamelist.xml
curl -s --max-time 2 http://127.0.0.1:1234/reloadgames >/dev/null 2>&1 || true

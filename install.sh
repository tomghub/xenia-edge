#!/bin/sh
set -eu

URL="https://github.com/dcwestra/xenia-edge/releases/latest/download/xenia-edge-batocera-x86_64.tar.xz"
DEST_DIR="/userdata/system/add-ons"
DEST_BIN="$DEST_DIR/xenia_edge"

USR_DIR="/usr/bin/xenia-edge"
USR_BIN="$USR_DIR/xenia_edge"

SERVICE_NAME="xenia_edge"
SERVICE_URL="https://raw.githubusercontent.com/tomghub/xenia-edge/edge-linux/system/services/${SERVICE_NAME}"
SERVICE_DIR="/userdata/system/services"
SERVICE_DEST="$SERVICE_DIR/$SERVICE_NAME"

PORT_URL="https://raw.githubusercontent.com/tomghub/xenia-edge/edge-linux/roms/ports/xenia-edge.sh"
PORT_DIR="/userdata/roms/ports"
PORT_DEST="$PORT_DIR/xenia-edge.sh"

START_SERVICE=${START_SERVICE:-0}
STAMP=$(date +%Y%m%d-%H%M%S)
TMP=$(mktemp -d /userdata/system/.xenia-edge-dl.XXXXXX)
trap 'rm -rf "$TMP"' EXIT

ARCHIVE="$TMP/xenia-edge-batocera-x86_64.tar.xz"

echo "Downloading latest xenia-edge release..."
curl -fL --retry 3 --progress-bar -o "$ARCHIVE" "$URL"

echo "Extracting xenia_edge..."
BIN_PATH=$(tar -tJf "$ARCHIVE" | grep -E '(^|/)xenia_edge$' | head -n 1)
[ -n "$BIN_PATH" ] || { echo "xenia_edge not found in archive." >&2; exit 1; }
tar -C "$TMP" -xJf "$ARCHIVE" "$BIN_PATH"

echo "Downloading service file..."
curl -fL --retry 3 -o "$TMP/service_${SERVICE_NAME}" "$SERVICE_URL"
sed -i 's/\r$//' "$TMP/service_${SERVICE_NAME}"

echo "Downloading port launcher script..."
curl -fL --retry 3 -o "$TMP/port_xenia-edge.sh" "$PORT_URL"
sed -i 's/\r$//' "$TMP/port_xenia-edge.sh"

mkdir -p "$DEST_DIR" "$SERVICE_DIR" "$PORT_DIR"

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

if [ -f "$SERVICE_DEST" ]; then
  cp -a "$SERVICE_DEST" "$SERVICE_DEST.bak-$STAMP"
fi
cp -f "$TMP/service_${SERVICE_NAME}" "$SERVICE_DEST"
chmod 755 "$SERVICE_DEST"

if [ -f "$PORT_DEST" ]; then
  cp -a "$PORT_DEST" "$PORT_DEST.bak-$STAMP"
fi
cp -f "$TMP/port_xenia-edge.sh" "$PORT_DEST"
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

echo "Installed:"
echo "  Binary (persistent): $DEST_BIN"
echo "  Binary (system):     $USR_BIN"
echo "  Service:             $SERVICE_DEST"
echo "  Port script:         $PORT_DEST"

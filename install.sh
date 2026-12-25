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

DEST_BIN="/userdata/system/add-ons/xenia_edge"
USR_DIR="/usr/bin/xenia-edge"
USR_BIN="$USR_DIR/xenia_edge"

ACTION="${1:-${INSTALL_ACTION:-install}}"
START_SERVICE=${START_SERVICE:-0}
CLEAN_BACKUPS=${CLEAN_BACKUPS:-0}
STAMP=$(date +%Y%m%d-%H%M%S)

ver=$(awk -F= '/^VERSION=/{gsub(/[^0-9]/,"",$2); print $2}' /etc/os-release)
grep -qi 'batocera' /etc/os-release && [ "${ver:-0}" -ge 44 ] || {
    echo "Batocera 44+ required." >&2; exit 1
}

refresh_ports_gamelist() {
  echo "Reloading EmulationStation gamelists..."
  curl -s --max-time 2 http://127.0.0.1:1234/reloadgames >/dev/null 2>&1 || true
}

remove_usr_binary() {
  if [ ! -e "$USR_BIN" ] && [ ! -d "$USR_DIR" ]; then
    return 0
  fi

  echo "Removing system binary directory $USR_DIR..."
  REMOTED_RW=0
  if ! rm -rf "$USR_DIR" 2>/dev/null; then
    mount -o remount,rw /
    REMOTED_RW=1
    rm -rf "$USR_DIR"
  fi

  if [ "$REMOTED_RW" -eq 1 ]; then
    mount -o remount,ro / || true
  fi
}

uninstall_xenia_edge() {
  echo "Uninstalling xenia-edge components..."

  if command -v batocera-services >/dev/null 2>&1; then
    batocera-services stop "$SERVICE_NAME" >/dev/null 2>&1 || true
    batocera-services disable "$SERVICE_NAME" >/dev/null 2>&1 || true
  fi

  rm -f "$SERVICE_DEST" "$UPDATER_DEST" "$PORT_DEST" "$DEST_BIN"

  if [ "$CLEAN_BACKUPS" = 1 ]; then
    rm -f "$SERVICE_DEST".bak-* "$UPDATER_DEST".bak-* "$PORT_DEST".bak-* "$DEST_BIN".bak-*
    echo "Removed backup files."
  fi

  remove_usr_binary
  refresh_ports_gamelist

  echo "Uninstall complete."
}

case "$ACTION" in
  --uninstall|-u|uninstall|remove)
    uninstall_xenia_edge
    exit 0
    ;;
  *)
    ;;
esac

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
refresh_ports_gamelist

echo "Installed:"
echo "  Service: $SERVICE_DEST"
echo "  Updater: $UPDATER_DEST"
echo "  Port:    $PORT_DEST"

#!/usr/bin/env bash
set -u

updater="/userdata/system/add-ons/xenia-edge-updater.sh"
url="https://raw.githubusercontent.com/tomghub/xenia-edge/edge-linux/system/updater.sh"
tmp_file="/tmp/xenia_edge_updater.tmp"

# Download into temp file to avoid overwriting with a partial/empty file
if wget -q --timeout=10 --tries=2 -O "$tmp_file" "$url" && [[ -s "$tmp_file" ]]; then
  sed -i 's/\r$//' "$tmp_file"
  mkdir -p "$(dirname "$updater")"
  mv -f "$tmp_file" "$updater"
  chmod +x "$updater"
else
  rm -f "$tmp_file"
fi

if [[ ! -f "$updater" ]]; then
  echo "ERROR: Updater script not found and download failed."
  exit 1
fi

export DISPLAY="${DISPLAY:-:0}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/var/run}"

xterm -fullscreen -bg black -fg white -fa "DejaVuSansMono" -fs 12 -en UTF-8 -e "bash '$updater'"
exit 0


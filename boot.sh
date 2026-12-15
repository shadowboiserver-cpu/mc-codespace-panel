#!/usr/bin/env bash
set -euo pipefail

GDRIVE_REMOTE="${GDRIVE_REMOTE:-gdrive}"
GDRIVE_DIR="${GDRIVE_DIR:-MinecraftServerBackup}"
ARCHIVE_NAME="pufferpanel_backup.tar.gz"
SERVERS_DIR="/var/lib/pufferpanel/servers"
CONFIG_DIR="/etc/pufferpanel"

sudo mkdir -p "$SERVERS_DIR"

# 1. Restore server files & panel config from Google Drive if rclone remote exists
if rclone listremotes 2>/dev/null | grep -q "^${GDRIVE_REMOTE}:$"; then
  if rclone lsf "${GDRIVE_REMOTE}:${GDRIVE_DIR}/${ARCHIVE_NAME}" >/dev/null 2>&1; then
    echo "[Restore] Downloading backup from ${GDRIVE_REMOTE}:${GDRIVE_DIR}..."
    rclone copy "${GDRIVE_REMOTE}:${GDRIVE_DIR}/${ARCHIVE_NAME}" /tmp/
    sudo tar -xzf "/tmp/${ARCHIVE_NAME}" -C / || true
    rm -f "/tmp/${ARCHIVE_NAME}"
    echo "[Restore] Done."
  fi
else
  echo "[Setup Needed] Google Drive not linked yet. Run: rclone config"
fi

# 2. Backup function (archives both PufferPanel server worlds and panel database)
sync_to_gdrive() {
  if rclone listremotes 2>/dev/null | grep -q "^${GDRIVE_REMOTE}:$"; then
    echo "[Backup] Syncing worlds & panel data to ${GDRIVE_REMOTE}:${GDRIVE_DIR}..."
    sudo tar -czf "/tmp/${ARCHIVE_NAME}" "$SERVERS_DIR" "$CONFIG_DIR" 2>/dev/null || true
    if [ -f "/tmp/${ARCHIVE_NAME}" ]; then
      rclone copyto "/tmp/${ARCHIVE_NAME}" "${GDRIVE_REMOTE}:${GDRIVE_DIR}/${ARCHIVE_NAME}" || true
      rm -f "/tmp/${ARCHIVE_NAME}"
      echo "[Backup] Upload complete."
    fi
  fi
}

trap 'sync_to_gdrive' EXIT

# 3. Start PufferPanel in background (port 8080)
sudo pkill -f "pufferpanel run" 2>/dev/null || true
sudo pufferpanel run >/tmp/pufferpanel.log 2>&1 &

# 4. Start Playit.gg tunnel in background
pkill -f "playit" 2>/dev/null || true
playit >/tmp/playit.log 2>&1 &

echo "============================================================"
echo " PufferPanel running on Port 8080 (check VS Code Ports tab)"
echo " Playit claim link / status: cat /tmp/playit.log"
echo " Create panel admin (first time): sudo pufferpanel user add"
echo "============================================================"

# 5. Keep alive & auto-backup every 15 minutes
while true; do
  sleep 900
  sync_to_gdrive
done

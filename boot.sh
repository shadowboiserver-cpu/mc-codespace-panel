#!/usr/bin/env bash
set -e

GDRIVE_REMOTE="${GDRIVE_REMOTE:-gdrive}"
GDRIVE_DIR="${GDRIVE_DIR:-MinecraftServerBackup}"
SERVER_DIR="${SERVER_DIR:-$HOME/mc-server}"

mkdir -p "$SERVER_DIR"

echo "[1/4] Checking Google Drive (rclone)..."
if rclone listremotes | grep -q "^${GDRIVE_REMOTE}:"; then
  echo "Restoring existing server files from ${GDRIVE_REMOTE}:${GDRIVE_DIR}..."
  rclone copy "${GDRIVE_REMOTE}:${GDRIVE_DIR}" "$SERVER_DIR" --progress || true
else
  echo "WARNING: rclone remote '${GDRIVE_REMOTE}' not configured yet."
  echo "Run: rclone config create ${GDRIVE_REMOTE} drive"
fi

echo "[2/4] Starting MCSManager Daemon & Web Panel..."
pkill -f "start-daemon.sh" 2>/dev/null || true
pkill -f "start-web.sh" 2>/dev/null || true

(cd /opt/mcsmanager/daemon && nohup ./start-daemon.sh > /tmp/mcsm-daemon.log 2>&1 &)
(cd /opt/mcsmanager/web && nohup ./start-web.sh > /tmp/mcsm-web.log 2>&1 &)

echo "[3/4] Starting Playit.gg..."
pkill -f "playit" 2>/dev/null || true
nohup playit > /tmp/playit.log 2>&1 &

echo "[4/4] Starting 30-minute auto-backup loop..."
(
  while true; do
    sleep 1800
    if rclone listremotes | grep -q "^${GDRIVE_REMOTE}:"; then
      echo "[Auto-Backup] Syncing $SERVER_DIR -> ${GDRIVE_REMOTE}:${GDRIVE_DIR}..."
      rclone sync "$SERVER_DIR" "${GDRIVE_REMOTE}:${GDRIVE_DIR}" \
        --exclude "logs/**" \
        --exclude "cache/**" \
        --exclude "crash-reports/**" || true
    fi
  done
) > /tmp/mc-autobackup.log 2>&1 &

sleep 3
echo ""
echo "============================================"
echo " MCSManager Web Panel : Port 23333 (Ports tab)"
echo " Server Directory     : $SERVER_DIR"
echo " Playit.gg Log        : cat /tmp/playit.log"
echo " Auto-Backup Log      : cat /tmp/mc-autobackup.log"
echo " Manual Backup Now    : ./backup.sh"
echo "============================================"

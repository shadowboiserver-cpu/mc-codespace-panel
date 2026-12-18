#!/usr/bin/env bash
set -e

GDRIVE_REMOTE="${GDRIVE_REMOTE:-gdrive}"
GDRIVE_DIR="${GDRIVE_DIR:-MinecraftServerBackup}"
SERVER_DIR="${SERVER_DIR:-$HOME/mc-server}"

if ! rclone listremotes | grep -q "^${GDRIVE_REMOTE}:"; then
  echo "ERROR: rclone remote '${GDRIVE_REMOTE}' is not configured."
  exit 1
fi

echo "Syncing $SERVER_DIR -> ${GDRIVE_REMOTE}:${GDRIVE_DIR}..."
rclone sync "$SERVER_DIR" "${GDRIVE_REMOTE}:${GDRIVE_DIR}" \
  --exclude "logs/**" \
  --exclude "cache/**" \
  --exclude "crash-reports/**" \
  --progress

echo "Backup complete!"

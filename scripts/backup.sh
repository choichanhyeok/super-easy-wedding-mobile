#!/bin/bash

set -euo pipefail

# Simple game-save style backup script for the wedding project (macOS/Linux)
# - Creates a timestamped .tar.gz archive of the project
# - Stores into a safe backup directory
# - Keeps only the most recent N backups (retention)
# - Writes a SHA-256 checksum file for integrity verification
#
# Usage:
#   ./scripts/backup.sh [label]
#
# Env vars (optional):
#   BACKUP_ROOT   Target folder to store backups (default: "$HOME/Backups/wedding")
#   KEEP_BACKUPS  How many backups to keep (default: 30)
#   VERIFY        If set to 1, verify the archive after creation (default: 0)
#   EXTRA_EXCLUDES Space-separated patterns to exclude (in addition to defaults)

log() { printf "[%s] %s\n" "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

# Resolve project directory (parent of this script)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT_NAME="$(basename "$PROJECT_DIR")"

BACKUP_ROOT="${BACKUP_ROOT:-$HOME/Backups/wedding}"
KEEP_BACKUPS="${KEEP_BACKUPS:-30}"
VERIFY="${VERIFY:-0}"
LABEL="${1:-autosave}"

# Timestamp and output name
STAMP="$(date +%Y%m%d-%H%M%S)"
LABEL_PART=""
if [[ -n "$LABEL" ]]; then LABEL_PART="-$LABEL"; fi
ARCHIVE_NAME="${PROJECT_NAME}-${STAMP}${LABEL_PART}.tar.gz"
DEST_DIR="$BACKUP_ROOT"
DEST_PATH="$DEST_DIR/$ARCHIVE_NAME"

# Exclusions
DEFAULT_EXCLUDES=(
  ".git"
  "node_modules"
  "*.log"
  ".DS_Store"
  "Backups"
)
if [[ -n "${EXTRA_EXCLUDES:-}" ]]; then
  # shellcheck disable=SC2206
  DEFAULT_EXCLUDES+=( ${EXTRA_EXCLUDES} )
fi

mkdir -p "$DEST_DIR"

log "Project: $PROJECT_DIR"
log "Backup to: $DEST_PATH"

# Build tar command with excludes
TAR_CMD=( tar -czf "$DEST_PATH" -C "$PROJECT_DIR" . )
for pat in "${DEFAULT_EXCLUDES[@]}"; do
  TAR_CMD+=( --exclude "$pat" )
done

# Create archive
"${TAR_CMD[@]}"

# Verify archive contents if requested
if [[ "$VERIFY" == "1" ]]; then
  if tar -tzf "$DEST_PATH" >/dev/null 2>&1; then
    log "Archive verified"
  else
    log "ERROR: Archive verification failed"
    exit 1
  fi
fi

# Write checksum
if command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$DEST_PATH" > "$DEST_PATH.sha256"
elif command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$DEST_PATH" > "$DEST_PATH.sha256"
else
  log "WARN: No shasum/sha256sum found; skipping checksum"
fi

# Update latest symlink
LATEST_LINK="$DEST_DIR/${PROJECT_NAME}-latest.tar.gz"
ln -sfn "$DEST_PATH" "$LATEST_LINK"

# Retention: keep newest N backups, delete older
log "Applying retention: keep last $KEEP_BACKUPS backups"
mapfile -t ALL_BACKUPS < <(ls -1t "$DEST_DIR/${PROJECT_NAME}-"*.tar.gz 2>/dev/null || true)
if (( ${#ALL_BACKUPS[@]} > KEEP_BACKUPS )); then
  TO_DELETE=("${ALL_BACKUPS[@]:$KEEP_BACKUPS}")
  for f in "${TO_DELETE[@]}"; do
    log "Deleting old backup: $f"
    rm -f "$f" "$f.sha256" 2>/dev/null || true
  done
fi

log "Backup complete: $DEST_PATH"



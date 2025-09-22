# Backup Scripts

This project includes a simple game-save style backup script.

## backup.sh

Creates a timestamped `.tar.gz` of the project to `~/Backups/wedding` with retention and checksum.

Usage:

```bash
bash scripts/backup.sh [label]
```

Environment variables:
- `BACKUP_ROOT`: target folder (default `~/Backups/wedding`)
- `KEEP_BACKUPS`: number of backups to keep (default `30`)
- `VERIFY`: set to `1` to verify archive after creating (default `0`)
- `EXTRA_EXCLUDES`: extra space-separated patterns to exclude

Example:

```bash
KEEP_BACKUPS=10 VERIFY=1 bash scripts/backup.sh manual
```

## macOS launchd (optional)

To run daily at 03:00, create a LaunchAgent plist and load it.

```bash
cat > ~/Library/LaunchAgents/com.user.wedding.backup.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.user.wedding.backup</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>/Users/choechanhyeog/Desktop/wedding/scripts/backup.sh</string>
  </array>
  <key>StartCalendarInterval</key>
  <dict>
    <key>Hour</key><integer>3</integer>
    <key>Minute</key><integer>0</integer>
  </dict>
  <key>StandardOutPath</key><string>/Users/choechanhyeog/Library/Logs/wedding-backup.log</string>
  <key>StandardErrorPath</key><string>/Users/choechanhyeog/Library/Logs/wedding-backup.err</string>
  <key>RunAtLoad</key><true/>
</dict>
</plist>
PLIST

launchctl unload ~/Library/LaunchAgents/com.user.wedding.backup.plist 2>/dev/null || true
launchctl load ~/Library/LaunchAgents/com.user.wedding.backup.plist
launchctl start com.user.wedding.backup
```




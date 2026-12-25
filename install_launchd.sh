#!/bin/zsh
# Staging & installing a macOS launchd AI daemon outside TCC-protected folders (iCloud / Desktop / Documents).
set -euo pipefail

DAEMON_NAME="${1:-ai-price-patrol}"
INTERVAL_SEC="${2:-600}"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
RUNTIME_DIR="$HOME/.local/share/$DAEMON_NAME"
LOG_DIR="$RUNTIME_DIR/logs"
PLIST_PATH="$HOME/Library/LaunchAgents/com.local.$DAEMON_NAME.plist"

mkdir -p "$RUNTIME_DIR" "$LOG_DIR"
rsync -au "$SRC_DIR/daemon_guard.py" "$RUNTIME_DIR/daemon_guard.py"
chmod +x "$RUNTIME_DIR/daemon_guard.py"

PYTHON_BIN="$(command -v python3)"

cat <<EOF > "$PLIST_PATH"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.local.$DAEMON_NAME</string>
  <key>ProgramArguments</key>
  <array>
    <string>$PYTHON_BIN</string>
    <string>$RUNTIME_DIR/daemon_guard.py</string>
    <string>--state-dir</string>
    <string>$RUNTIME_DIR/state</string>
    <string>--demo</string>
  </array>
  <key>WorkingDirectory</key>
  <string>$RUNTIME_DIR</string>
  <key>StartInterval</key>
  <integer>$INTERVAL_SEC</integer>
  <key>RunAtLoad</key>
  <true/>
  <key>StandardOutPath</key>
  <string>$LOG_DIR/daemon.out.log</string>
  <key>StandardErrorPath</key>
  <string>$LOG_DIR/daemon.err.log</string>
</dict>
</plist>
EOF

UID_NUM="$(id -u)"
launchctl bootout "gui/$UID_NUM/com.local.$DAEMON_NAME" 2>/dev/null || true
launchctl bootstrap "gui/$UID_NUM" "$PLIST_PATH"
echo "Installed & started com.local.$DAEMON_NAME -> runtime staged at $RUNTIME_DIR (TCC-safe)"

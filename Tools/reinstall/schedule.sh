#!/bin/bash
#
# Turn the automatic twice-weekly reinstall on or off.
#
#   Tools/reinstall/schedule.sh on      # run reinstall.sh Sundays and Wednesdays at 3:17 AM
#   Tools/reinstall/schedule.sh off     # stop it
#   Tools/reinstall/schedule.sh status  # is it scheduled, and the last few log lines
#
# If the Mac is asleep at that time, macOS runs it the next time the Mac wakes.

set -euo pipefail

LABEL="com.workouttimer.reinstall"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
SCRIPT="$(cd "$(dirname "$0")" && pwd)/reinstall.sh"
LOG_DIR="$HOME/Library/Logs/WorkoutTimer"
DOMAIN="gui/$(id -u)"

case "${1:-}" in
on)
    mkdir -p "$HOME/Library/LaunchAgents" "$LOG_DIR"
    chmod +x "$SCRIPT"
    cat >"$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$SCRIPT</string>
    </array>
    <key>StartCalendarInterval</key>
    <array>
        <dict><key>Weekday</key><integer>0</integer><key>Hour</key><integer>3</integer><key>Minute</key><integer>17</integer></dict>
        <dict><key>Weekday</key><integer>3</integer><key>Hour</key><integer>3</integer><key>Minute</key><integer>17</integer></dict>
    </array>
    <key>StandardOutPath</key>
    <string>$LOG_DIR/reinstall.log</string>
    <key>StandardErrorPath</key>
    <string>$LOG_DIR/reinstall.log</string>
</dict>
</plist>
EOF
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    launchctl bootstrap "$DOMAIN" "$PLIST"
    echo "Scheduled: Workout Timer will reinstall itself on your Apple TV every Sunday and Wednesday at 3:17 AM."
    echo "Log: $LOG_DIR/reinstall.log"
    ;;
off)
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    rm -f "$PLIST"
    echo "Automatic reinstall turned off."
    ;;
status)
    if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
        echo "Automatic reinstall is ON (Sundays and Wednesdays at 3:17 AM)."
    else
        echo "Automatic reinstall is OFF."
    fi
    if [ -f "$LOG_DIR/reinstall.log" ]; then
        echo; echo "Last log lines:"; tail -5 "$LOG_DIR/reinstall.log"
    fi
    ;;
*)
    echo "Usage: $0 on|off|status"
    exit 1
    ;;
esac

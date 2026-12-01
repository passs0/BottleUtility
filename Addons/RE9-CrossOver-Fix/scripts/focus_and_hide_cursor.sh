#!/bin/sh
# Native focus and cursor manager for Resident Evil Requiem (re9.exe) on CrossOver.
# Hides CrossOver.app & Menu Helper, activates the game window, and clicks/nudges
# inside its actual bounds so winemac.drv captures and hides the macOS cursor.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HELPER_BIN="$SCRIPT_DIR/re9_focus"

if [ -x "$HELPER_BIN" ]; then
    exec "$HELPER_BIN" "$@"
fi

# Fallback if re9_focus binary is not present
for i in $(seq 1 45); do
    sleep 1
    osascript -e '
    tell application "System Events"
        if exists (application process "CrossOver") then
            set visible of application process "CrossOver" to false
        end if
        set g to every application process whose name contains "re9" or name contains "wine"
        if (count of g) > 0 then
            set frontmost of (item 1 of g) to true
        end if
    end tell' >/dev/null 2>&1
    pgrep -fi "re9.exe" >/dev/null 2>&1 && break
done

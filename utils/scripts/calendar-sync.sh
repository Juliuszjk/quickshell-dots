#!/usr/bin/env bash
# calendar-sync.sh — syncs Samsung Calendar via vdirsyncer
#
# Usage:
#   ./calendar-sync.sh          — one-shot sync
#   ./calendar-sync.sh --setup  — install systemd user timer (syncs every 5 min)
#
# Place at: ~/.config/quickshell/calendar/calendar-sync.sh
# Make executable: chmod +x calendar-sync.sh

set -euo pipefail

LOCK="/tmp/calendar-sync.lock"
LOG="/tmp/calendar-sync.log"

sync_once() {
    # Prevent concurrent syncs
    if [ -f "$LOCK" ]; then
        echo "Sync already running ($(cat $LOCK))" >&2
        exit 0
    fi
    echo $$ > "$LOCK"
    trap "rm -f $LOCK" EXIT

    echo "[$(date '+%H:%M:%S')] Starting sync…" | tee -a "$LOG"
    vdirsyncer sync 2>&1 | tee -a "$LOG"
    echo "[$(date '+%H:%M:%S')] Done." | tee -a "$LOG"
}

setup_timer() {
    UNIT_DIR="$HOME/.config/systemd/user"
    mkdir -p "$UNIT_DIR"

    cat > "$UNIT_DIR/calendar-sync.service" << 'EOF'
[Unit]
Description=Samsung Calendar sync via vdirsyncer

[Service]
Type=oneshot
ExecStart=%h/.config/quickshell/calendar/calendar-sync.sh
EOF

    cat > "$UNIT_DIR/calendar-sync.timer" << 'EOF'
[Unit]
Description=Sync Samsung Calendar every 5 minutes

[Timer]
OnBootSec=30sec
OnUnitActiveSec=5min
Persistent=true

[Install]
WantedBy=timers.target
EOF

    systemctl --user daemon-reload
    systemctl --user enable --now calendar-sync.timer
    echo "Timer installed. Check: systemctl --user status calendar-sync.timer"
}

case "${1:-}" in
    --setup) setup_timer ;;
    *)       sync_once   ;;
esac

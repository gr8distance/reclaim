#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Error: This script must be run with sudo"
    echo "Usage: sudo ./Scripts/uninstall.sh"
    exit 1
fi

echo "=== Reclaim Uninstaller ==="

# Stop daemon
echo "[1/4] Stopping daemon..."
launchctl bootout system/com.reclaim.daemon 2>/dev/null || true

# Restore /etc/hosts if Reclaim section exists
echo "[2/4] Restoring /etc/hosts..."
if grep -q "# Reclaim BEGIN" /etc/hosts 2>/dev/null; then
    # Remove lines between (and including) Reclaim markers
    sed -i '' '/^# Reclaim BEGIN$/,/^# Reclaim END$/d' /etc/hosts
    # Flush DNS cache
    dscacheutil -flushcache 2>/dev/null || true
    killall -HUP mDNSResponder 2>/dev/null || true
    echo "  /etc/hosts restored."
else
    echo "  No Reclaim section found in /etc/hosts, skipping."
fi

# Remove files
echo "[3/4] Removing files..."
rm -f /Library/LaunchDaemons/com.reclaim.daemon.plist
rm -f /Library/PrivilegedHelperTools/com.reclaim.daemon
rm -f /var/run/com.reclaim.daemon.sock
rm -rf "/Library/Application Support/Reclaim"
rm -rf /Library/Logs/Reclaim
rm -rf /Applications/Reclaim.app

echo "[4/4] Done!"
echo "Reclaim has been uninstalled."

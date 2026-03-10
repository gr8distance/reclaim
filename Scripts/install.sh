#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $EUID -ne 0 ]]; then
    echo "Error: This script must be run with sudo"
    echo "Usage: sudo ./Scripts/install.sh"
    exit 1
fi

echo "=== Reclaim Installer ==="

# Build
echo "[1/5] Building..."
swift build -c release 2>&1

# Create directories
echo "[2/5] Creating directories..."
mkdir -p /Library/PrivilegedHelperTools
mkdir -p "/Library/Application Support/Reclaim"
mkdir -p /Library/Logs/Reclaim
chmod 700 "/Library/Application Support/Reclaim"

# Stop existing daemon
echo "[3/5] Installing daemon..."
launchctl bootout system/com.reclaim.daemon 2>/dev/null || true
sleep 1

cp .build/release/ReclaimDaemon /Library/PrivilegedHelperTools/com.reclaim.daemon
chmod 755 /Library/PrivilegedHelperTools/com.reclaim.daemon
chown root:wheel /Library/PrivilegedHelperTools/com.reclaim.daemon

cp Resources/com.reclaim.daemon.plist /Library/LaunchDaemons/com.reclaim.daemon.plist
chmod 644 /Library/LaunchDaemons/com.reclaim.daemon.plist
chown root:wheel /Library/LaunchDaemons/com.reclaim.daemon.plist

launchctl bootstrap system /Library/LaunchDaemons/com.reclaim.daemon.plist
echo "  Daemon installed and started."

# Create .app bundle
echo "[4/5] Creating app bundle..."
APP_DIR=".build/Reclaim.app/Contents"
mkdir -p "$APP_DIR/MacOS"
mkdir -p "$APP_DIR/Resources"
cp .build/release/Reclaim "$APP_DIR/MacOS/Reclaim"
cp Resources/Info.plist "$APP_DIR/Info.plist"
cp Resources/AppIcon.icns "$APP_DIR/Resources/AppIcon.icns"

rm -rf /Applications/Reclaim.app 2>/dev/null || true
cp -R .build/Reclaim.app /Applications/Reclaim.app
echo "  App installed to /Applications/Reclaim.app"

echo "[5/5] Done!"
echo ""
echo "Usage:"
echo "  open /Applications/Reclaim.app"
echo "  or: .build/Reclaim.app/Contents/MacOS/Reclaim"

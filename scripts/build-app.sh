#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
APP="$PWD/dist/ICRIP.app"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/ICRIP "$APP/Contents/MacOS/ICRIP"
cp scripts/Info.plist "$APP/Contents/Info.plist"
# Import the configured key into a private runtime file, outside the app bundle.
# Reading protected Documents files before AppKit starts can block a Finder launch.
ICRIP_ENV_FILE="$PWD/.env.local"
if [ -f "$ICRIP_ENV_FILE" ]; then
    ICRIP_ENV_FILE="$(python3 scripts/prepare-runtime-env.py "$ICRIP_ENV_FILE")"
fi
/usr/libexec/PlistBuddy -c "Add :ICRIPEnvironmentFile string $ICRIP_ENV_FILE" "$APP/Contents/Info.plist"
python3 scripts/sign-app.py "$APP"
printf 'Built %s\n' "$APP"

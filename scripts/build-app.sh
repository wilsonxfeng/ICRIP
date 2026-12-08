#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-}" in
    '') ;;
    --adhoc) ;;
    *) printf 'Usage: %s [--adhoc]\n' "$0" >&2; exit 2 ;;
esac

swift build -c release -Xswiftc -gnone -Xswiftc -file-prefix-map -Xswiftc "$PWD=."
mkdir -p dist
STAGING="$(mktemp -d "$PWD/dist/.build-app.XXXXXX")"
trap 'rm -rf -- "$STAGING"' EXIT
APP="$STAGING/ICRIP.app"
ICONSET="$STAGING/AppIcon.iconset"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICONSET"
swift scripts/make-app-icon.swift "$ICONSET"
/usr/bin/iconutil --convert icns --output "$APP/Contents/Resources/AppIcon.icns" "$ICONSET"
cp .build/release/ICRIP "$APP/Contents/MacOS/ICRIP"
cp scripts/Info.plist "$APP/Contents/Info.plist"
/usr/bin/strip -x "$APP/Contents/MacOS/ICRIP"
if [ "${1:-}" = --adhoc ]; then
    /usr/bin/codesign --force --sign - "$APP"
    /usr/bin/codesign --verify --deep --strict "$APP"
else
    python3 scripts/sign-app.py "$APP"
fi
rm -rf -- "$PWD/dist/ICRIP.app"
mv "$APP" "$PWD/dist/ICRIP.app"
printf 'Built %s\n' "$PWD/dist/ICRIP.app"

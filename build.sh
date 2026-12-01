#!/bin/sh
# Builds SandboxedWindowMove.app with the App Sandbox enabled.
# Usage: SIGN_ID="Apple Development: Your Name (TEAMID)" ./build.sh
# List your identities with: security find-identity -p codesigning -v
set -e
cd "$(dirname "$0")"

if [ -z "$SIGN_ID" ]; then
    echo "error: SIGN_ID is not set." >&2
    echo "Set it to a code signing identity, e.g.:" >&2
    echo "  SIGN_ID=\"Apple Development: Your Name (TEAMID)\" ./build.sh" >&2
    echo "Available identities:" >&2
    security find-identity -p codesigning -v >&2
    exit 1
fi

APP=SandboxedWindowMove.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/"
swiftc main.swift -o "$APP/Contents/MacOS/SandboxedWindowMove"
codesign --force --sign "$SIGN_ID" --entitlements Sandbox.entitlements "$APP"

codesign -d --entitlements - "${APP}"

#!/bin/sh
# Installs the latest Corners release into /Applications.
#
#   curl -fsSL https://raw.githubusercontent.com/hinrichb/corners/main/install.sh | sh
#
# Files that curl downloads are not marked as coming from the internet, so
# macOS opens the app without asking first.
set -e

url="https://github.com/hinrichb/corners/releases/latest/download/Corners.zip"
apps="/Applications"
[ -w "$apps" ] || apps="$HOME/Applications"
mkdir -p "$apps"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Downloading Corners..."
curl -fsSL "$url" -o "$tmp/Corners.zip"
ditto -x -k "$tmp/Corners.zip" "$tmp"

osascript -e 'quit app id "io.github.hinrichb.corners"' >/dev/null 2>&1 || true
rm -rf "$apps/Corners.app"
mv "$tmp/Corners.app" "$apps/"

echo "Installed in $apps. Opening Corners..."
open "$apps/Corners.app"

#!/bin/bash
# Packages MarkdownFu.app and an /Applications shortcut into a compressed DMG.
set -euo pipefail

APP="${1:?usage: make-dmg.sh path/to/MarkdownFu.app output.dmg}"
OUT="${2:?usage: make-dmg.sh path/to/MarkdownFu.app output.dmg}"
[ -d "$APP" ] || { echo "error: $APP not found" >&2; exit 1; }

STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

ditto "$APP" "$STAGING/MarkdownFu.app"
ln -s /Applications "$STAGING/Applications"

rm -f "$OUT"
hdiutil create \
  -volname "MarkdownFu" \
  -srcfolder "$STAGING" \
  -fs HFS+ \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$OUT"
echo "Created $OUT"

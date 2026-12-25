#!/bin/bash
# Fails unless the app's executable contains both arm64 and x86_64 slices.
set -euo pipefail

APP="${1:?usage: verify-archs.sh path/to/MarkdownFu.app}"
BIN="$APP/Contents/MacOS/MarkdownFu"
[ -f "$BIN" ] || { echo "error: $BIN not found" >&2; exit 1; }

ARCHS="$(lipo -archs "$BIN")"
echo "Architectures in $BIN: $ARCHS"
for arch in arm64 x86_64; do
  case " $ARCHS " in
    *" $arch "*) ;;
    *) echo "error: $arch slice missing" >&2; exit 1 ;;
  esac
done
echo "OK: universal binary"

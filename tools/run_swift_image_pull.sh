#!/bin/sh
# Builds and runs the native Swift probe using macOS 15 SDK (avoids CLT Swift 6.1 + macOS 26 SDK mismatch).
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${SDK:-/Library/Developer/CommandLineTools/SDKs/MacOSX15.sdk}"
SRC="$ROOT/tools/ImagePullProbe/Sources/ImagePullProbe/ImagePullProbe.swift"
OUT="${TMPDIR:-/tmp}/ImagePullProbe"

if [ ! -d "$SDK" ]; then
  echo "SDK not found: $SDK — set SDK= to another MacOSX*.sdk under CommandLineTools/SDKs or Xcode.app"
  exit 1
fi

echo "Compiling with -sdk $SDK ..."
xcrun swiftc -sdk "$SDK" -target arm64-apple-macosx15.0 -parse-as-library -o "$OUT" "$SRC"
echo "Running..."
"$OUT"

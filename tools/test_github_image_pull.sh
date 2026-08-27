#!/bin/sh
# Standalone check: download one plate image from the GitHub repo (not part of the app).
set -e
URL="https://raw.githubusercontent.com/jonkeegan/us-license-plates/main/plates/AK/Airforce.png"
OUT="${TMPDIR:-/tmp}/plate_pull_test_Airforce.png"

echo "GET $URL"
curl -fSL --max-time 60 -o "$OUT" "$URL"

echo "Saved: $OUT"
ls -la "$OUT"
file -b "$OUT"

#!/bin/bash
# Builds the Windows release. Usage: tools/build/export.sh <path to Godot 4.8 console exe>
# Stamps the build number and commit for the export only, then restores the source file.
set -e
cd "$(dirname "$0")/../.."
G="${1:?path to the Godot console executable}"
F=scripts/core/build_info.gd
ID="$(TZ='IST-5:30' date '+%Y%m%d.%H%M')"
C="$(git rev-parse --short HEAD)$([ -n "$(git status --porcelain)" ] && echo '+' || true)"
cp "$F" "$F.keep.tmp"
trap 'mv -f "$F.keep.tmp" "$F"' EXIT
sed -i "s/BUILD_ID := \"dev\"/BUILD_ID := \"$ID\"/; s/COMMIT := \"uncommitted\"/COMMIT := \"$C\"/; s/CHANNEL := \"development\"/CHANNEL := \"release\"/" "$F"
mkdir -p build/windows
timeout 400 "$G" --headless --path . --export-release Windows build/windows/TheEternalIncremental.exe
ls -l build/windows
sha256sum build/windows/TheEternalIncremental.exe

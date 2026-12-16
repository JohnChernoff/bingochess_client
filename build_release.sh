#!/usr/bin/env bash
# Builds a release client stamped with its version, so players on an older build see "update available".
#   ./build_release.sh            bump the +build number, build web
#   ./build_release.sh linux      build another target
#   NOBUMP=1 ./build_release.sh   rebuild the current version without bumping
# Deploy everything in build/web, including version.json: that file is what clients compare against.
set -euo pipefail
cd "$(dirname "$0")"
target="${1:-web}"

line=$(grep -E '^version:' pubspec.yaml | head -1)
ver=$(echo "$line" | sed -E 's/^version:[[:space:]]*([0-9]+\.[0-9]+\.[0-9]+).*/\1/')
build=$(echo "$line" | sed -nE 's/^version:[[:space:]]*[0-9.]+\+([0-9]+).*/\1/p')
build=${build:-0}

if [ -z "${NOBUMP:-}" ]; then
  build=$((build + 1))
  sed -i.bak -E "s/^version:.*/version: ${ver}+${build}/" pubspec.yaml && rm -f pubspec.yaml.bak
fi

full="${ver}+${build}"
echo "Building $target client $full"
flutter build "$target" --release --dart-define=APP_VERSION="$full"
echo "Done: $full"

#!/usr/bin/env bash
# Bumps pubspec.yaml version (X.Y.Z+BUILD) based on Conventional Commits
# since the last v* tag:
#   BREAKING CHANGE / "!:"  -> major
#   feat:                   -> minor
#   anything else           -> patch
# BUILD always increments. Prints the new version (X.Y.Z+BUILD).
set -euo pipefail

PUBSPEC="${1:-pubspec.yaml}"
current=$(grep -E '^version:' "$PUBSPEC" | head -1 | awk '{print $2}')
semver="${current%%+*}"
build="${current##*+}"
[[ "$build" == "$current" ]] && build=0
IFS='.' read -r major minor patch <<< "$semver"

last_tag=$(git describe --tags --abbrev=0 --match 'v*' 2>/dev/null || true)
range="${last_tag:+$last_tag..}HEAD"
log=$(git log "$range" --pretty=format:'%s%n%b' --no-merges 2>/dev/null || true)

if grep -qE 'BREAKING CHANGE|^[a-z]+(\(.+\))?!:' <<< "$log"; then
  major=$((major + 1)); minor=0; patch=0
elif grep -qE '^feat(\(.+\))?:' <<< "$log"; then
  minor=$((minor + 1)); patch=0
else
  patch=$((patch + 1))
fi
build=$((build + 1))

new="${major}.${minor}.${patch}+${build}"
sed -i -E "s/^version: .*/version: ${new}/" "$PUBSPEC"
echo "$new"

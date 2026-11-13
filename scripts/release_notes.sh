#!/usr/bin/env bash
# Builds human-readable release notes from Conventional Commits since the
# last v* tag. Usage: release_notes.sh <version> > notes.md
set -euo pipefail

version="${1:?version required}"
last_tag=$(git describe --tags --abbrev=0 --match 'v*' 2>/dev/null || true)
range="${last_tag:+$last_tag..}HEAD"

section() {
  local title="$1" pattern="$2"
  local lines
  lines=$(git log "$range" --no-merges --pretty=format:'%s' \
    | grep -E "$pattern" \
    | grep -vE '^chore\(release\)' \
    | sed -E 's/^[a-z]+(\([^)]*\))?!?:[[:space:]]*/- /' || true)
  if [[ -n "$lines" ]]; then
    printf '%s\n%s\n\n' "$title" "$lines"
  fi
}

echo "Starly Fit v${version}"
echo
section "New features:" '^feat(\(.+\))?!?:'
section "Fixes:" '^fix(\(.+\))?!?:'
section "Improvements:" '^(perf|refactor|style|ui)(\(.+\))?!?:'
others=$(git log "$range" --no-merges --pretty=format:'%s' \
  | grep -vE '^(feat|fix|perf|refactor|style|ui|chore\(release\))(\(.+\))?!?:' \
  | sed -E 's/^/- /' || true)
if [[ -n "$others" ]]; then
  printf 'Other changes:\n%s\n' "$others"
fi

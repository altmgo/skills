#!/usr/bin/env bash
# Re-vendor the upstream paths listed in upstream.txt, then re-apply patches/*.patch.
# Usage: scripts/sync-upstream.sh   (then review `git diff` and commit)
set -euo pipefail
shopt -s nullglob
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
manifest=$(grep -Ev '^[[:space:]]*(#|$)' upstream.txt)
: > upstream.lock

for repo in $(awk '{print $1}' <<<"$manifest" | sort -u); do
  dir="$tmp/${repo//\//_}"
  entries=$(awk -v r="$repo" '$1 == r' <<<"$manifest")
  echo "==> $repo"
  git clone -q -c core.autocrlf=false --depth 1 --filter=blob:none --sparse "https://github.com/$repo.git" "$dir"
  # shellcheck disable=SC2046
  git -C "$dir" sparse-checkout set --no-cone $(awk '{print "/" $2}' <<<"$entries")
  echo "$repo $(git -C "$dir" rev-parse HEAD)" >> upstream.lock
  while read -r _ src dest; do
    [ -e "$dir/$src" ] || { echo "missing upstream path: $repo/$src" >&2; exit 1; }
    rm -rf "$dest"
    mkdir -p "$(dirname "$dest")"
    cp -r "$dir/$src" "$dest"
  done <<<"$entries"
done

for p in patches/*.patch; do
  echo "==> apply $p"
  git apply "$p"
done
echo "done. review with: git status && git diff"

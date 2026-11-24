#!/usr/bin/env bash
# Copy skills/agents from chosen plugins, plus project-template/.claude (settings + hooks),
# into <project>/.claude so the team gets them by committing that folder. No marketplace access needed.
# Usage: scripts/install-into.sh <project-dir> [plugin ...]   (default: all plugins)
# Re-run to update. settings.json is merged (lists unioned), never overwritten.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
[ $# -ge 1 ] && [ -d "$1" ] || { echo "usage: $0 <project-dir> [plugin ...]" >&2; exit 1; }
dest="$(cd "$1" && pwd)/.claude"
shift
all=$(ls "$here/plugins")
plugins=${*:-$all}

mkdir -p "$dest/skills" "$dest/agents" "$dest/hooks"
for p in $plugins; do
  [ -d "$here/plugins/$p" ] || { echo "unknown plugin: $p (have: $(echo $all))" >&2; exit 1; }
  for kind in skills agents; do
    [ -d "$here/plugins/$p/$kind" ] || continue
    for item in "$here/plugins/$p/$kind"/*; do
      rm -rf "$dest/$kind/$(basename "$item")"
      cp -r "$item" "$dest/$kind/"
      echo "  $kind/$(basename "$item")  ($p)"
    done
  done
done

# Project skills are not namespaced: `superpowers:writing-plans` -> `writing-plans`.
ns=$(echo $all | tr ' ' '|')
find "$dest/skills" "$dest/agents" -name '*.md' -exec sed -i -E "s/\b($ns):([a-z][a-z0-9-]*)/\2/g" {} +

cp "$here/project-template/.claude/hooks/"*.cjs "$dest/hooks/"

python3 - "$here/project-template/.claude/settings.json" "$dest/settings.json" <<'PY'
import json, os, sys
src, dst = sys.argv[1], sys.argv[2]

def merge(a, b):
    if isinstance(a, dict) and isinstance(b, dict):
        return {k: merge(a[k], b[k]) if k in a and k in b else a.get(k, b.get(k)) for k in {**a, **b}}
    if isinstance(a, list) and isinstance(b, list):
        seen = {json.dumps(x, sort_keys=True) for x in a}
        return a + [x for x in b if json.dumps(x, sort_keys=True) not in seen]
    return a  # existing project value wins on scalar conflicts

new = json.load(open(src))
out = merge(json.load(open(dst)), new) if os.path.exists(dst) else new
with open(dst, "w") as f:
    json.dump(out, f, indent=2)
    f.write("\n")
PY

echo "done: $dest  (review, then commit .claude/)"

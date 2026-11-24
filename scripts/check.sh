#!/usr/bin/env bash
# Sanity checks for the marketplace. Exits non-zero on the first class of failure found.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
err() { echo "FAIL: $*" >&2; fail=1; }

# marketplace entries point at real plugins whose plugin.json name matches
python3 - <<'PY' || fail=1
import json, os, sys
m = json.load(open(".claude-plugin/marketplace.json"))
bad = False
for p in m["plugins"]:
    pj = os.path.join(p["source"], ".claude-plugin", "plugin.json")
    if not os.path.isfile(pj):
        print(f"FAIL: {p['name']}: missing {pj}", file=sys.stderr); bad = True; continue
    name = json.load(open(pj))["name"]
    if name != p["name"]:
        print(f"FAIL: {pj} name {name!r} != marketplace {p['name']!r}", file=sys.stderr); bad = True
sys.exit(bad)
PY

# every SKILL.md has frontmatter with name == directory and a description
while IFS= read -r f; do
  fm=$(tr -d '\r' <"$f" | awk 'NR==1 && $0!="---"{exit} NR>1 && $0=="---"{exit} NR>1')
  name=$(sed -n 's/^name:[[:space:]]*//p' <<<"$fm")
  [ "$name" = "$(basename "$(dirname "$f")")" ] || err "$f: name '$name' != dir"
  grep -q '^description:' <<<"$fm" || err "$f: no description"
done < <(find plugins -name SKILL.md)

grep -q '^disable-model-invocation: true' plugins/caveman/skills/caveman/SKILL.md \
  || err "caveman must be explicit-only (patch not applied?)"
! grep -q '^disable-model-invocation' plugins/frontend/skills/typescript-best-practices/SKILL.md \
  || err "typescript-best-practices must be model-invoked (patch not applied?)"

if grep -niE 'casa|cheia|visagio|OrderOfDay|store_product|sku|TagQuery' \
  plugins/kotlin-spring/skills/kotlin-read-path-performance/SKILL.md; then
  err "kotlin skill references a specific project"
fi

[ ! -e CLAUDE.md ] || err "global rules belong in skills, not CLAUDE.md"

python3 -m json.tool project-template/.claude/settings.json >/dev/null || err "project-template settings.json is not valid JSON"
node scripts/test-hooks.cjs >/dev/null || err "project-template hooks self-test (run: node scripts/test-hooks.cjs)"

[ "$fail" = 0 ] && echo "OK"
exit "$fail"

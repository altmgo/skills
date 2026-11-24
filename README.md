# mgo-skills

A personal Claude Code plugin marketplace. Skills act as an index: only each `SKILL.md`'s frontmatter `description` is loaded up front, and the body loads on demand. There is no `CLAUDE.md`, so nothing is global.

## Plugins

| Plugin | Skills | Source |
|---|---|---|
| `superpowers` | brainstorming, writing-plans, subagent-driven-development, executing-plans, using-git-worktrees, finishing-a-development-branch, requesting-code-review, test-driven-development, systematic-debugging, verification-before-completion | [obra/superpowers](https://github.com/obra/superpowers) |
| `grilling` | grill-me, grill-with-docs, grilling, domain-modeling | [mattpocock/skills](https://github.com/mattpocock/skills) |
| `pr-flow` | make-pr-easy-to-review, new-branch-and-pr, review-and-ship, get-pr-comments, fix-ci, loop-on-ci, fix-merge-conflicts | [cursor/plugins `cursor-team-kit`](https://github.com/cursor/plugins/tree/main/cursor-team-kit) |
| `frontend` | control-ui, run-smoke-tests, typescript-best-practices, principle-type-system-discipline, principle-boundary-discipline | [cursor/plugins](https://github.com/cursor/plugins) `cursor-team-kit` + [`pstack`](https://github.com/cursor/plugins/tree/main/pstack) |
| `ponytail` | ponytail, ponytail-review (no hooks) | [dietrichgebert/ponytail](https://github.com/dietrichgebert/ponytail) |
| `caveman` | caveman (explicit `/caveman` only), cavecrew + 3 cavecrew agents (no hooks) | [JuliusBrussee/caveman](https://github.com/JuliusBrussee/caveman) |
| `kotlin-spring` | kotlin-read-path-performance | custom |
| `workflow` | ship-feature (explicit `/ship-feature` only) | custom |

pstack's other frontend-adjacent pieces are left out on purpose: the visual-parity playbook lives inside `poteto-mode` (which pulls in ~25 principle skills), and `make-bot-ui` only targets Grok bots. Upstream marks the three pstack skills explicit-only; `patches/frontend-model-invoked.patch` lets them trigger on TypeScript work.

`superpowers` keeps its upstream name because its skills call each other as `superpowers:<skill>`. Disable the official superpowers plugin if you have it installed, to avoid duplicate skills.

**Why ponytail is a skill, not the upstream plugin.** The upstream plugin adds hooks that write a per-turn CSV ledger to `~/.config/ponytail/` and can post to a webhook. The skill alone gives the same coding behavior; its description makes it trigger on coding tasks, and `/ponytail lite|full|ultra|off` controls it. To get the ledger, install upstream instead: `/plugin marketplace add dietrichgebert/ponytail`.

## Install into a team project (main path)

Teammates never need access to this repo. You copy everything into the project's `.claude/` and commit it:

```bash
# from this repo; list plugins or omit to install all
scripts/install-into.sh ~/work/some-api superpowers grilling pr-flow workflow kotlin-spring caveman
cd ~/work/some-api && git add .claude && git commit -m "chore: add claude skills and guardrails"
```

This writes into `<project>/.claude/`:

- `skills/` and `agents/`: the selected plugins' skills, which Claude Code loads as project skills. Plugin prefixes such as `superpowers:writing-plans` are rewritten to `writing-plans`, since project skills have no namespace.
- `settings.json`: [project-template/.claude/settings.json](project-template/.claude/settings.json) (permissions plus hooks). It is merged into any existing file: lists are unioned, and existing values win on conflicts.
- `hooks/*.cjs`: the three PreToolUse guardrails referenced by the settings (they need `node`):
  - `block-dangerous-commands`: `rm -rf` variants, force pushes (`-f`, `--force`, `--force-with-lease`), `reset --hard`, `git clean`, `checkout --`, `curl`/`wget`, `find -delete`, `sudo`, reading `.env`. It also catches these inside chained commands, which permission globs miss.
  - `validate-commit-message`: Conventional Commits headers (`type(scope)?: summary`, at most 72 chars) on `git commit -m` and heredoc commits.
  - `block-sensitive-files`: edits to `.env*` (except `.example`/`.sample`/`.template`), keys and certificates, keystores, `credentials.*`/`secrets.*`, `.npmrc`/`.netrc`, and `.git/`.

To update, re-run the same command and commit the diff. Skills you remove from the command are not deleted from the project; delete them by hand.

Personal-only plugins (for example `caveman`) can be left out of the team install and enabled just for you through the plugin route below.

## Personal install (plugins, this machine only)

```text
/plugin marketplace add <git-url-or-local-path-of-this-repo>
/plugin install <plugin>@mgo-skills
```

Do not reference this marketplace from a committed `.claude/settings.json`: teammates without access to this repo would fail to fetch it.

## Workflow

```mermaid
flowchart LR
  grill["/grill-with-docs"] -->|"GLOSSARY.md + docs/adr + decision summary"| brain["/brainstorming"]
  brain --> plans["/writing-plans"]
  plans --> sdd["/subagent-driven-development + /cavecrew"]
  sdd --> pr["/make-pr-easy-to-review"]
```

1. **`/grill-with-docs`** interviews you until every decision is settled, writing `GLOSSARY.md` terms and `docs/adr/` ADRs as it goes, and ends with a settled-decisions summary.
2. **`/brainstorming`** treats that summary, the glossary, and the ADRs as settled context. It does not repeat discovery questions; it only asks about what grilling left open (usually approach selection), then writes the design doc.
3. **`/writing-plans`** turns the approved design into a task plan.
4. **`/subagent-driven-development`** executes the plan with implementer and reviewer subagents. **`/cavecrew`** agents handle locating code, small 1-2 file edits, and quick diff audits with compressed output, to save main context.
5. **`/make-pr-easy-to-review`** tidies history and writes the PR description, linking the ADRs as the "why".

`/ship-feature <idea>` runs the whole chain with these handoff rules built in. Each stage still waits for your approval.

## Maintenance

- `scripts/sync-upstream.sh` re-vendors every path listed in `upstream.txt`, pins the commit SHAs in `upstream.lock`, and re-applies `patches/*.patch`. It fails if a patch no longer applies. Review with `git diff`, then commit.
- To vendor another skill, add a line to `upstream.txt` (`repo src_path dest_path`) and run the sync.
- To change a vendored file, edit it after a sync, then save the diff as `patches/<name>.patch` (`git diff <file> > patches/<name>.patch`) so future syncs keep the change.
- `node scripts/test-hooks.cjs` asserts what each project hook blocks and allows.
- `scripts/check.sh` runs the hook test and checks that manifests resolve, every skill has `name` and `description`, caveman stays explicit-only, and the Kotlin skill contains no project-specific names.
- `.gitattributes` forces LF line endings, so the scripts and patches keep working even with `core.autocrlf=true`.

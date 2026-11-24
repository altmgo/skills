---
name: ship-feature
description: Run the full feature pipeline end to end - grill-with-docs, brainstorming, writing-plans, subagent-driven-development with cavecrew, make-pr-easy-to-review. Use only when the user types /ship-feature.
disable-model-invocation: true
argument-hint: "[feature or idea]"
---

# Ship a feature

Run these stages in order. Each stage ends with the user's approval before the next one starts. Invoke each stage with the Skill tool; do not paraphrase the stage skills from memory.

```
/grill-with-docs -> /brainstorming -> /writing-plans -> /subagent-driven-development (+ /cavecrew) -> /make-pr-easy-to-review
```

## 1. Grill: `/grill-with-docs`

`grill-with-docs` is user-invoked only, so load what it wraps: the Skill tool twice, for `grilling:grilling` and `grilling:domain-modeling`. Interview the user on the feature until the design-tree frontier is empty. Resolved terms go into `GLOSSARY.md`; hard-to-reverse decisions go into `docs/adr/`.

Before leaving this stage, write a short **settled-decisions summary** in chat: every decision made, with the glossary terms and ADR paths it produced. Then get the user to confirm shared understanding.

## 2. Brainstorm: `superpowers:brainstorming`

Hand the summary from stage 1 to brainstorming as **settled context**. It counts as context the user has already given, which brainstorming's "Look Before You Ask" rule says never to reopen. Concretely:

- Read `GLOSSARY.md`, the new ADRs, and the summary before the first message.
- Do not re-ask the why, the scope, or any decision already in the summary. Echo the decisions back in one short paragraph instead of discovering them again.
- Ask only about what grilling left open, mostly **approach selection** and design details below the grilled level. If nothing is open, go straight to the short design and ask for approval.
- If you find a conflict with a settled decision (code disagrees, a constraint was missed), raise that specific conflict. Do not reopen the rest.
- Use the glossary terms verbatim in the design doc.

Brainstorming ends by invoking `superpowers:writing-plans`. Let it.

## 3. Plan: `superpowers:writing-plans`

Plan from the approved design doc. When asked for an execution mode, pick subagent-driven.

## 4. Build: `superpowers:subagent-driven-development` with `caveman:cavecrew`

Run subagent-driven-development as written: its implementer and reviewer subagents, its review gates, and its finishing step. Use cavecrew inside it to save main-context tokens:

- Locating code before briefing an implementer: `cavecrew-investigator`, not a vanilla explore agent.
- Surgical task (1-2 files, scope obvious): `cavecrew-builder` may stand in as the implementer.
- Quick diff audit between tasks: `cavecrew-reviewer`. It does not replace subagent-driven-development's own spec/quality review gates.
- Tasks touching 3+ files or cross-cutting refactors: keep the full implementer subagent.

## 5. Ship: `pr-flow:make-pr-easy-to-review`

Once the branch is finished and pushed (or a PR is open), make it reviewable. Use the ADRs from stage 1 as the PR's "why" and link them. Propose the plan before any history rewrite or force-push.

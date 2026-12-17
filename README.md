# agent-guardrails

Skills that stop coding agents from writing spaghetti. Not prompt advice — **enforcement**: an approved-file scope, a diff gate script that blocks debug leftovers and secrets, and a concept→owner table format that makes "reuse before create" checkable.

## The before/after

One real production codebase, audited before/after introducing this pack (numbers from the author's own scan; anonymized — grep counts, not marketing):

- the fact "task is open" re-derived in **7 places** — two of them disagreed with each other (the dashboard missed archived tasks)
- timezone math copy-pasted in **5 files** — "today" meant server UTC in two of them
- permission checks copy-pasted in **9 routes**
- one claim flow changed direction **5 times in a day** because the rule was never pinned before building
- **≈220** restatements of the same "not deleted" boolean across the codebase

After the guardrails table existed and dev-gate ran:

- the same feature (an overdue view) became **one call** into the owning service — one file, no new concept
- after the guardrails table existed and dev-gate ran, the same feature (an overdue view) became **one call** into the owning service — one file, no new concept
- new agent plans get rejected before coding when they re-derive an owned fact
- the diff gate fails any change carrying `console.log`, `TODO`, `.env` files or secret-shaped strings **before it is committed** — when dev-gate is followed. To make it non-optional, wire it as a git hook:

```sh
cat > .git/hooks/pre-commit <<'HOOK'
sh /path/to/agent-guardrails/skills/dev-gate/scripts/diff-gate.sh --staged
HOOK
chmod +x .git/hooks/pre-commit
```

## The pack

| Skill | What it enforces |
|---|---|
| [`dev-gate`](skills/dev-gate/) | Stage gates PLAN → APPROVE → EXECUTE → TEST → INFORM → COMMIT → DEPLOY. Scope lock (approved file list), search-before-create, self-review, `diff-gate.sh` before every commit. |
| [`plan-first-sop`](skills/plan-first-sop/) | Use-case table + data-flow table **before** code. One owner per fact. Produces a one-page spec you can approve. |
| [`guardrails-template`](skills/guardrails-template/) | Make a guardrails skill for your repo: concept → owning module table. Blank template + worked example + method for finding your concepts. |
| [`kiss-review`](skills/kiss-review/) | Walk core flows as a non-technical user and grade them. Fixes language and dead ends, not architecture. |
| [`convince-me`](skills/convince-me/) | Stress-test a decision, then build the honest case for or against it. Verify first, persuade second. |

## Quick start (2 min)

```sh
git clone https://github.com/Jiayue1030/agent-guardrails
# Claude Code: install the whole pack
cp -R agent-guardrails/skills/* ~/.claude/skills/
```

Any other agent (Cursor, Aider, Codex, pi): paste the SKILL.md of the skill you want into your agent rules/system prompt — each is self-contained.

First run in a new repo: `guardrails-template` → produces `<repo>-guardrails` with the concept→owner table. Then `dev-gate` uses it for every feature.

### Try the diff gate in 30 seconds
![diff-gate tests](docs/screenshots/diff-gate-tests.png)

```sh
sh tests/run.sh    # builds a throwaway git repo and proves the gate catches planted
                   # console.log, a fake apiKey, an out-of-scope file — and passes clean changes
```

### How the gates connect

```
guardrails-template ──► <repo>-guardrails (concept → owner table)
        │                        │
        ▼                        ▼
   plan-first-sop ── one-page spec ──► dev-gate
                                        │  scope.sh set <files>   (approved file list)
                                        │  EXECUTE + self-review
                                        │  diff-gate.sh            (scope + debug + secrets)
                                        ▼
                                   TEST → INFORM → COMMIT → DEPLOY
        kiss-review — on any user-facing surface      convince-me — on any decision
```

<!-- TODO: "Why I built this" — 1 paragraph, owner's voice, add before making the repo public. -->

## License

MIT

---
name: dev-gate
description: Stage-gated dev workflow (PLAN → APPROVE → EXECUTE → TEST → INFORM → COMMIT → DEPLOY) for implementing features or fixes with a coding agent. Anti-spaghetti first — reuse > extend > create, every new file justified, scope frozen to an approved file list, diff-gate blocks debug leftovers and secrets. Use whenever the user asks an agent to implement, add, build, change, fix or refactor anything in a repo with a guardrails skill. Triggers - "implement", "add a feature", "build", "fix", "refactor", "change how X works", "dev gate", "follow the gates".
---

# dev-gate

Why: repos get rebuilt many times because agents create a new helper/route/component instead of reusing the owner, touch files nobody approved, and "clean up" adjacent code. This skill puts a gate between each stage. **Default is always reuse > extend > create.** "It was easier" is not a justification.

## Step 0 — load the repo rules (always)

Before planning, find and load the repo's own rules:

1. The repo's **guardrails skill** (e.g. a skill made from `guardrails-template` in this pack), if it has one. It names the **owning module** for each concept. A plan that re-derives a concept that has an owner is rejected.
2. Otherwise: the repo's `AGENTS.md` / `CLAUDE.md` / `README` / contribution docs.
3. No rules anywhere? Ask the owner which concepts exist and who owns them, or run `guardrails-template` first. Guardrails after the spaghetti is 10× the work.

## Pick the mode (say which in one line)

- **Lite** — copy/UI tweak, 1–2 files, no business rule, no schema, no permission. Write the PLAN block in short form, state the file list, proceed. Still run TEST, INFORM, COMMIT gates.
- **Full** — anything else: a rule the guardrails define, a permission, a migration, existing rows, 2+ screens or roles, a new file. Run `plan-first-sop` (Full) for the spec, then every gate below. **Stop at APPROVE.**

Unsure → Full.

---

## 1. PLAN

Produce this block. Every field is required in Full mode.

```markdown
### Plan — <one-line intent>
**Mode:** Full | Lite

**Search-before-create**
- Searched: <grep terms / paths>  → Found: <file:line or "nothing">
- Reuse/extend: <what> | Cannot reuse because: <why>

**Pattern:** follows <existing file/function> (structurally the same).

**Files (scope-lock)**
- <path> — <change>
- NEW <path> — <why no existing module handles it>

**Blast radius**
- Routes/endpoints: …
- DB tables read/written: …   Migration: yes/no
- Importers of changed modules: <grep result count + key callers>
- Concurrent work: <open branches / worktrees / other agents touching these files>

**Rollback:** <one line>
```

Rules:
- **search-before-create** — the most important gate. Grep for an existing function, route, component, helper, hook, and the owning module from the guardrails skill. Required sentence: "I searched for X, found Y, cannot reuse because Z." Missing = plan rejected.
- **pattern-match** — name 1–2 structurally similar existing examples. No new pattern without explicit approval.
- **scope-lock** — every file named. No "and related files".
- **blast-radius** — use `grep -rn "from '<module>'"` for importers; `git worktree list` and `git branch -a --sort=-committerdate | head` for concurrent work.

## 2. APPROVE (Full mode: hard stop)

Post the plan and **wait**. Do not write code in the same turn. Show the user this checklist with your own answer for each line:

- [ ] Search-before-create proven (what was searched)
- [ ] File list reasonable, not suspiciously long
- [ ] Pattern matches something that exists
- [ ] Blast radius acceptable
- [ ] Scope is exactly the ask, not more, not less

Approval = sign-off on the exact file list. Record it so the diff gate can check it:

```bash
sh <path-to>/dev-gate/scripts/scope.sh set <file> [<file> ...]
```

(Stored in `.git/dev-gate-scope.txt` — never committed.)

## 3. EXECUTE

- **scope-freeze** — touch only approved files. Need another file → STOP, say which and why, get approval, then `scope.sh add <file>`.
- **pattern-follow** — copy the structure of the example named in PLAN. Diverging → pause and justify.
- **no-silent-new-files** — each new file gets one line in chat at creation: "Created {file} because no existing module handles X."
- **no gold-plating** — no adjacent refactors, no "while I'm in here" cleanup. Note them under *Follow-ups* in INFORM instead.
- Repo rules still apply (naming conventions, no hard deletes, flag defaults — whatever the guardrails skill says).

**Self-review before saying done** — scan your own diff for: unused imports, magic strings/numbers, logic that duplicates an existing helper, TODO / console.log / print / debugger left in, files outside scope. Then run:

```bash
sh <path-to>/dev-gate/scripts/diff-gate.sh
```

## 4. TEST

- **real-coverage** — at least one test each for: normal case, missing/invalid input, wrong role/permission.
- **edge-case-probe** — invent 3 edge cases, test them, log: "Edge cases tested: a, b, c".
- **regression** — run the repo's own test suite (full suite before merge or for big changes; typecheck/build too if the repo has them). Broken → fix before moving on. Never skip a failing test to get green.

Report failures with the exact failing line. Do not claim green without output.

## 5. INFORM

```markdown
### Done — <intent>
<One paragraph, plain English, for the owner not an engineer: what changed, why, what to watch.>

**Change map**
- <file> — <why it changed>

**Tests:** <commands run → pass/fail counts>. Edge cases tested: …
**Out of scope / follow-ups:** <things noticed, not done>
```

No file in the change map without a reason. No file in the diff missing from the change map.

## 6. COMMIT (only when the user asks)

- **conventional-commit** — `{type}({scope}): {short description}`; types `feat | fix | refactor | test | chore | docs | ci`. Example: `feat(auth): add session expiry check`.
- **diff-gate** — `diff-gate.sh --staged` must pass: no file outside the approved list, no added `console.log`, `print(`, `debugger`, `TODO`, `FIXME`, or secret-looking strings. Extra file → do not commit, tell the user, get approval.
- On the default branch → branch first (unless the user says the default branch is the deploy branch).
- **No AI attribution lines** (no Co-Authored-By Claude, no "Generated with") unless the repo's rules say otherwise.
- Never commit `.env*`, credential files, or secrets.

## 7. DEPLOY (only when the user asks)

State all three before deploying:

- **rollback-plan** — "If this breaks, rollback is: {steps}." Not straightforward (migration, data backfill) → flag and wait.
- **env-check** — list every env var the change needs; confirm each is set in the target env. Missing → do not deploy.
- **migrations** — check migration status first and confirm which DB the env file points at; ask before touching any hosted/remote DB.

After deploy:
- **verify the new build is running** — a failed build can keep the old version serving 200. Grep the running build/logs for the new feature; don't trust `tail -1`.
- **smoke-test** — hit the 3 most critical paths for this change; log pass/fail per path. Any fail → roll back now, then report.

---

## Anti-patterns that fail the gate

- New `utils/xyz.ts` next to an existing helper that does 80% of it → extend the existing one.
- New API route when the module's existing route could take a parameter.
- Re-deriving a fact that has an owning module (status, membership, permissions, "what counts as X") instead of calling the owner.
- Renaming/moving files "for consistency" inside a feature change.
- Plan says 3 files, diff shows 9.

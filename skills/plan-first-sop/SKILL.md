---
name: plan-first-sop
description: Building SOP — plan, then questions, then a data flow and a use-case flow, BEFORE writing code. Use at the start of any feature, rule change or non-trivial fix, whenever the request touches who-owns-what, permissions, deletion, time, existing data, migrations or more than one screen. Produces a one-page spec the user can approve, then drives build, verify and docs. Triggers - "build", "add a feature", "new flow", "change how X works", "plan this", "sop", "what should the process be", or when a request is vague about who/when/what-happens-to-old-data.
---

# plan-first-sop

Why: most rework comes from building before the rule was pinned — a claim flow reversed five times in a day, "deleted" and "active" meaning different things in different queries. This SOP forces the rule, the data flow and the use cases onto one page **first**.

Pairs with: `dev-gate` (gates around the build), `guardrails-template` (concept → owning module; load it when the repo has one), `kiss-review` and `convince-me` — all in this pack.

## Pick the mode (say which in one line)
- **Lite** — copy/UI tweak, one screen, no rule, no data change: do steps 1 and 6 only.
- **Full** — anything touching a rule, a permission, a migration, existing rows, or 2+ screens/roles: do steps 1–7.

## Steps

### 1. Intent (one sentence)
"<Actor> does <action> when <trigger> and should see <result>." If the user's message lacks actor, state, or done-definition, name what is missing in ONE line, pick a sensible default, and continue — don't stall.

### 2. Use-case flow (table)
One row per case. Always include these columns and the four variant rows:

| # | Actor + state | Trigger | System does | User sees | Notes |
|---|---|---|---|---|---|
| happy | | | | | |
| no permission | user without the permission | | | | which permission? checked where? |
| concurrent | two actors at once | | | | who wins, what the loser sees |
| old data | rows created under the old rule | | | | backfill? default? |

Add a row per kind that behaves differently (plan type, tier, environment, parent/child) and per "empty/edge" (nothing left, deleted, expired, outside the time window).

### 3. Data flow (table)
| Fact | Stored in | Written by | Read by | Kept in sync by |
|---|---|---|---|---|
Rules: every fact has ONE owner module. If "Written by" lists more than one place, STOP — name the owner first (extend it, don't add a copy). Mark every read path that must apply the same filter (deleted, scope, timezone). Take owners from the repo's guardrails skill.

### 4. Questions (grill the unknowns)
Ask only what the tables could not answer, one block, each with your recommended default. Always check: permission name and scope · what counts as deleted/countable · timezone (which zone, where is it configured) · existing rows and backfill · does it need a migration (expand → code → contract) · audit trail · who can see/export it · how it is tested · what is explicitly OUT of scope.

### 5. Spec + plan (one page — get approval before coding)
```
Intent: …
Rules (numbered, testable): 1. … 2. …
Use-case table: (from step 2)   Data-flow table: (from step 3)
Pieces (each = one commit): P1 … P2 …
Tests through the owner's interface: T1 … T2 …
Migrations: none | name + steps
Docs to update: whatever docs this repo already maintains (README, CONTRIBUTING, docs/, CONTEXT…)
Out of scope: …
Risks / unverified: …
```
If the user already said "go ahead" with no new unknowns, show the spec and proceed.

### 6. Build in small commits
Branch off the default branch. Per piece: write the test first for the new rule, implement through the owner module, run the repo's typecheck/lint. Commit with a message that states the rule, not the diff. Never skip hooks, never push or touch a hosted/production DB without being told.

### 6b. Quality gates (Full mode — every piece passes these before it is "done")
1. **Module:** the rule/resource lives in ONE module with a clear interface; no business rule inline in a route or controller.
2. **Audit:** every write — and every bulk or AI-run action — writes an audit row saying who did what to which record.
3. **Layering:** no component fetches or imports server code directly (types only); no new import cycle; file stays ≲ 500 lines.
4. **UI:** lists/forms/deletes use the repo's shared table/form/modal components; no hand-rolled table, no hand-rolled 403 handler.
5. **DB:** one owner per fact; no new index that is a prefix of another; `created_at/updated_at/deleted_at` on new tables; expand → code → contract.
6. **Redundancy:** the PR lists what it deleted (args, helpers, state, casts); allow-lists only shrank.

### 7. Verify, close, and sweep
- Run the repo's typecheck + unit tests; run a build if client/server boundaries changed; raw SQL → run on a local DB and compare counts before/after.
- Walk the use-case table once more against the real build: each row has a test or an explicit "not tested" note.
- **Sweep:** search for the same pattern elsewhere (second copy of the rule, other readers of the fact). Fix or list them.
- Update the docs named in the spec.
- Final message: what changed, what is untested, what the user must do (merge, migrate, redeploy).

## Prompt coach (use when the request is thin — 1–2 lines, not a lecture)
Offer the missing piece in their words, e.g.: "I'm assuming: actor = editor, applies to all record types, old unassigned records stay as they are, done = assign works and a loser of a race sees a conflict error. Correct me if not." The good prompt shape is: **who + state → action → what must/must not happen → done-definition → "search for the same pattern elsewhere"**.

## Don'ts
- Don't write code before the use-case and data-flow tables exist (Full mode).
- Don't add a second writer/reader of a fact that has an owner.
- Don't default an unreviewed/unknown value to PASS/true — leave it null.
- Don't call it done on typecheck alone, or on mocked tests for SQL.
- Don't ask a question the codebase or its docs can answer — read it.

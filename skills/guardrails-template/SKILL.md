---
name: guardrails-template
description: Create a guardrails skill for a specific repo — a table mapping each domain concept to its ONE owning module, so agents stop re-deriving facts and duplicating logic. Blank template, a worked example on a fake todo app, and a method for finding your concepts and owners when the repo has none. Use with "make guardrails for this repo", "find my concept owners", "audit who owns what", or as the first run of dev-gate in a repo without rules.
---

# guardrails-template

A guardrails skill is **one table**: concept → owning module → rule for touching it. That table is what makes dev-gate's "search-before-create" gate enforceable: the agent can't claim it must create a duplicate when the table names the owner.

Architecture guides describe how code should be shaped. A guardrails table pins **where each fact lives** in *this* repo — that is the part agents keep getting wrong, because they re-derive "is it done / who owns this / what counts as X" instead of calling the owner.

## 1. Find your concepts without owners (the method)

Work in this order; each step feeds the next.

1. **Grep for re-derivations.** Search the codebase for boolean/status logic repeated in 2+ places: `isDeleted|deleted_at|isActive|status ===|completed|archived`, plus date/timezone math and permission checks. Each cluster is a concept with no single owner.
2. **Interview the schema.** Every table/entity with a state column (`status`, `flags`, `deleted_at`) or a many-to-many is a concept candidate. Enumerate them.
3. **Ask the domain questions.** For each candidate: "If I asked the product owner 'what counts as done?', who answers?" The module that would have to answer is the owner. If two modules would answer differently — that is your bug, and the reason the table exists.
4. **Write the one-line rule per concept.** Not an essay: "counting incomplete tasks = `taskService.pendingCount()`; never `!t.deleted && !t.completed` inline."
5. **Get it signed.** The table is wrong until someone who knows the domain confirms each row.

## 2. Blank template (copy into `skills/<repo>-guardrails/SKILL.md`)

```markdown
---
name: <repo>-guardrails
description: Concept → owning module map for <repo>. Load before any plan that touches
  business logic; a plan that re-derives an owned fact is rejected. Companion to dev-gate.
---

# <repo> guardrails

## 1. Concept → owner

| Concept (the question it answers) | Owner (module/file) | Rule |
|---|---|---|
| Is a task deleted? | `src/tasks/taskService.ts` | Only via `taskService.softDelete()`; readers use its filters. Never `!row.deleted` inline. |
| … | … | … |

## 2. Shared patterns (use, don't reinvent)

| Need | Use | Not |
|---|---|---|
| Table + filters + export | `<DataTable>` component | hand-rolled list |
| Confirm before destructive | `<ConfirmModal>` | `confirm()` |
| Raw DB error → human text | `humanQueryError()` | showing the driver error |

## 3. Hard rules (violate = plan rejected)

1. One owner per fact (§1). Re-deriving an owned fact anywhere else is a bug.
2. Every write goes through the owner's interface — routes never touch the DB directly.
3. Nothing hard-deleted. `deleted_at` + owner filter, everywhere.
4. Permissions checked in the owning module, not the route/component.
5. New concept → add a row here first, then build.
```

## 3. Worked example — a fake todo app

The repo: `src/` with `models/` (Prisma), `services/`, `app/api/` routes, React pages. Grep for re-derivations finds:

- `!task.deleted && !task.completed` in 4 components, `where({ completed: false, deleted: null })` in 3 routes, and a dashboard query using `status !== "done"` — three definitions of "open task".
- Timezone math (`toISOString().slice(0,10)`) in 5 files — "today" means server UTC in two of them.
- `if (!member) throw` permission checks copy-pasted in 9 routes.

The guardrails table an agent would produce:

| Concept (the question it answers) | Owner | Rule |
|---|---|---|
| Is a task open? ("what do I still have to do?") | `services/taskService.ts` → `openTasks(userId)` | "open" = not deleted, not completed, not archived. Never re-derive with inline booleans; the dashboard's `status !== "done"` was a real bug (missed archived). |
| Is a task done? | `services/taskService.ts` → `complete()` | Done means the `completed` row + `completed_at`. Deleting does not count as done. |
| Is a task deleted? | `services/taskService.ts` → `softDelete()` | `deletedAt` timestamp, never a hard delete. Every reader filters through taskService. |
| What is "today" for a due date? | `lib/clock.ts` → `today(tz)` | One place; timezone = user's profile zone, server zone is a bug. No raw `.slice(0,10)` on ISO strings. |
| Can this user edit this list? | `services/access.ts` → `assertMember(listId, userId)` | Called by every route before touching data. No inline `if (!member)` in routes. |
| Audit trail | `services/audit.ts` → `log()` | Every write through any service calls `log()`; routes never write audit rows themselves. |

Before/after for one change ("show overdue tasks on the dashboard"): before, the agent added a 4th definition of "open" and a second timezone bug; after, the plan is one call to `taskService.openTasks()` plus an overdue filter inside taskService — one file, no new concept.

## 4. Keeping it alive

- New concept → row first, code second. The table edit is part of the same PR.
- Review the table when a refactor renames a module — stale owner names make the table worse than nothing.
- If a row's rule needs more than ~2 sentences, the concept is really two concepts; split the row.

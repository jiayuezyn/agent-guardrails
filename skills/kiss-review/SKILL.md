---
name: kiss-review
description: KISS usability review — walk the core user flows as a NON-TECHNICAL user and grade them Keep-It-Stupid-Simple. Architecture can be clean and comprehension can still fail: a module can have one owner and still speak database. Use when asked to "run the KISS test", "check usability for non-tech users", "is this too complicated for <role>", or before shipping any new user-facing surface. Companion to guardrails (that guards architecture; this guards comprehension).
---

# kiss-review

Why this exists: a system can be architecturally clean and still speak database. Non-technical users are the majority; every raw error, internal term, and unexplained state costs them a question to someone else — and that question lands on the person who built the screen.

**The rule: a person should never need to know the data model to use a screen.** If a screen can only be used by someone who knows what an internal `flags` column, a lock window, or a raw driver error is, the screen fails — fix the screen, don't train the user.

## 1. The flow walk

Pick the 3–6 flows that carry most of the product's daily use — the do-the-work flow, the resume flow, the "what's wrong today" flow, one create/configure flow, the permissions view, and error recovery. Walk each **as the persona who actually uses it** (end user, admin, ops — name the persona per flow), grade each step ✅ / ⚠️ / ❌ with file:line evidence, and answer the one question the flow must answer:

| Flow type | Persona | The one question it must answer |
|---|---|---|
| Do the work | end user | "What do I do next, and can I do it right now?" |
| Leave and come back | end user | "Is it still mine? Where do I find it?" |
| What's wrong today | admin/ops | "Which items are stuck, who owns them?" (≤ 3 clicks) |
| Create/configure end-to-end | admin | "What must I configure, in what order, and am I done?" |
| Who can do what | admin | "Who can do what, and why can't this person?" |
| Error recovery | any | "What happened and what do I do now?" |

## 2. The KISS rules graded

1. **One number, one meaning.** A count shown to humans must be unambiguous. If "done" means different things per record type, never show an ambiguous rollup — show the breakdown.
2. **Every lock has a reason and a time.** "Locked" / "read only" without why + when fails. Windows show their end time.
3. **Raw database errors never reach a person.** Map to a sentence + next action (one owning function); raw text stays in logs/tooltips.
4. **Every dead end has a door.** Empty/blocked states name the next action ("pick up a job from your dashboard"), ideally as a link.
5. **Freshness is stamped.** Live numbers carry `As of <time>`.
6. **Jargon stays in the DB.** Internal terms (table names, flags, enum values) never appear as UI labels without a tooltip that translates them.
7. **Config surfaces need a checklist.** Any multi-tab/multi-step setup shows required steps + done state ("Setup 3/4 ✓✓✓○").
8. **Standard widgets only.** Lists use the repo's shared table component (pagination, select, export); filters share one width/style and every filtered view has Clear-all.
9. **Destructive = a real confirm modal, never `confirm()`/`prompt()`**, with the consequence stated in the modal.
10. **One screen, one primary action.** Color = meaning (green done, amber waiting, red needs action), used consistently.

## 3. Report format (deliver like this)

```
## <Flow name>
| Step | Result | Why (file:line) |
Conclusion: PASS / FAIL per flow
## KISS language audit  (terms & error text a novice hits)
## Top fixes  (cost S/M, ranked by daily pain)
```

Verify claims by reading the code, not from memory. Supporting evidence: count hand-rolled tables, files > 500 lines, raw-error paths that skip the owning mapper.

## 4. Don'ts

- Don't grade screens you didn't open. "Looks fine" is not a grade.
- Don't propose redesigns — this review fixes language and dead ends, not information architecture.
- Don't re-report fixes already landed; check current code first.

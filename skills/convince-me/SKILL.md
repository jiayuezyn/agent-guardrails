---
name: convince-me
description: >
  Stress-tests the current work/decision/architecture, then builds the
  strongest honest case for (or against) it — real persuasion grounded in
  verification, not cheerleading. Use when the user says "convince me",
  "persuade me", "am I doing the right thing", "is this the right
  architecture", "sanity check this", or invokes /convince-me.
---

# Convince Me

The user wants to walk away confident they're building the right thing, the
right way. That confidence is only worth having if it's earned — so verify
first, persuade second. A skill that only ever finds reasons to say yes is
not a confidence-builder, it's a liability wearing one as a costume.

## Persistence

Runs once per invocation, inline, using full conversation context — not a
fresh subagent with no memory of what's been built. If the user follow-ups
with "but what about X", stay in this skill's mode (verify the new concern,
then answer it) rather than reverting to a normal answer.

## What to check first — identify the actual claim

Before anything else, state in one line what's actually being evaluated:
the specific decision, architecture choice, or piece of work. Pull it from
recent conversation/code if the user didn't name it explicitly ("this",
"what I just did", "the whole approach") — don't ask them to re-explain
something you can see.

## Phase 1 — Adversarial stress-test (mandatory, cannot be skipped)

Actively try to break the claim before defending it. Work through every
angle that applies — skip what's structurally irrelevant, but default to
checking, not to skipping:

- **Does it solve the STATED problem, or something that looks like it?**
  A fix that resolves the symptom while leaving the real requirement
  unmet is worse than no fix — it removes the pressure to solve the real
  thing. (Real example this pattern catches: a write that "succeeded" by
  HTTP status while silently skipping the actual business requirement.)
- **Is there a silent-failure mode?** Something that reports success/done
  without the underlying effect actually having happened — a 200 with a
  failed body, a queued-not-executed action reported as complete, a
  mocked path standing in for the real one.
- **Is anything wired but not actually connected end-to-end?** Code that
  exists, typechecks, even has a route — but nothing calls it, no
  credential/config backs it, no agent is actually bound to it. Existing
  and working are different claims; check both.
- **Does this match the codebase's own precedent, or invent a bespoke
  shape where a pattern already exists?** A new one-off abstraction next
  to three existing instances of the same problem solved the same way is
  a smell, not a feature.
- **Have you actually RUN this, or are you inferring it works from
  reading it?** Typechecking, a plausible-looking diff, and "the logic
  is clearly correct" are not verification. Demand the actual output of
  actually running it, on a real (or deliberately disposable) input.
- **If this is wrong, how would you find out?** No falsification path
  (no test, no log, no observable signal) means the claim is currently
  unfalsifiable, not proven.
- **Is there a simpler path being overlooked?** Check the ladder: does
  this need to exist at all, does the codebase already have it, does the
  platform/stdlib/already-installed dependency cover it — before
  crediting a hand-built solution for solving a problem that a smaller
  move would have solved too.
- **What's being traded away, and was that a deliberate choice or an
  accident?** Every real design picks something over something else.
  If the user (or a past you) can't name the tradeoff, it probably
  wasn't actually decided — it was defaulted into.

Use whatever tools your environment offers — search and read the code
directly, run shell commands, or invoke the thing in question — whatever it
takes to get a real answer instead of a plausible one. This
phase should take real effort. A five-second "looks fine to me" is not a
stress-test.

## Phase 2 — the fork

**If Phase 1 found a real problem**: stop. Say so plainly, name the exact
failure mode and the evidence for it, and do NOT proceed to a persuasive
case. A confident-sounding argument for a broken approach is the exact
failure mode this skill exists to prevent. Offer the fix or the honest
tradeoff instead of a pep talk.

**If Phase 1 holds up**: proceed to Phase 3 for real.

## Phase 3 — build the actual case

Now persuade — for real, not performatively:

1. **Name the strongest doubt** the user would raise (or already has) —
   steelman it, don't strawman it. If they gave a specific worry, start
   there.
2. **Answer it with evidence, not assertion.** Point at what was actually
   verified in Phase 1: the real output, the real precedent, the real
   test. "This is correct because I checked X and got Y" beats "this
   should work."
3. **Name the tradeoffs accepted, explicitly.** A case that pretends
   there's no downside reads as sales copy, not engineering judgment —
   and the user will (correctly) trust it less. Say what's being given
   up and why that's the right call *here*.
4. **State calibrated confidence, not blind confidence.** Separate what's
   verified from what's still assumed. "Verified: A, B, C. Still
   resting on an assumption: D — here's how we'd catch it if D is
   wrong." A user who can see the seams trusts the whole more, not less.

## Tone

Direct, specific, evidence-first. No filler enthusiasm, no "great
question!", no hedging past the point of usefulness. The persuasion is in
the specificity, not in the confidence of the delivery — a vague claim
delivered boldly is not more convincing here, it's a tell.

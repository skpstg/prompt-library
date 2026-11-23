# Addendum 1: Same quick plan in both skills; clearer quick wording and tests
Status: done on 2026-11-23
Base commit: 372cafa
Reason: review feedback

## What to change
Review S734 (score 8.5/10, verdict clean) on 7b7b0d5:
- should-fix, `implement-change/SKILL.md` no-plan path: it writes `Size: quick` but no `## Context`, while
  `plan-template.md` says a quick plan keeps "Context (the code involved and every other place the same rule lives…)".
  Implement-change step 2 and code rule 8 read the plan's Context. Fix: add `## Context` to the heading list.
- nit, `plan-change/SKILL.md` Sizes: "the root cause is not verified" is not a quick criterion. Fix: "Whenever a quick
  criterion fails or the root cause is not verified, at the start or during the investigation, …".
- nit, `plan-change/SKILL.md` step 4: the split and section asks read as separate asks in quick too. Fix: prefix both
  with "In `full`,".
- nit, `tests/plan-change-skill.sh`: the `quick` and `full` asserts pass on any mention. Fix: assert the Sizes table rows.

## Tests
- N1. Given implement-change with no plan, then the quick plan it writes has a short `## Context` (the code involved and
  every other place the same rule lives). `tests/implement-change-skill.sh`. Fails today because the heading list has no Context.
- N2. Given plan-change's Sizes, then an unverified root cause is named apart from the quick criteria.
  `tests/plan-change-skill.sh`. Fails today because the sentence lists it as a criterion.
- N3. Given plan-change step 4, then the split and section asks are "In `full`,". `tests/plan-change-skill.sh`.
  Fails today because both asks are unconditional.
- N4. Given plan-change, then the Sizes table has the `quick` and `full` rows. `tests/plan-change-skill.sh`.
  Fails on c3edba7 (no table); the old asserts passed on any mention of the words.

## Existing tests to update
- `tests/plan-change-skill.sh`: the bare `` `quick` `` / `` `full` `` asserts become the table-row asserts (N4), and the
  criterion-sentence asserts follow the new wording (N2). The reviewer asked for both.

## Steps
- [x] `tests/implement-change-skill.sh`, `tests/plan-change-skill.sh`: add N1-N4 and see N1-N3 fail.
- [x] `implement-change/SKILL.md` step 1: `## Context` in the no-plan heading list (N1).
- [x] `plan-change/SKILL.md` Sizes and step 4 wording (N2, N3).
- [x] `ai-workspace/context/change-maps.md` "Plan size": the two section lists now match.

## Decisions
None.

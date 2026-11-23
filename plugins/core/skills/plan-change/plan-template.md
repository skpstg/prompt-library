# Plan template

Keep every section the size uses. Write "None" when a section does not apply, so the reader knows it was
checked. Keep each section as short as the change allows. Point to code by path and symbol, never
by line number.

A `quick` plan keeps only Problem, Done when, Out of scope, User stories and tests, Existing behaviour to protect,
Existing tests to update, Decisions, Context (the code involved and every other place the same rule lives, without
its tables), Steps and Stop and re-plan if.

```markdown
# <Change title>
Status: draft | approved on YYYY-MM-DD | done on YYYY-MM-DD
Mode: feature | bugfix | refactor | config | docs
Size: quick | full
Base commit: <written by implement-change when it starts>

## Problem
<Bug: what happens, what should happen, how to reproduce it, where the reproduction ran (here,
user-run or the environment named) and the root cause with its evidence, or "root cause not
verified" if nobody ran it. Feature: who needs what, and why.>

## Done when
<Every test in User stories and tests passes, the existing suite passes, and any other check the
user asked for.>

## Out of scope
<What this change will not do.>

## User stories and tests
Approved on YYYY-MM-DD

### Story: <title>
As a <role>, I can <capability>, so that <benefit>.

Scenario: <name>
  Given <starting state>
  When <action>
  Then <expected outcome>
  Test: <test file, following the repo's test layout>. Fails today because <reason>.

<One story per capability; for a bug, a story for the correct behaviour. Scenarios cover the
normal case, edge cases and errors. For a bug, one scenario reproduces it.>

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
<Every behaviour the change touches and must keep. "Covered by" names an existing test or says
"no test"; every "no test" row gets a test to add.>

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
<Tests that assert behaviour the requirement changes.>

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
<Every decision the user made, and why.>

## Context
<Other places the same rule lives, with the code involved as path: symbol — role.>

### Reusable code found
| Code | Where | Reused for |
|---|---|---|

### Where new code goes
| New code | Location | Why there |
|---|---|---|

### Types to extend
<Existing types the change extends, as path: symbol. "None" if there are none.>

## Steps
- [ ] 1. Add the tests in "Existing behaviour to protect". Verify: they pass.
- [ ] 2. Add the scenario tests and update the tests in "Existing tests to update". Verify: they fail
   for the reason stated.
- [ ] 3. <What changes> — <path: symbol>.
   Depends on: <step numbers, or none>
   Verify: <tests that now pass>
   Rollback: <how to undo this step>
<One vertical slice per step: it can be verified on its own. Refactoring, only if the user asked
for it, comes last. Verify: every test still passes.>

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
<What else could break: data, APIs, other modules, deployment. Likelihood and impact: low,
medium or high.>

## Stop and re-plan if
<Findings during implementation that would make this plan wrong.>
```

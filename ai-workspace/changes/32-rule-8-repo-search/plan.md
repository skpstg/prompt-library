# code-rules: rule 8 searches the repo, not only the plan's Context (#32)
Status: approved on 2026-11-23
Mode: bugfix
Size: quick
Base commit: 1dd4f0bc083935973f1fcf6eb40ceb0a0935ccf8

Issue: https://github.com/skpstg/prompt-library/issues/32

## Problem
Rule 8 in `code-rules.md` (identical copies in implement-change and review-change) reads:
- Rule: "Change every place the plan's Context says the same rule lives, or reuse one shared copy."
- Check: "Each place is in the diff or calls the shared copy."

"Each place" means each place the plan's Context lists, so a place the plan missed is never looked for and
passes, both in implement-change's self-review (SKILL step 5) and in review-change's reviewer (reviewer.md
step 3, "using its Check column").

Reproduce: a form and an API both hold a name limit of 30; the plan's Context lists only the form; the diff
changes the form to 50. Read rule 8 as a reviewer would: nothing in the row asks for a place outside
Context, so the API is never checked and rule 8 passes.

Root cause: the Rule column limits the scope to "the plan's Context says", and the Check column follows it.

## Done when
- Rule 8's Rule no longer limits the scope to the plan's Context, and its Check says to search the repo for
  the value or condition the diff changes, starting from the places the plan's Context lists.
- Both `code-rules.md` copies stay identical and name no search tool.
- Every test below passes and `bash .github/scripts/check.sh` ends with `✔ Validation passed`.
- A manual run in a scratch repo: the new Check finds the missed place; the old one passes it.

## Out of scope
- The ai-dlc pack; every rule but rule 8.
- reviewer.md, completion-evidence.md, plan-change (checked consistent; see Context).

## User stories and tests
Approved on 2026-11-23 (user, via Herdwright: "Q1. recommended Q2. recommended Q3. recommended")

All tests are in `tests/shared-rules.sh`, looping over the implement-change and review-change copies.

### Story: rule 8 finds every place
As a developer or reviewer applying rule 8, I search the repo for the value or condition the diff changes,
so that a place the plan missed is found instead of passing.

Scenario: repo-wide search
  Given rule 8 in both copies
  When tests/shared-rules.sh runs
  Then each contains "search the repo for the value or condition the diff changes"
  Test: tests/shared-rules.sh. Fails today because the Check names no search.

Scenario: Context is the start, not the limit
  Given rule 8 in both copies
  When tests/shared-rules.sh runs
  Then each contains "Starting from the places the plan's Context lists"
  Test: tests/shared-rules.sh. Fails today because Context is the whole scope.

Scenario: no Context-only scope
  Given both copies
  When tests/shared-rules.sh runs
  Then neither contains "every place the plan's Context says"
  Test: tests/shared-rules.sh. Fails today because the Rule column has it.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| The two code-rules.md copies are identical | tests/library-layout.sh (`cmp` loop) | — |
| Every rule keeps a Bad and Good example | tests/review-change-skill.sh | — |
| Rule 8's example: one shared constant | no test | tests/shared-rules.sh: both copies contain "Good: form and API both use one \`MAX_NAME_LENGTH\`." |
| Rule 8 allows one shared copy | no test | tests/shared-rules.sh: both copies contain "or reuse one shared copy" |
| Skills stay stack-agnostic: rule 8's row names no search tool | no test | tests/shared-rules.sh: the `\| 8 \|` row has no `grep`, `rg`, `ripgrep`, `ag ` or `git grep` |

### Existing tests to update
None.

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Mode and size | bugfix or feature; quick or full | bugfix, quick | User: "Q1. recommended" (a missed place passes: wrong behaviour; one file in two copies plus one test file) |
| Wording | Both columns; the issue's Check only | Both columns. Rule: "Change every place the same rule lives, or reuse one shared copy." Check: "Starting from the places the plan's Context lists, search the repo for the value or condition the diff changes and name your search terms. Each place found is in the diff or calls the shared copy." | User: "Q2. recommended" (Check only leaves Rule and Check contradicting, against CONTRIBUTING "No contradictory rules"; no search tool named) |
| Where the tests go | tests/shared-rules.sh over both copies; tests/review-change-skill.sh | tests/shared-rules.sh | User: "Q3. recommended" (it holds the copied files' content checks) |

## Context
- `plugins/core/skills/implement-change/code-rules.md` and `plugins/core/skills/review-change/code-rules.md`:
  the rules table, row 8 — the only place the rule lives; identical copies (`tests/library-layout.sh`).
- `review-change/reviewer.md` step 3 reads each rule's Check column and skips the parts that need a plan when
  there is none: with the new Check only "starting from Context" needs a plan; the search still runs. No change.
- `completion-evidence.md` (three copies): no mention of rule 8 or its scope. No change.
- `plan-change/SKILL.md` step 2 and `plan-template.md` Context ("every other place the same rule lives"):
  Context stays the starting point. No change.
- Rule 17's Check ("Name your search terms and paths and what they found") is the wording rule 8 mirrors.

## Steps
- [x] 1. Add the protect checks to tests/shared-rules.sh. Verify: it passes on today's code.
- [x] 2. Add the three scenario tests to tests/shared-rules.sh. Verify: each fails for the reason stated.
- [x] 3. Rule 8's Rule and Check — implement-change/code-rules.md, copied to review-change/code-rules.md.
   Verify: tests/shared-rules.sh, tests/library-layout.sh, tests/review-change-skill.sh, tests/implement-change-skill.sh pass.
- [x] 4. Run `bash .github/scripts/check.sh` and the manual scratch-repo run. Verify: all pass.

## Stop and re-plan if
- reviewer.md, completion-evidence.md or plan-change must change too.
- A test other than tests/shared-rules.sh must change, or an existing test pins rule 8's old wording.

## Facts for maintain-context
No change to `ai-workspace/context/`. Checked: `change-maps.md` "Files copied into several skills" still lists both
`code-rules.md` copies, its find command finds them, and "their content by `tests/shared-rules.sh`" now also holds
for `code-rules.md`; no context doc, README, CONTRIBUTING or AGENTS.md describes rule 8's scope;
plan-change and implement-change still fill Context with "every other place the same rule lives", which rule 8
now starts from. `tests/context-docs.sh` passes.

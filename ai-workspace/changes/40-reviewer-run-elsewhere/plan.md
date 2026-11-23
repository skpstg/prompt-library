# review-change: the reviewer follows the "can this step run here?" rule (#40)
Status: approved on 2026-11-23
Mode: feature
Size: quick
Base commit: fc306a07e34f822de0ae3af24251b4ca693dc5cb

Issue: https://github.com/skpstg/prompt-library/issues/40

## Problem
#29 gave plan-change, implement-change and verify-change one rule for a step that cannot run here: say what is
missing and let the user choose (another environment the context names, the user runs it, or stop).
review-change was left out. `plugins/core/skills/review-change/reviewer.md` Review step 2 says: "If you cannot
run them, list the scenarios under Not checked as `required`." That never claims a pass, but the user gets no
way to have those tests run, and the report does not say where a test ran.

## Done when
- reviewer.md offers the three options when the scenario tests cannot run here and records where each ran.
- "Not checked", `required`, stays the result when the user stops; nothing nobody ran is reported as checked.
- Every test below failed first for its stated reason and now passes; `DISABLE_AUTOUPDATER=1 bash
  .github/scripts/check.sh` ends with `✔ Validation passed` and every `tests/*.sh` prints PASS.
- A hand run in a scratch repo whose tests cannot run: the reviewer returns the Question block with the
  options; "stop" gives Not checked `required`; pasted output of the exact commands is recorded `user-run`.

## Out of scope
- The three `completion-evidence.md` copies, both `code-rules.md` copies and the four shared Rules bullets.
- The "Before a step that runs code" Rules bullet of the other three skills, and adding it to review-change's
  Rules (see Decisions).
- Every SKILL.md frontmatter, `plugin.json`, the version and README (#8 owns them).
- review-change's verdict rules (step 3): unchanged.

## User stories and tests
Approved on 2026-11-23 (user, via Herdwright: "Approved #40 plan")

All tests are in `tests/review-change-skill.sh`. REVIEWER is reviewer.md, SKILL is review-change's SKILL.md.

### Story: a reviewer that cannot run the tests gives the user a way to get them run
As a developer whose review cannot run the scenario tests here, I am told what is missing and choose what
happens, so that the tests are run somewhere or honestly reported as not checked.

Scenario: R1 check first, never a silent skip
  Given REVIEWER step 2
  When tests/review-change-skill.sh runs
  Then it has "check they can run here", "never skip them silently" and "say what is missing"
  Test: tests/review-change-skill.sh. Fails today because reviewer.md has none of them.

Scenario: R2 the three options, through a Question block
  Given REVIEWER step 2
  When tests/review-change-skill.sh runs
  Then it has "in a Question block that asks the user to choose", `ai-workspace/context/environments.md`,
  "ask every time", "never production", "pastes the output" and "or stop"
  Test: tests/review-change-skill.sh. Fails today because reviewer.md offers no option.

Scenario: R3 where it ran is recorded and reported
  Given REVIEWER and SKILL
  When tests/review-change-skill.sh runs
  Then REVIEWER has "Record where each test ran: here, `user-run` or the environment named, with the exact
  commands" and "where it ran" on its `Requirements checked:` line; SKILL's report has "where it ran" on its
  `Requirements checked:` line
  Test: tests/review-change-skill.sh. Fails today because neither names where a test ran.

Scenario: R4 stop means Not checked; only what ran counts
  Given REVIEWER step 2
  When tests/review-change-skill.sh runs
  Then it has "or stop, and you list the scenarios under Not checked as `required`", "What nobody ran is not
  checked" and "a statement with no output is not evidence", and no longer "If you cannot run them, list"
  Test: tests/review-change-skill.sh. Fails today because the old sentence is there and the new ones are not.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Tests that did not run are listed under Not checked as `required` | no test | tests/review-change-skill.sh: REVIEWER has "under Not checked as \`required\`" |
| Required work not checked is never `APPROVE` | no test | tests/review-change-skill.sh: SKILL has "required work was not checked" |
| The reviewer runs each scenario's test and changes no file | tests/review-change-skill.sh ("Run each scenario's test", "Do not change any file") | tests/review-change-skill.sh: REVIEWER has "Running tests is not changing a file" |
| A reviewer that needs a decision returns a Question block; the main agent asks and re-runs | tests/review-change-skill.sh ("Question block", "If the reviewer returns a Question block") | — |
| A missing result or a blocked item never means approval | tests/lifecycle-flow.sh | — |
| review-change writes no file | tests/review-change-skill.sh ("Write no file") | — |
| reviewer.md links to no file the subagent was not sent | tests/review-change-skill.sh | — |
| The `completion-evidence.md` and `code-rules.md` copies and the shared Rules block stay identical | tests/library-layout.sh | — |
| user-run evidence counts only with pasted output of the exact commands | tests/shared-rules.sh (completion-evidence loop) | — |

### Existing tests to update
None.

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Mode and size | feature or bugfix; quick or full | feature, quick | User, 2026-11-23: "Approved #40 plan: feature, quick" (two skill files, one test file, no new dependency) |
| Where the rule is stated and its wording | (a) reviewer.md step 2 plus "where it ran" on the `Requirements checked:` line of reviewer.md and of SKILL.md's report; (b) reviewer.md only; (c) also #29's Rules bullet in review-change | (a). #29's phrases, with three differences review-change forces: the reviewer cannot ask, so it returns a Question block; review-change writes no file, so the record is the report; "not verified" reads "not checked" | User, 2026-11-23: "Approved #40 plan: (a) as recommended" ((b) leaves the report no slot for where a test ran; (c)'s "Record the choice in the plan's `## Decisions`" contradicts "Write no file") |
| Where the tests go | tests/review-change-skill.sh; tests/shared-rules.sh | tests/review-change-skill.sh | User, 2026-11-23: "Approved #40 plan: tests/review-change-skill.sh" (it holds the reviewer.md checks; the shared-rules loop compares one identical bullet) |

## Context
- `plugins/core/skills/review-change/reviewer.md`: "## Review" step 2 (runs the scenario tests; the sentence to
  replace) and "## Return exactly this" (`Requirements checked:`, `Not checked:`, the Question block).
- `plugins/core/skills/review-change/SKILL.md`: step 2 "Review" already asks the user a reviewer's Question
  block and runs the review again with the answer; step 3 "Decide the verdict" already makes required work not
  checked a `COMMENT`; step 4 "Report" has the `Requirements checked:` line.
- `plugins/core/skills/review-change/completion-evidence.md` "Where it ran" and `passed` (sent to the
  reviewer, which step 6 tells it to follow): already say how `user-run` and other-environment evidence
  count, that a statement with no output is not evidence, and that a secret is shown as `<redacted>`. No change.
- Same rule elsewhere: the "Before a step that runs code" Rules bullet in plan-change, implement-change and
  verify-change (`ai-workspace/context/change-maps.md` "Steps that cannot run here"). Its record sentence
  ("Record the choice in the plan's `## Decisions`") cannot apply here: review-change writes no file.

## Steps
- [x] 1. Add the tests in "Existing behaviour to protect" to tests/review-change-skill.sh. Verify: it passes.
- [x] 2. Add the scenario tests R1-R4 to tests/review-change-skill.sh. Verify: each fails for the reason stated.
- [x] 3. The rule and the record — reviewer.md: "## Review" step 2, "## Return exactly this"
   `Requirements checked:`; SKILL.md: step 4 "Report" `Requirements checked:`.
   Depends on: 2
   Verify: R1-R4; tests/review-change-skill.sh, tests/library-layout.sh, tests/shared-rules.sh,
   tests/lifecycle-flow.sh pass
   Rollback: revert the two files

## Stop and re-plan if
- A `completion-evidence.md` copy, a shared Rules bullet, a frontmatter or review-change's verdict must change.
- The rule cannot be said in reviewer.md without contradicting "Write no file" or the Question block rule.
- #8 lands on main touching a line this plan changes.

## Result (2026-11-23)
- R1-R4 each failed first for the stated reason, then passed; the three protect checks passed before and after.
- `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh`, here: exit 0, `✔ Validation passed`, 13 of 13 tests PASS.
- Hand run by the author in two scratch repos whose `bun test` cannot run here: the new step 2 gives a Question
  block with the options (the environment one only where `environments.md` names a non-production one), "stop"
  gives Not checked `required`, pasted output is recorded `user-run`. Not run with a reviewer subagent.
- Context: `ai-workspace/context/change-maps.md` "Steps that cannot run here" now lists reviewer.md.

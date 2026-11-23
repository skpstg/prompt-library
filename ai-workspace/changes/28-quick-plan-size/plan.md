# plan-change: a quick size for small fixes (#28)
Status: approved on 2026-11-23
Revised on 2026-11-23: a failing quick criterion is recommended as full and asked, not switched silently (Q627).
Mode: feature
Size: full

Issue: https://github.com/skpstg/prompt-library/issues/28

## Problem
Pilot feedback (#28): a developer stopped `plan-change` part-way through a small bug fix because
planning took longer than the fix. Modes change what the plan contains, not how much process it
takes: every change runs three user gates (step 4 stories and tests, step 5 direction, step 7 plan
approval) and fills every template section. The mode is one easy-to-miss confirmation in step 1.

## Done when
- plan-change proposes a size, `quick` or `full`, with its reason at the start, and the user can
  change it.
- `quick` produces one short plan with one approval. When a quick criterion fails (an unverified
  cause, an open decision or a spreading change), it says which, recommends `full` and asks.
- Every Rule holds in both sizes: never assume, ask, reproduce a bug before naming a cause, list the
  behaviour to protect, failing and regression tests first, the user's approval.
- implement-change, review-change, verify-change and README stay consistent with a quick plan.
- Every test below passes and `bash .github/scripts/check.sh` ends with `✔ Validation passed`.
- Two manual plan-change runs in scratch repos outside the repo: a one-file bug ends with one
  approval; a bug that turns out to span three files switches to `full` and says so.

## Out of scope
- The ai-dlc pack; skills other than plan-change, implement-change and README wording.
- Paid behavioural evals.
- Creating `ai-workspace/context/` (another change owns it).

## User stories and tests
Approved on 2026-11-23 (user, via Herdwright Q594–Q598)

Each scenario is one test, a bash script in `tests/` that asserts the wording, as the repo does today.

### Story: choose the size up front
As a developer planning a change, I am told the proposed size and why before planning starts, so
that a small fix does not run the full process.

Scenario: sizes exist
  Given plan-change
  When tests/plan-change-skill.sh runs
  Then the skill has a `## Sizes` section naming `quick` and `full`
  Test: tests/plan-change-skill.sh. Fails today because there is no size.

Scenario: proposed with its reason, user can change it
  Given step 1 of plan-change
  When tests/plan-change-skill.sh runs
  Then step 1 proposes the mode and the size with the reason and asks the user to confirm or change them
  Test: tests/plan-change-skill.sh. Fails today because step 1 asks only for the mode.

Scenario: quick criteria
  Given the Sizes section
  When tests/plan-change-skill.sh runs
  Then quick is proposed only when the change touches one or two files, has no open product or
  design decision and needs no new dependency
  Test: tests/plan-change-skill.sh. Fails today because there is no size.

### Story: quick is one plan, one approval
As a developer on a small fix, I approve the behaviour to protect, the tests and the approach in one
ask, so that planning takes about as long as the fix deserves.

Scenario: one approval
  Given the quick path
  When tests/plan-change-skill.sh runs
  Then quick asks once to approve the behaviour split, the stories and tests (listed first) and the
  approach together, and still asks about the approach when there is one option
  Test: tests/plan-change-skill.sh. Fails today because there is no quick path.

Scenario: recommend full when a criterion fails
  Given the quick path
  When tests/plan-change-skill.sh runs
  Then, at the start or during the investigation, when the root cause is not verified, a decision is
  open, or the change spreads (more than two files or a new dependency), it tells the user which
  criterion fails, recommends full and asks; the user decides
  Test: tests/plan-change-skill.sh. Fails today because there is no quick path.

Scenario: safeguards hold
  Given the Sizes section
  When tests/plan-change-skill.sh runs
  Then it says quick drops sections and gates, never a Rule, and a bug is reproduced before its
  cause is named in both sizes
  Test: tests/plan-change-skill.sh. Fails today because there is no size.

### Story: a quick plan is readable by every skill
As a developer, a quick plan has the sections the other skills read, so that implement, verify and
review work the same on it.

Scenario: template size line and quick sections
  Given plan-template.md
  When tests/plan-change-skill.sh runs
  Then it has `Size: quick | full` and names the sections a quick plan keeps, including Existing
  behaviour to protect
  Test: tests/plan-change-skill.sh. Fails today because the template has no size.

Scenario: implement-change's own plan is quick
  Given implement-change's no-plan path
  When tests/implement-change-skill.sh runs
  Then the plan it writes starts with `Size: quick`
  Test: tests/implement-change-skill.sh. Fails today because it writes no size.

Scenario: README names the size
  Given README.md's core row
  When tests/library-layout.sh runs
  Then it says plan-change proposes a quick or full size
  Test: tests/library-layout.sh. Fails today because README does not mention sizes.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Never assume; ask even with one option | tests/plan-change-skill.sh | — |
| Five modes; user confirms the mode | tests/plan-change-skill.sh | — |
| Stories and tests before the direction step (full) | tests/plan-change-skill.sh | — |
| Full template sections and tables | tests/plan-change-skill.sh | — |
| Stops at the approved plan; no implement, no commit | tests/plan-change-skill.sh | — |
| Shared Rules block identical in all five skills | tests/shared-rules.sh, tests/library-layout.sh | — |
| Self-contained, no hooks or workflows | tests/library-layout.sh | — |
| No counting of approval rounds | tests/lifecycle-flow.sh | — |
| implement-change's no-plan path asks and records the plan | tests/lifecycle-flow.sh, tests/implement-change-skill.sh | — |
| A bug is reproduced before naming a cause ("A symptom is not a cause") | no test | tests/plan-change-skill.sh |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| tests/plan-change-skill.sh | "Do not discuss code changes until the user approves" | Still present; scoped so quick shows the tests first and approves them with the approach |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| When to propose quick | Issue's criteria; looser | One or two files, no open product or design decision, no new dependency; switch to full on unverified cause, open decision or spreading change | User: "yes" (Q594) |
| Approvals in quick | One; two (tests, then approach) | One approval covering the behaviour split, stories and tests (listed first, by behaviour) and the approach; approach still asked with one option; "Do not discuss code changes until…" applies to full | User: "one approval." (Q595) |
| Quick plan sections | Issue's list; implement-change's no-plan set | implement-change's no-plan set plus a short Context (code involved, every other place the same rule lives); drops the three Context tables and Risks and rollback | User: "yes" (Q596) |
| How to prove the behaviour | Paid eval; shell tests plus manual runs | Shell wording tests failing first, plus two manual plan-change runs in scratch repos outside the repo; no paid eval | User: "as recommended" (Q597) |
| A user keeps quick when a criterion fails | Recommend full and ask; always switch; user's choice silently wins | Say which criterion fails, recommend full and ask; the user decides | QA: fixture 2 kept quick silently. User: "recommended" (Q627) |
| implement-change | Unchanged; writes `Size: quick` | Its no-plan plan writes `Size: quick`; review-change and verify-change unchanged | User: "yes" (Q598) |

## Context
- `plugins/core/skills/plan-change/SKILL.md`: Modes, Rules ("Tests come first"), Steps 1–7 — the size
  and quick path go here.
- `plugins/core/skills/plan-change/plan-template.md` — Size line and quick sections note.
- `plugins/core/skills/implement-change/SKILL.md`: Before starting step 1 (no-plan path) — already
  writes the quick section set without Context; add `Size: quick`.
- `README.md`: core row describing plan-change.
- review-change and verify-change read Done when, User stories and tests, Steps and Decisions, which
  a quick plan keeps: no change.
- `tests/lifecycle-flow.sh` forbids "a round", "2 rounds", "feedback round" in skills: say "one approval".
- `tests/shared-rules.sh`: the Rules block must stay identical in all five skills, so the scoped
  tests-first line goes outside the shared Rules block or in plan-change's own Rules lines only.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `has`, `before` helpers | tests/plan-change-skill.sh | New wording tests |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| `## Sizes` table | plan-change/SKILL.md, after `## Modes` | Sits beside the mode it complements |

### Types to extend
None.

## Steps
- [ ] 1. Add the test in "Existing behaviour to protect" (reproduce before cause). Verify: it passes.
- [ ] 2. Add the scenario tests. Verify: each fails for the reason stated.
- [ ] 3. Sizes table, step 1 proposal, quick path, switch to full, scoped tests-first line — plan-change/SKILL.md.
   Depends on: 2
   Verify: plan-change size tests pass; shared-rules and lifecycle-flow pass
   Rollback: revert the file
- [ ] 4. Size line and quick sections note — plan-change/plan-template.md.
   Depends on: 2
   Verify: template test passes
   Rollback: revert the file
- [ ] 5. `Size: quick` in the no-plan path — implement-change/SKILL.md.
   Depends on: 2
   Verify: tests/implement-change-skill.sh and tests/shared-rules.sh pass
   Rollback: revert the file
- [ ] 6. Core row mentions the size — README.md.
   Depends on: 2
   Verify: tests/library-layout.sh passes
   Rollback: revert the file
- [ ] 7. Run `bash .github/scripts/check.sh` and the two manual runs. Verify: all pass.

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| Quick path read as skipping a safeguard | medium | high | Sizes section states quick drops sections and gates, never a Rule; tested | Revert the change |
| implement-change and plan-change describe different quick plans | low | medium | Both name the same section set; tested | Revert the change |

## Stop and re-plan if
- Keeping the shared Rules block identical needs a Rules change in every skill.
- A safeguard cannot be kept in one approval.

## Facts for maintain-context
`ai-workspace/context/` does not exist yet; record these when it does.
- `tests/lifecycle-flow.sh` forbids "a round", "2 rounds", "feedback round" in every skill: approval wording says "one approval".
- implement-change's no-plan `plan.md` is a quick plan (`Size: quick`); code rule 8 reads the plan's Context.
- Only shell wording tests run in CI; behavioural evals were removed in c3edba7.

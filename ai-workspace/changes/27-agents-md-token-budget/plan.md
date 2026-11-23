# maintain-context keeps AGENTS.md under a token budget (#27)
Status: approved on 2026-11-23
Mode: feature
Base commit: 88138c7f

## Problem
`maintain-context` is meant to keep `AGENTS.md` slim, but the file grows with every change
([issue #27](https://github.com/skpstg/prompt-library/issues/27): one repo's file is 72 lines but about 3,500 tokens,
all loaded into every session). Root cause, at 88138c7:
1. Size is measured in lines. `SKILL.md` step 5 ("keep it under 200 lines"), step 6 ("Confirm `AGENTS.md` is under
   200 lines"), Known failure modes, and `agents-md.md` intro and "## Size" all count lines. Paragraph-long lines pass.
2. Step 5 says "update the quick facts the change altered" and nothing forbids history, so each change appends its
   story (versions, "verified on", branch names, per-ticket notes, decisions).

## Done when
- Every test below failed first for its stated reason and now passes; every protect test passes.
- `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes.
- A manual run of the edited skill on a scratch repo whose `AGENTS.md` is over budget and holds history reports the
  estimate, proposes moves with targets, asks before moving or deleting, and never moves a required rule.

## Out of scope
- `instructions/base/general.md` fitting the budget (#26).
- The shared Rules block, the skill description, "What is worth writing", "## Harness files", "## Path blocking".
- Step numbering (plan-change and verify-change say "follow only its steps 1-4 and 6").
- Paid behavioural evals.

## User stories and tests
Approved on 2026-11-23

All tests are grep checks in `tests/maintain-context-skill.sh` (SKILL = `SKILL.md`, GUIDE = `agents-md.md`) unless
named. The budget is one variable at the top of the test.

### Story: AGENTS.md is measured in tokens
As a developer, I get an `AGENTS.md` measured against a token budget, so that long lines cannot hide its size.

Scenario: T1 no line-count rule, no tool in the size reason
  Given the skill
  Then neither SKILL nor GUIDE says "200 lines", and GUIDE does not say "Claude Code's documentation says"
  Fails today because both say "200 lines" and GUIDE cites Claude Code.

Scenario: T2 the budget lives in one place
  Then GUIDE "Size" says under 2,000 tokens, estimated as "characters / 4"; "2,000" appears once in GUIDE and never
  in SKILL; SKILL steps 5 and 6 say "the token budget"
  Fails today because no token wording exists.

Scenario: T3 the check reports the estimate
  Then SKILL step 6 confirms the token budget, reports the estimate, and that the file holds no history
  Fails today because step 6 counts lines.

### Story: AGENTS.md holds only every-session facts
As a developer, I get an `AGENTS.md` with no history, so that every session loads only what it needs.

Scenario: T4 leave-out list
  Then GUIDE says history and dates, per-change notes, version or install narratives, branch names, decision records
  and evidence never go in, and where they go
  Fails today because the leave-out list omits them.

Scenario: T5 change only for an every-session fact
  Then SKILL step 5 says change `AGENTS.md` only when an every-session fact changed, and never add history
  Fails today because step 5 says "update the quick facts the change altered".

Scenario: T6 slim safely
  Given an `AGENTS.md` over budget
  Then the skill shows the user what it will move and where before moving, leaves a one-line pointer, never moves a
  required rule, and deletes nothing without approval
  Fails today because "Size" only says move detail and delete contradicted statements.

Scenario: T7 known failure mode
  Then SKILL Known failure modes names the token budget and the changelog
  Fails today because it names 200 lines.

Scenario: T8 change map
  Then `ai-workspace/context/change-maps.md` has an "AGENTS.md token budget" entry
  Fails today because it is absent.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Four required rules in GUIDE, exact words | `tests/maintain-context-skill.sh`, `tests/shared-rules.sh` | — |
| Create AGENTS.md when missing; `@AGENTS.md`; "directly only when no" | `tests/maintain-context-skill.sh` | — |
| "Move detail" into context docs | `tests/maintain-context-skill.sh` | — |
| Instructions concrete enough to verify | `tests/maintain-context-skill.sh` | — |
| Verify facts, one fact one home, newcomer test, never a line number | `tests/maintain-context-skill.sh` | — |
| Path blocking approved first; never lockfiles or `ai-workspace/local/` | `tests/maintain-context-skill.sh` | — |
| Shared Rules block identical; Do not commit | `tests/library-layout.sh`, `tests/shared-rules.sh` | — |
| Step 6 is still the Check step | no test | SKILL contains `6. **Check.**` |
| This repo's AGENTS.md under budget | `tests/context-docs.sh` | — |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/maintain-context-skill.sh` | SKILL has "under 200 lines" | SKILL has "the token budget" (T2) |
| `tests/context-docs.sh` | this repo's AGENTS.md under 1000 tokens | under 2000 tokens |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Measure | lines; tokens (chars / 4) | tokens, characters / 4 | User: "yes". Same measure as `tests/context-docs.sh`. |
| Budget | 1,000; 2,000; ~3,000 | 2,000 tokens, for every repo including this one | User: "I think 2000 tokens is a good limit."; "yes to both" (also `tests/context-docs.sh`). |
| Over-budget or history-laden file | auto-move; list and ask | list each block with its target, show the user, move on approval with a one-line pointer; decision records → `ai-workspace/context/decisions/`; per-change notes → the change folder; homeless history deleted only on approval | User: "yes". |
| Rules vs budget | (a) budget covers whole file, never move a rule; (b) exempt rules; (c) larger budget | (a): if rules alone exceed, report the estimate and say so | User: "I agree with your view." `general.md` slimming is #26. |
| Size reason in GUIDE intro | (a) keep Claude Code citation; (b) drop it | (b), reason without naming a tool | User: "maintain-context is supposed to be agent, tech-stack, system agnostic." |
| Proof | wording tests + manual run; paid eval | wording tests failing first + one manual run | User: "yes." |

## Context
The budget has two homes: GUIDE "## Size" (for any repo) and `tests/context-docs.sh` (this repo's own `AGENTS.md`).
Recorded in `ai-workspace/context/change-maps.md`.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `has` / `fail` | `tests/maintain-context-skill.sh` | new checks |
| tokens = `wc -c` / 4 | `tests/context-docs.sh` | same estimate in GUIDE |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| Wording checks | `tests/maintain-context-skill.sh` | the skill's test |

### Types to extend
None.

## Steps
- [x] 1. Add the protect test (`6. **Check.**`). Verify: passes.
- [x] 2. Add T1–T8 and update the "under 200 lines" check. Verify: each fails for its stated reason.
- [x] 3. Edit GUIDE intro, "What goes in", "Size" — `agents-md.md`. Depends on: 2. Verify: T1, T2, T4, T6.
   Rollback: revert the file.
- [x] 4. Edit SKILL steps 5, 6, Known failure modes — `SKILL.md`. Depends on: 3. Verify: T1–T7.
   Rollback: revert the file.
- [x] 5. Change-map entry; `tests/context-docs.sh` to 2000. Verify: T8, `tests/context-docs.sh`.
- [x] 6. `check.sh`; manual run on a scratch repo. Verify: all pass; run as in "Done when".

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| A repo carrying `general.md` (~2,285 tokens) is always over budget | high | low | never move a rule; report the estimate (Decision "Rules vs budget"); #26 | revert the commit |

## Stop and re-plan if
- The wording needs a change to the shared Rules block, `general.md`, another skill, or step numbering.
- A required behaviour can only be stated by weakening an existing rule.

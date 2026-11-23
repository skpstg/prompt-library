# Onboard prompt-library itself to AI-DLC
Status: approved on 2026-11-23
Mode: docs
Base commit: c3edba7

## Problem
prompt-library ships the five core lifecycle skills but does not use them on itself. It has
`ai-workspace/changes/` and no `ai-workspace/context/`, so `plan-change` and `verify-change` have no
context to start from (`plugins/core/skills/plan-change/SKILL.md` "Before starting";
`plugins/core/skills/verify-change/SKILL.md` reads `ai-workspace/context/README.md`). This change runs
the repo's own `plugins/core/skills/maintain-context/SKILL.md` on the repo.

## Done when
- `ai-workspace/context/README.md` exists in the shape of `plugins/core/skills/maintain-context/structure.md`.
- `ai-workspace/context/change-maps.md` has one entry per rule that lives in more than one place, each
  with a Find-all command that finds every place and the test that checks it (or "no test").
- `AGENTS.md` keeps directives 1-9 word for word, gains the two missing required rules and a pointer to
  `ai-workspace/context/README.md`, and stays under 1,000 tokens (characters / 4).
- `tests/context-docs.sh` and every other `tests/*.sh` print `PASS` under
  `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh`.

## Out of scope
- `instructions/base/general.md`, any skill text under `plugins/`, `.github/`, existing tests.
- The four existing change folders: left untouched.
- `CLAUDE.md` (the repo has none, so none is created) and path-blocking settings (the deny list from
  the evidence is empty).

## User stories and tests
Approved on 2026-11-23

### Story: verified context for prompt-library changes
As an engineer changing prompt-library, I start from `ai-workspace/context/`, so that I find where
each shared rule lives and which test checks it.

Scenario: index exists and AGENTS.md points to it
  Given the repo
  When an agent session starts
  Then `AGENTS.md` names `ai-workspace/context/README.md`, and that file exists
  Test: `tests/context-docs.sh`. Fails today because neither exists.

Scenario: every path and link resolves
  Given the context docs
  When each relative link and backticked repo path is checked
  Then each one exists
  Test: `tests/context-docs.sh`. Fails today because `ai-workspace/context/` does not exist.

Scenario: index is complete
  Given the files under `ai-workspace/context/`
  When the README is read
  Then it names every one of them
  Test: `tests/context-docs.sh`. Fails today because `ai-workspace/context/` does not exist.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| `AGENTS.md` holds "Minimal responses" and "Human-readable artifacts" | `tests/shared-rules.sh` | none needed |
| `AGENTS.md` keeps the nine core directives word for word | no test | `tests/context-docs.sh`: each directive line of today's `AGENTS.md` is present |
| `AGENTS.md` stays under 1,000 tokens | no test | `tests/context-docs.sh`: characters / 4 < 1000 |
| Skills, shared copies and README facts | `tests/library-layout.sh`, `tests/shared-rules.sh`, `tests/lifecycle-flow.sh`, `tests/*-skill.sh` | none needed |

### Existing tests to update
None.

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| What goes into AGENTS.md | (a) keep 1-9, add the two missing required rules and a pointer; (b) pointer only; (c) pointer and check command | (a) | the user, 2026-11-23 |
| Existing change folders | (a) leave untouched; (b) set to done | (a) | the user, 2026-11-23 |
| Regression test | (a) commit `tests/context-docs.sh`; (b) uncommitted script | (a) | the user, 2026-11-23 |
| This change's folder | (a) `ai-workspace/changes/ai-dlc-onboarding/`; (b) another slug | (a) | the user, 2026-11-23 |

## Context
Change-map leads are verified in `ai-workspace/context/change-maps.md`.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `fail` and `set -euo pipefail` style | `tests/shared-rules.sh` | `tests/context-docs.sh` |
| runs every `tests/*.sh` | `.github/scripts/check.sh` | runs the new test with no runner change |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| context docs | `ai-workspace/context/` | `maintain-context/structure.md` |
| regression test | `tests/context-docs.sh` | the repo's test layout |

### Types to extend
None.

## Steps
- [x] 1. Add `tests/context-docs.sh`. Verify: directive and token checks pass; it fails at the missing README.
- [x] 2. Write `ai-workspace/context/README.md` and `change-maps.md` from verified facts.
   Verify: `tests/context-docs.sh` passes; every Find-all command finds every listed place.
   Rollback: delete `ai-workspace/context/`.
- [x] 3. Add the two required rules and the pointer to `AGENTS.md`.
   Verify: `git diff` shows only added lines; `tests/context-docs.sh` and `tests/shared-rules.sh` pass.
   Rollback: `git checkout main -- AGENTS.md`.
- [x] 4. Run `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh`. Verify: every test prints `PASS`.

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| A context fact goes stale | medium | medium | path + symbol citations; Find-all commands; `tests/context-docs.sh` checks paths | fix or delete the sentence |
| An AGENTS.md edit changes a directive | low | high | `tests/context-docs.sh` pins each directive line | `git checkout main -- AGENTS.md` |

## Stop and re-plan if
- A context doc needs a fact the code does not show.
- A change-map entry needs a skill or `general.md` edit to be true.

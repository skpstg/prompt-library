# Keep everything the skills write under ai-workspace/
Status: approved on 2026-10-22
Type: feature

## Problem
The skills write context docs to `docs/` and plans to `plans/<slug>.md`. `docs/` can collide with
docs that other tools generate, and one plan file has no room for the verifier's and the reviewer's
feedback from each round (the user, 2026-10-22).

## Done when
Every script in `tests/` prints `PASS` and `claude plugin validate .` passes. No skill, workflow or
hook names `docs/` or `plans/` as a place it writes.

## Out of scope
- Moving docs that a repo already has under `docs/` or `plans/`.
- Copilot evals (decided: later).

## User stories and tests
Approved on 2026-10-22 (the user decided the layout and folder naming in chat)

### Story: one home for AI context and change artifacts
As an engineer, I find everything the skills wrote under `ai-workspace/`, so that it never mixes
with docs other tools generate.

Scenario: context docs
  Given a repo
  When map-codebase or update-codebase-docs writes docs
  Then they are under `ai-workspace/context/`
  Test: `tests/codebase-docs-skills.sh`. Fails today because the skills name `docs/`.

### Story: one folder per change, however long it takes
As an engineer, each change keeps one folder with its plan, test plan, each round's verification
and review, and the delivery log, so that work over several days stays together.

Scenario: folder name
  Given a change with or without a ticket ID
  When plan-change creates its folder
  Then it is `ai-workspace/changes/<TICKET>-<slug>/` or `ai-workspace/changes/<slug>/`, with no date
  Test: `tests/library-layout.sh` (`_shared/workspace.md`). Fails today because it does not exist.

Scenario: rounds
  Given a change folder
  When verify-change or review-change runs again
  Then its output goes to `round-<N>/verification.md` or `round-<N>/review.md`
  Test: `tests/verify-change-skill.sh`, `tests/review-change-skill.sh`. Fail today because results
  go into the test plan and reviews only to the chat.

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/*-skill.sh`, `tests/codebase-docs-skills.sh` | `plans/<slug>.md`, `docs/...` paths | The `ai-workspace/` paths |
| `tests/review-change-skill.sh` | "Do not write a file" | Writes only `round-<N>/review.md` |
| `tests/deliver-change-skill.sh` | `## Delivery log` in the plan | `delivery-log.md` |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Root folder name | `.agents/`, `ai-workspace/` | `ai-workspace/` | The user's choice |
| Change folder name | `<date>-<slug>`, `<slug>`, `<TICKET>-<slug>` | `<TICKET>-<slug>`, else `<slug>` | The user: a date would create a new folder per day of work |
| Where the layout rule lives | each skill, `_shared/` | `_shared/workspace.md` | Five skills need it; the user rejected duplication |
| Ticket ID | from the branch, ask | Ask, offering one found in the branch name | Skills never assume |
| Round number | per kind, shared | Newest `round-N/`, or the next one if it already holds the file | Keeps one round's verification and review together |
| Reviews | chat only, chat and file | Chat, plus `round-<N>/review.md` when the change has a folder | The user asked for reviewer feedback per round |

## Context
Paths are named in: every core skill's `SKILL.md`, `map-codebase/structure.md`,
`plan-change/plan-template.md`, `verify-change/test-plan-template.md`,
`workflows/deliver-change-bg.js`, `hooks/hooks.json`, `instructions/base/general.md`, `README.md`.

## Steps
1. Update the tests to the new paths. Verify: they fail.
2. Add `_shared/workspace.md` and change every path. Verify: every test passes.

## Risks and rollback
A repo that already has `docs/` from map-codebase is not migrated. Revert the commit to undo.

## Stop and re-plan if
A skill needs a path the layout does not have.

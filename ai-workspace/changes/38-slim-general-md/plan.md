# Slim general.md under its token budget without dropping a rule (#38)
Status: approved on 2026-11-23
Mode: refactor
Size: full
Base commit: 1dd4f0b

Issue: https://github.com/skpstg/prompt-library/issues/38 · Part of https://github.com/skpstg/prompt-library/issues/26

## Problem
`instructions/base/general.md` becomes a repo's `AGENTS.md` (README "Instructions — copy into your repo's `AGENTS.md`";
CONTRIBUTING "Rules every skill follows go in `instructions/base/general.md`, which becomes a repo's `AGENTS.md`").
AGENTS.md must stay under 2,000 tokens (user, 2026-11-23), estimated as characters / 4 (the measure in
`tests/context-docs.sh`). At 1dd4f0b general.md is 9,141 characters ≈ 2,285 tokens: over budget alone, before any repo
facts. Cause (read at 1dd4f0b): repetition (commit/push/PR approval in §1 and §4; decision rationale in §1 and §8),
explanation, an example, a stale cross-reference (§6 "reversibility tiering as §1": §1 has no tiers since c3edba7) and a
§9 table its bullets repeat.

## Target evidence
Measured 2026-11-23 (`wc -c`, tokens ≈ characters / 4):
| File | Characters | ≈ Tokens | What it is |
|---|---|---|---|
| prompt-library `instructions/base/general.md` | 9,141 | 2,285 | today's shipped rules |
| prompt-library `AGENTS.md` | 1,798 | 450 | directives + 2 required rules + pointer |
| a frontend repo `AGENTS.md` | 2,244 | 561 | a repo's own facts |
| another frontend repo `CLAUDE.md` | 4,165 | 1,041 | a repo's own facts |
Under 1,400 leaves ≥ 600 tokens for repo facts (fits the 561 example).

## Done when
- `instructions/base/general.md` is under 1,400 tokens (5,600 characters, characters / 4).
- Every rule R01–R55 stays in general.md with the same force; every reason W1–W6 stays with the same meaning.
- `tests/general-md.sh`, `tests/shared-rules.sh`, `tests/library-layout.sh` and `tests/context-docs.sh` pass, and
  `bash .github/scripts/check.sh` ends with `✔ Validation passed`.

## Out of scope
The skills (`plugins/core/skills/`) and their shared Rules block, maintain-context's `agents-md.md`,
`tests/context-docs.sh` (#27 changes them), this repo's `AGENTS.md`, README.md, the `ai-dlc` pack, skill sizes and
descriptions (rest of #26), repos that already copied the old general.md.

## User stories and tests
Approved on 2026-11-23 (user, Q641–Q644)

### Story: general.md fits a repo's AGENTS.md budget
As a team member copying general.md into a repo's AGENTS.md, I keep every rule and still have room for the repo's own
facts under 2,000 tokens, so that the always-loaded context stays slim.

Scenario: size
  Given today's general.md
  When `tests/general-md.sh` measures it
  Then it is under 1,400 tokens (characters / 4)
  Test: `tests/general-md.sh`. Fails today because 9,141 / 4 ≈ 2,285.

Scenario: no stale cross-reference
  Given §6's artifact rule
  When `tests/general-md.sh` reads general.md
  Then it does not contain `reversibility tiering` (§1 has no tiers since c3edba7)
  Test: `tests/general-md.sh`. Fails today because §6 has it.

Scenario: CONTRIBUTING documents the budget
  Given CONTRIBUTING "Where things go"
  When `tests/library-layout.sh` reads it
  Then it names `tests/general-md.sh`
  Test: `tests/library-layout.sh`. Fails today because CONTRIBUTING does not name it.

### Reasons to keep (Q642: shorten allowed, drop never)
| # | Today's wording (1dd4f0b) | Rule it explains |
|---|---|---|
| W1 | "varied answers would make the codebase inconsistent" | §1 don't ask what plan/convention settles (R06) |
| W2 | "so any one decision stays cheap to undo" | §5 atomic diffs (R40) |
| W3 | "so it never mixes with docs other tools generate" | §9 everything under `ai-workspace/` (R52) |
| W4 | "so a change keeps one folder however many days it takes" | §9 no date in the name (R53) |
| W5 | "Stale docs are a defect to fix, not a follow-up task to defer" | §8 fix docs in the same change (R49) |
| W6 | "a new test passing while an old one breaks is not done" | §4 new test AND existing suite (R35) |
Not pinned by a test (the short clause's wording is the build's); step 8 checks each row present with the same meaning.

### Rule inventory — every rule in today's general.md, and the phrase that pins it
All phrases present at 1dd4f0b (checked 2026-11-23). "pinned" = already checked by an existing test, not repeated
in the new one. Every row stays in general.md (Q642).
| # | § | Rule | Phrase(s) the new test pins (case-insensitive) |
|---|---|---|---|
| R01 | intro | Project's own instructions may explicitly override these | `explicitly override` |
| R02 | 1 | Never assume — If unsure, ask… (required rule) | pinned (`shared-rules.sh`) |
| R03 | 1 | Every decision rests on evidence, however small | `no matter how small` |
| R04 | 1 | Evidence trust order; verify comments | `highest trust first`, `verify before trusting` |
| R05 | 1 | Missing or conflicting evidence → halt and ask | `missing or conflicting` |
| R06 | 1 | Plan/convention-settled → proceed, name the source, don't ask (+W1) | `name the plan line or file you followed` (+ pinned `the approved plan or an existing codebase convention`) |
| R07 | 1 | If it also fits the ask list or unclear → ask | `or you cannot tell, ask` |
| R08 | 1 | Everything else: ask even with one option | pinned (`even when there is only one option`) |
| R09 | 1 | List every option, mark recommendation, say why | `mark the one you recommend` (+ pinned `list every option you found`) |
| R10 | 1 | Ask: requirements, scope, acceptance criteria | pinned |
| R11 | 1 | Ask: which behaviour changes / must stay | `which behaviour changes and which must stay` |
| R12 | 1 | Ask: approach when several viable | `which approach, when more than one is viable` |
| R13 | 1 | Ask: schema/API/contract changes | `anything others rely on` (+ pinned `schema/API/contract changes`) |
| R14 | 1 | Ask: dependency, deletion, shared/external/production state; plan decides only if it names it | pinned (`names the specific deletion, dependency or state change`) |
| R15 | 1 | Ask: anything else unsettled | `anything neither the approved plan nor an existing codebase convention settles` |
| R16 | 1 | Outward actions always asked; plan approval never covers | pinned (`leaves this session`, `Plan approval never covers`) |
| R17 | 1 | Only verified facts | pinned (`Only write facts you verified in this session`) |
| R18 | 1+4 | User reviews the actual diff; approval doesn't carry forward (edit a) | `actual diff`, `does not carry forward` |
| R19 | 1 | Names, comments, docs are leads, not evidence | `not evidence` |
| R20 | 1 | Cite path + symbol, never a line number | `never a line number` (+ pinned `Cite the evidence: file path plus function`) |
| R21 | 1 | A "why" needs a source; never infer intent | `infer intent` (+ pinned `needs a source`) |
| R22 | 1 | Subagent returns a Question block; starter asks | `cannot reach the user` (+ pinned `Question block`) |
| R23 | 1+8 | Rationale in chat before acting, recorded in commit body / PR (edit b) | `before acting`, `commit message body`, `PR description` |
| R24 | 2 | Understand workflow, intent, code before changing | `before changing anything` |
| R25 | 2 | Re-check current state | `re-check current state` |
| R26 | 3 | Subagents only where the harness has one; main agent does it and says so | `says so` (+ pinned `only where the harness has one`, `main agent`) |
| R27 | 3 | Scale the team to the task | `scale` |
| R28 | 3 | Architect/Planner for non-trivial work | `architect/planner` |
| R29 | 3 | One developer per unit of work | `per unit of work` |
| R30 | 3 | Reviewer is not the author; self-review "not independent" | `not independent` |
| R31 | 3 | QA verifies against acceptance criteria | `acceptance criteria` |
| R32 | 3 | Brief: task, constraints, criteria, what not to touch; a one-liner is not a brief | `what not to touch`, `not a brief` |
| R33 | 3 | Standing up a multi-agent team: exception to ask-first, state why | `multi-agent team` |
| R34 | 4 | Test-first, failing for the right reason, shown in terminal | `test-first`, `for the right reason`, `terminal output` |
| R35 | 4 | New test and existing suite pass (+W6) | `existing suite` |
| R36 | 4 | Nothing can verify → say so; never assert unchecked success | `if nothing can verify the change`, `never assert success` |
| R37 | 4 | No silently reduced scope | `reduced scope` |
| R38 | 4 | Stuck with no new information → stop and report | `no new information` |
| R39 | 5 | Do only what was asked; surface the rest | `do only what was asked`, `surface` |
| R40 | 5 | Small, atomic, single-purpose diffs (+W2) | `atomic` |
| R41 | 5 | KISS/YAGNI/DRY, minimum code | `KISS/YAGNI/DRY` |
| R42 | 6 | Minimal responses (required rule) | pinned |
| R43 | 6 | Human-readable artifacts (required rule) | pinned |
| R44 | 6 | Non-trivial plan as scannable interactive HTML artifact, unless a skill says chat | `interactive HTML artifact`, `scannable` (+ pinned `unless a skill says to give it in the chat`) |
| R45 | 6 | Trivial answers stay in chat | `trivial answers` |
| R46 | 7 | Modular code | `write modular code` |
| R47 | 8 | Update context in same session (required rule) | pinned |
| R48 | 8 | maintain-context before any commit, even if nothing changes | `even when you expect nothing to change` (+ pinned `before any commit`, `maintain-context`) |
| R49 | 8 | Stale docs fixed in the same change (+W5) | `same change` |
| R50 | 8 | No new docs unless asked or a skill creates them | pinned (`unless the user asks for one or a skill creates it`) |
| R51 | 8 | Subagents report verified non-obvious context facts; record via maintain-context | `non-obvious facts` (+ pinned `ai-workspace/context/README.md`) |
| R52 | 9 | Skills write under `ai-workspace/`: context, changes/<change>/plan.md + addendum, local (gitignored) (+W3) | pinned (`ai-workspace/context/`, `ai-workspace/changes/<change>/`, `addendum-<N>.md`, `ai-workspace/local/`) + `gitignored` |
| R53 | 9 | `<TICKET>-<slug>` or `<slug>`, kebab-case, no date (+W4) | `kebab-case` (+ pinned `<TICKET>-<slug>`, `no date`) |
| R54 | 9 | Find by listing; ticket ID first, then slug; ask which | pinned (`ticket ID first`, `ask which`) |
| R55 | 9 | Create a folder only when a skill says to; ask for ticket ID, offer the branch's | `only when a skill says to`, `branch name` |

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Four required rules, exact words, in general.md and agents-md.md | `tests/shared-rules.sh` | — |
| Subagents optional; no "Team-of-Subagents Model"; general.md yields to skills (chat plan, created files) | `tests/shared-rules.sh` | — |
| Decision rule and ask list phrases; no `_shared`; names `ai-workspace/context/README.md` and maintain-context; workspace layout phrases | `tests/library-layout.sh` | — |
| Skills' shared Rules block identical; skills self-contained | `tests/library-layout.sh`, `tests/shared-rules.sh` (files untouched) | — |
| Every other rule in R01–R55 | no test | `tests/general-md.sh` "rule phrases": each unpinned phrase in the inventory present (case-insensitive) |
| Context docs index and paths resolve; change-maps §-references valid | `tests/context-docs.sh` | — |
| Six reasons W1–W6 | no test (wording may shorten) | none: checked row by row in step 6 |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/library-layout.sh` | CONTRIBUTING says `self-contained`, no `skills/_shared/` | also names `tests/general-md.sh` (added, nothing removed) |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Target size (Q641) | about 1,500 tokens (brief) / 1,400 tokens (proposed) | under 1,400 tokens (5,600 characters) | user: "agree with 1400"; leaves ≥ 600 tokens for repo facts (a measured repo's facts: 561) |
| Edits (Q642) | (a) merge §4 approval into §1, (b) merge §8 rationale into §1, (c) drop appended reasons, (d) drop "clean up unused packages" example, (e) drop stale "reversibility tiering" reference, (f) fold §9 table into a sentence | a, b, d, e, f; not c; no rule moves out | user: "I agree with you and I trust your judgement on this."; a model follows a rule better when it knows why, so reasons stay (shortened at most) |
| CONTRIBUTING line (Q643) | add a line / leave it | one line in "Where things go" naming `tests/general-md.sh` | user: "Sure." |
| README, mode, size (Q644) | change README / keep | README unchanged; mode refactor, size full | user: "Agree." |

## Context
- `instructions/base/general.md` — the file rewritten.
- `tests/context-docs.sh` — pattern for a one-concern test script and the characters / 4 measure (read only; #27 changes it).
- `tests/library-layout.sh`, `tests/shared-rules.sh` — `fail()` / `has()` helpers and existing pins to reuse in style.
- `.github/scripts/check.sh` — runs every `tests/*.sh`.
- `CONTRIBUTING.md` "Where things go" — the one new line.
- `ai-workspace/context/change-maps.md` — new entry "general.md token budget"; existing §1/§6/§8/§9 references stay valid.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `fail()` and characters / 4 measure | `tests/context-docs.sh` | size check in `tests/general-md.sh` |
| `has()` | `tests/library-layout.sh` | CONTRIBUTING check |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| size, phrase and stale-reference checks | `tests/general-md.sh` | one concern per script; `.github/scripts/check.sh` runs every `tests/*.sh` |

### Types to extend
None.

## Steps
- [x] 1. Add `tests/general-md.sh` with the unpinned rule phrases. Verify: passes on today's general.md.
- [x] 2. Add the size and stale-reference checks and the CONTRIBUTING check. Verify: each fails for the stated reason.
- [x] 3. Rewrite `instructions/base/general.md` per Q642. Depends on: 1, 2. Verify: `tests/general-md.sh`,
   `tests/shared-rules.sh`, `tests/library-layout.sh` (except CONTRIBUTING) pass. Rollback: revert general.md.
- [x] 4. Add the CONTRIBUTING "Where things go" line. Verify: `tests/library-layout.sh` passes. Rollback: revert the line.
- [x] 5. Run maintain-context: `ai-workspace/context/change-maps.md` entry "general.md token budget". Verify:
   `tests/context-docs.sh` passes.
- [x] 6. Self-review R01–R55 and W1–W6 row by row; run `bash .github/scripts/check.sh`. Verify: `✔ Validation passed`.

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| A rule loses force in shorter wording ("ask" becomes "consider") | medium | high | phrase test per rule; step 8 compares force row by row | revert general.md |
| Keeping W1–W6 overflows 1,400 (margin 22 characters in the draft) | medium | medium | one-clause reasons; terse wording elsewhere | Stop and re-plan (see below), never drop a reason |
| #27 also edits `change-maps.md` → merge conflict | high | low | separate entry; resolve on rebase, never force-push | re-apply the entry |
| Later rule additions overflow the budget | medium | low | the test fails CI, forcing a budget decision | — |

## Stop and re-plan if
- 1,400 can't be met while keeping every rule R01–R55 and every reason W1–W6 (HW:QUESTION with the overflow and options).
- A test outside `tests/general-md.sh` / `tests/library-layout.sh` needs changing, or a skill or `agents-md.md` must change.
- #27 lands on main first and changes a phrase general.md must match, or `change-maps.md` §-references would break.


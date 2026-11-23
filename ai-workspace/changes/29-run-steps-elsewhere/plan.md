# A path for steps that cannot run on the local machine (#29, core only)
Status: approved on 2026-11-23
Mode: feature
Size: full
Base commit: 02b7264218d411e615e88d5463502d4a224d62ea

## Problem
[Issue #29](https://github.com/skpstg/prompt-library/issues/29). Verified at 02b7264:

1. Three skills assume code runs where the agent runs and have no path when it cannot.
   - `plugins/core/skills/plan-change/SKILL.md` step 2 "Explore": "Reproduce it by running the code or an
     existing test where you can." "where you can" allows a silent skip.
   - `plugins/core/skills/implement-change/SKILL.md` "Before starting" step 4 and Steps 1, 2 and 6 run tests and
     checks; step 3 only covers "If how to run one is unclear, ask".
   - `plugins/core/skills/verify-change/SKILL.md` step 4 "Prepare" starts the app locally and says nothing for
     an app that cannot start.

   Pilot: a backend reproduction needed a runtime and a library missing on the developer's machine and had to
   run on a remote host; the developer had to step in.
2. verify-change reports a CLI, library, job or skill consumer `blocked` with a manual checklist ("Never run it
   here. Each makes the outcome `blocked`"), and `completion-evidence.md` (identical in implement-change,
   verify-change, review-change) says such a change "is `blocked`, not verified". It can never reach `passed`
   (the gap accepted in #16).
3. `plugins/core/skills/maintain-context/structure.md` has no home for "where things run"; the next change
   rediscovers it.

## Done when
- Every scenario test below failed first for its stated reason and now passes; every protect test passes;
  `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` ends with validation passed and every `tests/*.sh`
  printing PASS.
- The changed skills are followed by hand in scratch repos outside the repo, by someone other than the author:
  1. a repo whose test command cannot run locally: plan-change's reproduction and implement-change's checks
     say what is missing and offer the options; "the user runs it" records the commands and pasted output as
     user-run; "stop" gives an honest not verified / `blocked`; never a silent skip, never "verified".
  2. the same repo with an environment named in its `ai-workspace/context/`: the agent asks before running
     there, every time, and refuses production.
  3. a CLI-only change in verify-change: pasted matching output gives `passed`, labelled user-run; "it worked"
     with no output, or output that does not match, does not.
  4. a browser/API change: the local-address rule and the browser path are unchanged.
- README core row accurate.

## Out of scope
- `instructions/base/general.md` and both `code-rules.md` copies (#38 and PR #39 own them).
- The `ai-dlc` pack; paid agent runs as tests; a verify-change mode that runs CLI, library or job checks itself.
- The four shared Rules bullets ("Never assume" to "Keep responses minimal"): untouched.
- Loosening verify-change's local-address rule for the scenarios it runs itself.
- `review-change/SKILL.md` (it follows its `completion-evidence.md` copy). Release (#8) and pilot (#7).

## User stories and tests
Approved on 2026-11-23

Tests are grep assertions on the prompt text, the repo's convention. PLAN, IMPL, VERIFY are the three
`SKILL.md`; EVID is each `completion-evidence.md` copy; TEMPLATE is verify-change's `report-template.md`.

### Story: a step that cannot run here is never skipped silently
As a developer whose machine cannot run a reproduction, a test, a check or the app, I am told what is missing
and choose what happens, so that nothing is skipped or claimed without my knowing.

Scenario: N1 check first
  Given PLAN, IMPL and VERIFY
  When tests/shared-rules.sh runs
  Then each has the Rules bullet "Before a step that runs code ... check it can run here"
  Test: tests/shared-rules.sh. Fails today because no skill has the rule.

Scenario: N2 say what is missing and offer the options
  Given the same bullet
  When tests/shared-rules.sh runs
  Then each says "say what is missing", "pastes the output" and "or stop"
  Test: tests/shared-rules.sh. Fails today because no skill has the rule.

Scenario: N3 never a silent skip
  Given the same bullet and plan-change step 2
  When tests/shared-rules.sh and tests/plan-change-skill.sh run
  Then each has "never skip it silently", and plan-change no longer says "where you can"
  Test: tests/shared-rules.sh, tests/plan-change-skill.sh. Fails today because plan-change says "where you can".

Scenario: N4 another environment only when the repo's context names it
  Given the same bullet
  When tests/shared-rules.sh runs
  Then each names `ai-workspace/context/environments.md`, "ask every time" and "never production"
  Test: tests/shared-rules.sh. Fails today because no skill has the rule.

### Story: where it ran is recorded, and only what ran counts
As a reviewer of a change, I can see where each check ran, who ran it and with which commands, so that
evidence produced elsewhere is never mistaken for a local run and nothing unrun is called verified.

Scenario: N5 where it ran is recorded
  Given EVID, TEMPLATE and plan-change's plan-template.md
  When tests/shared-rules.sh, tests/verify-change-skill.sh and tests/plan-change-skill.sh run
  Then each EVID has a "**Where it ran:**" line with "exact commands" and `user-run`; TEMPLATE has a `Ran:`
  field; the plan template's Problem names where the reproduction ran
  Test: those three. Fails today because there is no such line or field.

Scenario: N6 nothing nobody ran is verified
  Given EVID
  When tests/shared-rules.sh runs
  Then each says "What nobody ran is not verified" and "A statement with no output is not evidence"
  Test: tests/shared-rules.sh. Fails today because it is not stated.

Scenario: N8 how user-run evidence counts
  Given EVID
  When tests/shared-rules.sh and tests/library-layout.sh run
  Then `passed` allows "recorded `user-run` or other-environment evidence", an unsupported consumer is `blocked`
  "until the user has run them", and the three copies are identical
  Test: tests/shared-rules.sh, tests/library-layout.sh. Fails today because the copies have no way out of `blocked`.

Scenario: N9 no secret and no full output in a file
  Given EVID and the Rules bullet
  When tests/shared-rules.sh runs
  Then pasted output shows secrets as `<redacted>`, and a file gets "a short result", "never the full output"
  Test: tests/shared-rules.sh. Fails today because it is not stated for pasted output.

Scenario: N13 review-change reads the same rule
  Given review-change's completion-evidence.md
  When tests/review-change-skill.sh runs
  Then it has the N8 text
  Test: tests/review-change-skill.sh. Fails today because the copy lacks it.

### Story: a change verify-change cannot run can still pass on what the user ran
As a developer changing a CLI, library, job or skill, I run the manual checklist and paste the output, so that
the change can reach `passed` on recorded evidence instead of staying `blocked`.

Scenario: N7 the checklist can be user-run
  Given VERIFY and TEMPLATE
  When tests/verify-change-skill.sh runs
  Then VERIFY asks "whether they will run its checklist now", judges the pasted output against "what to see"
  and marks it `user-run`; TEMPLATE's "Not verified" table has a Result column
  Test: tests/verify-change-skill.sh. Fails today because step 3 says "Never run it here. Each makes the outcome `blocked`".

Scenario: N10 API may be user-run, browser never
  Given VERIFY
  When tests/verify-change-skill.sh runs
  Then it says "an API scenario may be `user-run`" and "a browser scenario that cannot run here stays `blocked`"
  Test: tests/verify-change-skill.sh. Fails today because it is not stated.

Scenario: N12 found and described
  Given VERIFY's description and README's core row
  When tests/verify-change-skill.sh runs
  Then the description mentions user-run; the README row mentions "cannot run" and "user-run"
  Test: tests/verify-change-skill.sh. Fails today because both say blocked only.

### Story: where things run is written down once
As the next developer, I find where things run in the repo's context, so that nobody rediscovers it.

Scenario: N11 a standard place
  Given maintain-context's structure.md
  When tests/maintain-context-skill.sh runs
  Then it lists `ai-workspace/context/environments.md` with its template and "Never a secret"
  Test: tests/maintain-context-skill.sh. Fails today because structure.md has no such file.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Shared Rules block identical; copied files identical; links stay inside the skill folder | tests/library-layout.sh | — |
| verify-change runs its own scenarios on local addresses only, never production or a shared environment | tests/verify-change-skill.sh ("Refuse to run against anything that is not a local address") | tests/verify-change-skill.sh: "Never test against production or a shared environment" |
| Blocked is never a pass; a missing result never means approval | tests/lifecycle-flow.sh | — |
| Implementation alone is "implemented, awaiting verification"; a result is run again after a code change | tests/shared-rules.sh | — |
| `not-applicable` only for a change with no consumer | tests/shared-rules.sh | — |
| An unsupported consumer is never `not-applicable` and gets a manual checklist | tests/verify-change-skill.sh | — |
| verify-change writes no report file, needs no subagent, shows secrets as `<redacted>` | tests/verify-change-skill.sh | — |
| An API request never stands in for a browser scenario | tests/verify-change-skill.sh | — |
| plan-change reproduces a bug before naming its cause, in both sizes | tests/plan-change-skill.sh | — |
| implement-change never edits, skips or loosens a test to pass; does not commit | tests/implement-change-skill.sh | — |
| maintain-context keeps steps 1-8 (other skills say "follow only its steps 1-4 and 6") | tests/maintain-context-skill.sh ("6. **Check.**") | tests/maintain-context-skill.sh: "8. **Report:**" |
| Anything that leaves the session, and shared or production state, is asked | tests/library-layout.sh | — |
| This repo's context docs resolve; `AGENTS.md` under budget | tests/context-docs.sh | — |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| tests/shared-rules.sh "#16 N10" loop | each EVID has "is \`blocked\`, not verified" and "every browser and API scenario ran and passed" | Both phrases stay; the loop's comment says an unsupported consumer is blocked until the user has run its checks |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Who runs a step in another environment | The agent, where the context names one; only the user | The agent may, only in an environment `ai-workspace/context/` names, by its documented command, asking every time, never production. verify-change's own browser and API scenarios stay local-address only | User, 2026-11-23: "(a)" |
| Where the record goes and how it counts | A new file; the existing reports | The choice in the plan's Decisions; commands and output in each skill's existing report, no new file. Counts toward `passed` only when the user pasted the output of the exact commands given, in this session, and it matches the expected result; labelled user-run. A statement with no output stays `blocked`. review-change follows its `completion-evidence.md` copy; no SKILL change | User, 2026-11-23: "(a)" |
| How to prove the behaviour | Paid agent runs; grep tests plus hand runs | Grep tests in `tests/` that fail first, plus hand-run QA in scratch repos outside the repo | User, 2026-11-23: "yes" |
| Home for "where things run" | A section in the context README; a new file | A new `ai-workspace/context/environments.md` in maintain-context's `structure.md` | User, 2026-11-23: "(a)" |
| Which verify-change scenarios may be user-run | API and browser; API only; neither | An API scenario may be user-run (the user runs the given curl commands where the app runs and pastes the output); a browser scenario stays `blocked` | User, 2026-11-23: "(a)" |
| What is written to the change folder | Full output; a short result | A short result (command, where, who ran it, pass/fail and the lines that show it, secrets redacted); the full output stays in the chat | User, 2026-11-23: "(a)" |

## Context
One rule, three skills: the "check it can run here" Rules bullet has the same words in plan-change,
implement-change and verify-change (not one of the four shared bullets). In verify-change the local-address
bullet wins for the scenarios it runs: the shared wording excludes "a step another rule of this skill keeps
local".

- `plugins/core/skills/plan-change/SKILL.md`: "## Rules"; step 2 "Explore" (root-cause bullet).
  `plugins/core/skills/plan-change/plan-template.md`: "## Problem".
- `plugins/core/skills/implement-change/SKILL.md`: "## Rules"; "Before starting" step 4; Steps 6 and 7.
- `plugins/core/skills/verify-change/SKILL.md`: description; "## Rules"; steps 3 "Write the scenarios" (Not
  verified), 4 "Prepare", 5 "Run each scenario", 7 "Report"; "Known failure modes".
  `plugins/core/skills/verify-change/report-template.md`: Summary note, "## Not verified", "Scenario results".
- `completion-evidence.md` in implement-change, verify-change, review-change: "What to record", "Outcomes".
- `plugins/core/skills/maintain-context/structure.md`: file table and per-file templates. `SKILL.md` unchanged.
- `README.md` "Packs" core row. `ai-workspace/context/change-maps.md`: new entry; "verify-change consumer modes".
- Words existing tests forbid in skills: "tester", "screenshot", "playwright", "open question", "feedback
  round", "a round", "strict", "light" (implement-change), "Delegate" (maintain-context), `Ran: <time>`.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `has`, `before`, the EVID loops | tests/shared-rules.sh, tests/verify-change-skill.sh | The new assertions |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| The three-skill rule loop and the EVID assertions | tests/shared-rules.sh | It already checks rules several skills share |

### Types to extend
None.

## Steps
- [x] 1. Add the tests in "Existing behaviour to protect". Verify: they pass.
- [x] 2. Add the scenario tests and update the test in "Existing tests to update". Verify: they fail for the
   reason stated.
- [x] 3. The "check it can run here" Rules bullet and its use — plan-change (Rules, step 2, plan-template
   Problem), implement-change (Rules, "Before starting" 4, Steps 6 and 7), verify-change (Rules, step 4).
   Depends on: 2
   Verify: N1-N4, the plan-template part of N5
   Rollback: revert these files
- [x] 4. Where it ran and how it counts — the three `completion-evidence.md` copies, identical.
   Depends on: 3
   Verify: N5 (EVID), N6, N8, N9, N13; tests/library-layout.sh
   Rollback: revert the three copies
- [x] 5. verify-change user-run path — description, steps 3, 5 and 7, Known failure modes, report-template.
   Depends on: 4
   Verify: N5 (TEMPLATE), N7, N10, N12 (description)
   Rollback: revert the two files
- [x] 6. maintain-context — `environments.md` in structure.md (table row and template).
   Depends on: none
   Verify: N11
   Rollback: revert structure.md
- [x] 7. README core row.
   Depends on: 3, 5
   Verify: N12 (README); tests/library-layout.sh
   Rollback: revert README.md

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| "Run it elsewhere" weakens local-only or never-production | medium | high | The environment must be named in the context, asked every time, never production; verify-change's scenarios stay local (protect test) | revert the commit |
| User-run evidence becomes a way to claim `passed` without proof | medium | high | Pasted output required and judged against the expected result; labelled `user-run`; otherwise `blocked` | revert |
| The completion-evidence change shifts implement or review outcomes | medium | medium | Minimal wording; tests/shared-rules.sh | revert |
| The same rule in three skills drifts or contradicts another rule | medium | medium | One bullet, same words, one test loop, a change-maps entry | revert |
| A pasted secret is recorded | low | high | N9 | revert |

## Stop and re-plan if
- A step needs something the Decisions do not settle.
- The rule cannot be said without changing one of the four shared Rules bullets, `general.md` or `code-rules.md`.
- A requirement needs a skill to read or write outside the repo (other than verify-change's working folder), or
  to save output or secrets to a file.
- #38 or PR #39 lands on main touching a file this plan changes.

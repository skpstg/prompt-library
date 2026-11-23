# verify-change verifies a change through its real consumer interface (#16, core only)
Status: approved on 2026-11-23
Mode: feature
Base commit: c3edba77e334169c03016b75aabce710ed4ddb13

## Problem
`plugins/core/skills/verify-change/SKILL.md` verifies only through a browser. "When NOT to use" sends every
non-web change to `not-applicable`, and step 2 "Trace to users" lists a change no page reaches as "not
reachable from the UI" and asks for `not-applicable`. The shared `completion-evidence.md` (identical copies in
implement-change, verify-change, review-change) says "A change no page reaches, or a repo that is not a web app,
is `not-applicable`". So an HTTP API change is never verified the way its real consumer uses it, and a
success-shaped `not-applicable` stands in for "not verified".

Developers need API-only changes verified with real requests (user, 2026-11-22: "I'll look to extend
verify-change to support API only changes"), and anything the skill cannot verify reported honestly as not
verified ([issue #16](https://github.com/skpstg/prompt-library/issues/16)).

### Issue #16 criteria against today's core
#16 was written before #25 merged the packs into five skills.

| #16 criterion | Applies? | Why |
|---|---|---|
| Evidence-backed consumer classification for every change, confirmed; a missing classification never disables verification | Yes | New step 2 |
| Browser for web apps (and static sites) through a served build; APIs through real curl requests asserting status, headers, body and effects through public interfaces | Yes: API mode; a locally served static site is a browser consumer | Browser mode unchanged |
| CLI, library/SDK, jobs, skills, native, infrastructure: supported or an explicit blocked/manual path; never claimed verified | Yes, as `blocked` with a manual checklist; not executed | Running them is out of scope (#29) |
| Code-blind browser testers; API adapter never a shortcut for a browser scenario; expected results from approved requirements | Partly | #25 removed the tester subagent (`tests/verify-change-skill.sh` forbids it). The no-shortcut and expected-result parts apply |
| Run approved setup before each tester, in foreground and background; setup failure blocks | No new work | #25 removed the background workflow (CONTRIBUTING.md: "Ship no workflows"); step 5.1 already runs setup and blocks an unreachable Given |
| Record revision, environment, exact actions, actual outcomes, output; keep non-prod and secret protections | Yes for API: exact request and observed response | #25 made the report chat-only with no screenshots |
| Standalone implement-change says "implemented, awaiting verification" | Already true in `completion-evidence.md` | Protected by P9 |
| Failing coverage first for the new modes and missing classification | Yes, except background setup (gone) | New tests |
| deliver-change, background workflow, tester.md evidence | No | Those files no longer exist after #25 |

## Done when
- Every test below failed first for its stated reason and now passes; every protect test passes.
- `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes (validation plus every `tests/*.sh` prints PASS).
- QA follows the updated skill by hand, outside the repo: an API change on a throwaway local HTTP server
  (classification confirmed, real requests to `127.0.0.1`, exact request and response reported, an effect
  checked by a second public request, a wrong response reported `fail`); a CLI-only change reported `blocked`
  with a manual checklist; a docs-only change `not-applicable` only after approval; a non-local URL refused;
  the browser path unchanged.
- README's core row describes the new scope.

## Out of scope
- Running CLI, library/SDK, job, worker, skill, native or infrastructure checks (reported not verified).
- Running steps on a remote host or by the user (#29); the manual checklist is the seam for it.
- `ai-workspace/context/`, `plan-change` (#28), the `ai-dlc` pack, paid evals.
- Changing the shared Rules block (four bullets "Never assume" .. "Keep responses minimal").

## User stories and tests
Approved on 2026-11-23

All tests are grep content checks in `tests/verify-change-skill.sh` (SKILL = verify-change `SKILL.md`,
TEMPLATE = `report-template.md`) unless named, the repo's test convention.

### Story: Classify every change by its consumer
As a developer, I can see which interface each change reaches (browser, HTTP API, or another kind) with its
evidence and confirm it, so that nothing is skipped silently.

Scenario: N1 classification step
  Given a change
  When verify-change scopes it
  Then each changed file and symbol is classified as browser, HTTP API, or CLI, library, job or other, with evidence
  Test: SKILL names "browser", "HTTP API", "CLI", "library", "job"; TEMPLATE Scope table has a `Consumer` column. Fails today because step 2 traces to pages only.

Scenario: N2 user confirms the classification
  Given a classified change
  When the scenarios are about to be written
  Then the user confirms the classification first
  Test: the confirmation comes before "**Write the scenarios.**". Fails today because there is no such step.

Scenario: N3 unclear classification is asked, never skipped
  Given a change whose consumer is unclear
  Then the skill asks, and never skips it or records `not-applicable`
  Test: SKILL wording. Fails today because such a change is routed to `not-applicable`.

Scenario: N12 skill is found for API changes
  Test: SKILL `description:` mentions "API". Fails today because it says web app only.

### Story: Verify an HTTP API change with real requests
As a developer, I can have an API change verified by real curl requests to the locally running app, so that it
is checked as its consumer uses it.

Scenario: N4 curl requests, curl required
  Test: SKILL has an API mode using curl and `command -v curl`; missing curl is `blocked`, no install. Fails today: no API mode.

Scenario: N5 assert status, headers, body; effects through a public request
  Test: SKILL API rule names status, headers, body, another public request, and forbids the database. Fails today: no API mode.

Scenario: N6 expected results from the plan, never the code or a response
  Test: SKILL API rule says so. Fails today: no API mode.

Scenario: N7 no API shortcut for a browser scenario
  Test: SKILL says a scenario a user sees in the browser runs in the browser only. Fails today: not stated.

Scenario: N8 local only and secrets for requests
  Test: SKILL applies the local-address rule to every request; tokens held only in the working folder and redacted in the report. Fails today: no API mode.

Scenario: N11 report records request and response
  Test: TEMPLATE has `Request:`, `Response:` and "API client:". Fails today: template is browser-only.

### Story: Report what neither mode supports as not verified
As a developer, I am told plainly that a CLI, library, job or other change was not verified, with the checks to
run by hand, so that `not-applicable` never hides it.

Scenario: N9 unsupported consumer is blocked with a manual checklist
  Test: SKILL has "not verified" and a manual checklist; TEMPLATE has a "Not verified" section. Fails today: such changes are `not-applicable`.

Scenario: N10 not-applicable only with no consumer
  Test: `tests/shared-rules.sh`: every `completion-evidence.md` copy routes unsupported consumers to `blocked` and allows `not-applicable` only for "no consumer". Fails today: copies say "a repo that is not a web app, is `not-applicable`".

Scenario: N13 README describes the scope
  Test: README's `verify-change` text mentions API. Fails today: "tests a web app change".

### Existing behaviour to protect
| # | Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|---|
| P1 | Browser scenarios run only through agent-browser, like a user; no JS, selectors, deep URLs, no HTTP or database fallback | `tests/verify-change-skill.sh` "Act like a user", "Do not fall back", "visible text" | none |
| P2 | Local addresses only | "Refuse to run against anything that is not a local address" | none |
| P3 | Regression Then comes from protect rows, never from the code | "Ask the user what the flow should do" | `has "never infer it from the code"` |
| P4 | Blocked never counts as success | `tests/lifecycle-flow.sh` | none |
| P5 | Setup outside the UI by its documented route; unreachable Given is blocked | no test | `has "Do its setup outside the UI"`, `has "blocked when the Given cannot be reached"` |
| P6 | No password or login state saved outside `ai-workspace/local/`; working folder deleted | "Write no password anywhere else", "Delete the working folder" | none |
| P7 | Clean up however the run ends; only the port listener is killed | "however the run ends", "-sTCP:LISTEN" | none |
| P8 | No tester subagent, no report file | forbidden words, "Write no report file" | none |
| P9 | implement-change alone is "implemented, awaiting verification" | no test | `tests/shared-rules.sh`: each copy has it |
| P10 | Shared Rules block and `completion-evidence.md` copies identical | `tests/library-layout.sh` | none |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/shared-rules.sh` completion-evidence loop | `has "$f" "not a web app"` | removed; replaced by N10 |
| `tests/verify-change-skill.sh` `# Web apps only.` | web apps only | comment "Browser mode for web apps"; assertion kept |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| API client | curl; another tool | curl; missing curl is `blocked`, no install | User, 2026-11-23 (Q603): preinstalled on macOS, Linux, Windows 10+; no new dependency |
| Interface | one `verify-change` with a mode per scenario; separate `verify-api` skill | one skill | User (Q604): "single skill" |
| Unsupported consumers | execute; `blocked` with a manual checklist | `blocked` / not verified with a manual checklist | User (Q605): "as recommended"; the checklist is the seam for #29 |
| Static sites | browser consumer; unsupported | a locally served static site is a browser consumer | User (Q606) |
| API auth | token from a login request with `ai-workspace/local/agent-account.md` or one the user gives in chat | kept only in the working folder, deleted at clean up, redacted in the report | User (Q607) |
| Proof | grep tests plus hand-run QA; paid eval | grep tests in `tests/` plus a QA hand-run against a throwaway local API outside the repo | User (Q608); the eval sandbox blocks local ports |
| completion-evidence scope | verify-change only; widen the three identical copies | widen: `passed` needs every browser and API scenario, unsupported consumers `blocked`, `not-applicable` only for no consumer | User (Q609) |

## Context
- `plugins/core/skills/verify-change/SKILL.md`: description, When to use / When NOT, Rules ("Act like a user",
  local-address rule, write list), steps 2 "Trace to users", 3 "Write the scenarios", 4 "Prepare", 5 "Run each
  scenario", 7 "Report", "Clean up" (already stops the app by port).
- `plugins/core/skills/verify-change/report-template.md`: Scope, Environment, Scenario results.
- `completion-evidence.md` in implement-change, verify-change, review-change: "Browser scenarios" bullet and
  the `passed` outcome; copies stay identical (`tests/library-layout.sh`).
- `README.md` core row.
- New text must avoid "tester", "code-blind", "screenshot", "playwright" (forbidden by existing tests).

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| Local-address rule, working folder, Login, Clean up | verify-change `SKILL.md` | API mode uses the same |
| `has`, `before` helpers | `tests/verify-change-skill.sh` | new assertions |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| Classification step, API mode, not-verified path | verify-change `SKILL.md`, `report-template.md` | Single skill (Q604) |
| Outcome wording | the three `completion-evidence.md` copies | Q609 |

### Types to extend
None.

## Steps
- [x] 1. Add the P3, P5, P9 protect assertions. Verify: they pass.
- [x] 2. Add N1-N13 and update the tests in "Existing tests to update". Verify: each fails for its stated reason.
- [x] 3. Consumer classification and confirmation — verify-change `SKILL.md` step 2, description, When to use; `report-template.md` Scope.
   Depends on: 2. Verify: N1 N2 N3 N12, P1-P8. Rollback: revert the commit.
- [x] 4. API mode — rule, Prepare curl check, run branch, request/response fields, local-only and secrets.
   Depends on: 3. Verify: N4-N8 N11, P1-P8. Rollback: revert the commit.
- [x] 5. Unsupported consumers `blocked` with a manual checklist; `not-applicable` only for no consumer in the three `completion-evidence.md` copies.
   Depends on: 3. Verify: N9 N10 P10. Rollback: revert the commit.
- [x] 6. README core row. Depends on: 4, 5. Verify: N13.
- [x] 7. Run `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh`. Verify: every test still passes.

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| API text loosens the browser "no API calls" rule | medium | high | Scope the ban to browser scenarios explicitly; P1, N7 | revert the commit |
| completion-evidence change shifts implement/review outcomes | medium | medium | Minimal wording; shared-rules tests | revert the commit |
| Skill grows long or contradictory | medium | medium | One mode list and one API rule; read it as the model would | revert the commit |
| Secrets leak in reported requests | low | high | Redaction rule (N8); QA checks the report | revert the commit |

## Stop and re-plan if
- API mode needs a tool beyond curl, or a file outside the verify-change folder besides the completion-evidence
  copies and README.
- Work on #28 or `ai-workspace/context/` lands on main touching the same files.

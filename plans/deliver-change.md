# Deliver a change: implement ⇄ verify ⇄ review loop, as a skill and a background workflow
Status: approved on 2026-10-21
Revised on 2026-10-21: step 1 spike results recorded; the background workflow starts the tester and reviewer agents itself.
Revised on 2026-10-21: login state and CLI files live in a temp folder outside the repo; the hook is an inline echo.
Revised on 2026-10-21: verify-change can scope its test plan from the approved plan before any code changes, so both loops get it approved up front.
Type: feature

## Problem
The core pack has a skill per stage (map-codebase, plan-change, implement-change, verify-change,
review-change) but nothing connects them. verify-change sends failures back "as a re-plan"
(`plugins/core/skills/verify-change/SKILL.md`, step 7) and review-change leaves findings to the user
(`plugins/core/skills/review-change/SKILL.md`, When NOT to use), so a user drives every hand-off by
hand. There is no single entry point, no background option, the verifier stops when no browser tool
is connected and has no login hand-off, and docs/ only learns new facts inside plan-change and
map-codebase.

A user who wants the whole flow runs it in one go: foreground (asks directly, works in Copilot too)
or in the background (Claude Code Workflow). A user who writes their own instructions still gets each
stage from the individual skills.

## Done when
- Every assertion in User stories and tests passes, every script in `tests/` prints `PASS`, and
  `claude plugin validate .` ends with `✔ Validation passed`.
- New skills and the workflow ship as `status: draft`. A trial on a real web app repo, run later by
  the user, is what moves them to `status: tested` (CONTRIBUTING.md, Quality bar).

## Out of scope
- Changing plan-change, map-codebase or review-change behaviour.
- Planning inside the background workflow (decided: loop only).
- Browser verification of non-web changes (APIs, CLIs, libraries, jobs).
- Committing, pushing or opening PRs from any skill or the workflow.
- A Copilot equivalent of the background workflow (none exists: Copilot docs on custom agents and
  `/fleet`, checked 2026-10-21).
- Hook-enforced tester code-blindness (decided: instruction only).

## User stories and tests
Approved on 2026-10-21

Tests follow the repo's convention: one bash script per skill in `tests/`, asserting the agreed
requirements are written into the prompt files (see `tests/verify-change-skill.sh`).

### Story: Agents that cannot ask still never assume
As a skill author, I can rely on one rule for agents that cannot ask the user, so that every skill
works both interactively and as a subagent or workflow agent.

Scenario: A subagent hits an undecided choice
  Given an agent running as a subagent or workflow agent, with no ask-the-user tool
  When it would have to make a decision the plan does not settle
  Then it stops and returns a Question block: the question, options, evidence and its recommendation
  Test: `tests/codebase-docs-skills.sh` asserts `writing-rules.md` contains "Question block",
  "options", "evidence", "recommend" and "stop". Fails today because the rule only says "It returns
  what it is unsure about, and you ask".

### Story: The implementer fixes feedback test first
As a user, I can send a verifier failure or reviewer Blocker to implement-change, so that it is fixed
without skipping the test-first rule.

Scenario: Fixing a feedback item
  Given an approved plan and a feedback item (a verifier failure or a reviewer `[Blocker]`)
  When implement-change takes the item
  Then it first writes an automated test that reproduces the item and sees it fail, then changes code
  Test: `tests/implement-change-skill.sh` asserts "feedback item", "reproduces" and that "reproduces"
  comes before "fix". Fails today because the skill has no feedback input.

Scenario: A fix needs something the plan does not cover
  Given a feedback item whose fix needs a file, behaviour or choice the plan does not cover
  When implement-change takes it
  Then it re-plans (asks the user, or returns a Question block when it cannot ask)
  Test: same script asserts the feedback section links to "## Re-plan". Fails today, as above.

### Story: The verifier runs a browser CLI and can install it
As a user, I can verify without pre-installing anything, so that the verifier sets itself up.

Scenario: Choosing the CLI
  Given `playwright-cli` and/or `agent-browser` may be installed
  When verify-change prepares
  Then it uses the one installed; if both or neither, Playwright CLI
  Test: `tests/verify-change-skill.sh` asserts "playwright-cli", "agent-browser",
  "npm install -g @playwright/cli@latest". Fails today because the skill names only MCP/extension
  tools.

Scenario: Installing only with approval
  Given neither CLI is installed
  When verify-change prepares
  Then it shows the install command and runs it only after the user approves
  Test: asserts "after the user approves". Fails today because the skill says "stop and tell the user
  to install one".

Scenario: The tester cannot cheat through the CLI
  Given a tester using a browser CLI through the shell
  When it runs a scenario
  Then it runs only browser CLI commands, never `eval`, `run-code`, `route` (Playwright CLI) or
  `eval`, `addinitscript`, `get html`, `read` (agent-browser), and runs outside the repo so the CLI's
  `.playwright-cli/` folder is not written into it
  Test: `tests/verify-change-skill.sh` asserts each forbidden command in `tester.md` and "outside the
  repo" in SKILL.md. Fails today because tester.md names no CLI.

### Story: The verifier hands login to the user
As a user, I can log in myself once, so that the verifier never needs my password.

Scenario: Login hand-off
  Given the app needs a login
  When verify-change prepares
  Then it opens a headed browser at the login page, asks the user to log in and say done, saves the
  login state in a `mktemp -d` folder outside the repo, and deletes it when verification ends
  Test: asserts "--headed", "state-save", "mktemp -d", "Delete the login state". Fails today because the skill asks
  for a test account.

Scenario: Logged-in and logged-out scenarios
  Given a saved login state
  When a tester starts a scenario
  Then it loads the state into a fresh session, unless the scenario's Given says the user is logged
  out, in which case it starts a fresh session without it
  Test: asserts "state-load" and "logged out" in tester.md. Fails today, as above.

Evidence for both: spike on 2026-10-21 with `@playwright/cli` 0.1.22 against a local test app: headed
`open --headed`, sign in, `state-save auth-state.json`; a new headless session without the state
showed "Please sign in", with `state-load auth-state.json` showed "Welcome, tester".

### Story: The verifier remembers how to run the app
As a user, I am asked how to start the app at most once per repo.

Scenario: Recording run info
  Given the verifier worked out or was told how to start the app, the URL, the environment and seed
  data
  When verification ends
  Then it records them in `docs/README.md` "Run and test" through update-codebase-docs, never a secret
  Test: asserts "Run and test" and "(../update-codebase-docs/SKILL.md)" in verify-change SKILL.md.
  Fails today because the skill only reads run info.

### Story: The test plan is approved before any code changes
As a user, I answer every verification question up front, so that the rest of the loop can run
without me.

Scenario: No diff yet
  Given an approved `plans/<slug>.md` and no changes on the branch yet
  When verify-change writes the test plan
  Then it scopes from the files and symbols the plan's Context and Steps name
  Test: `tests/verify-change-skill.sh` asserts "the plan's Context and Steps". Fails today because
  step 1 only reads the diff.

Scenario: The diff grew beyond the planned scope
  Given an approved test plan and a diff with a changed file outside its Scope
  When verify-change runs it
  Then it traces those files and adds their scenarios with the user before running
  Test: asserts "outside its Scope". Fails today, as above.

### Story: Re-verification reuses the approved test plan
As a user, I approve the test plan once per change, not once per round.

Scenario: Second round
  Given `plans/<slug>-verification.md` is approved and was run
  When verify-change runs again for the same change
  Then it re-runs every scenario in it without asking for approval again, unless the change's scope
  grew
  Test: asserts "re-run every scenario". Fails today because every run writes and approves a plan.

### Story: One entry point runs the loop in the foreground
As a user, I can run `/core:deliver-change` after approving the plan, so that implement, verify and
review loop until they pass or need me.

Scenario: Preconditions
  Given no approved `plans/<slug>.md`
  When deliver-change starts
  Then it stops and points to plan-change; for a web app change, it gets the test plan approved
  with verify-change before any code changes
  Test: `tests/deliver-change-skill.sh` (new) asserts "approved on" and "(../plan-change/SKILL.md)".
  Fails today because the skill does not exist.

Scenario: Happy path
  Given an approved plan and an approved test plan, for a web app change
  When deliver-change runs
  Then implement-change runs, then verify-change, then review-change, in that order
  Test: asserts the order of "(../implement-change/SKILL.md)", "(../verify-change/SKILL.md)",
  "(../review-change/SKILL.md)" in Steps. Fails today, as above.

Scenario: Feedback goes back to the implementer
  Given a verifier failure or a reviewer `[Blocker]`
  When the round ends
  Then the item goes to implement-change as a feedback item, then the whole approved test plan is
  re-run, then the review
  Test: asserts "feedback item", "whole approved test plan". Fails today, as above.

Scenario: Findings that are not Blockers
  Given reviewer `[Question]`, `[Suggestion]` or `[Nit]` findings
  When the round ends
  Then Questions are asked of the user; Suggestions and Nits go to the Delivery log for the user
  Test: asserts "[Question]", "[Suggestion]", "[Nit]", "Delivery log". Fails today, as above.

Scenario: Round limit
  Given feedback has gone back to the implementer 3 times, from the verifier or reviewer combined
  When a 4th item would go back
  Then it stops and hands to the user with what still fails and why
  Test: asserts "3 rounds" and "verifier or the reviewer". Fails today, as above.

Scenario: Non-web change
  Given a change no web page reaches
  When deliver-change runs
  Then it skips verify-change and records "Browser verification: not applicable" with the reason
  Test: asserts "not applicable". Fails today, as above.

Scenario: Record and do not commit
  Given the loop passes or stops
  When deliver-change ends
  Then `plans/<slug>.md` has a `## Delivery log` (each round's results, fixes, open findings, and on
  escalation what still fails), and nothing is committed
  Test: asserts "## Delivery log" and "Do not commit". Fails today, as above.

### Story: The same loop runs in the background
As a Claude Code user, I can run `/core:deliver-change-bg`, so that the loop runs without me until it
passes, needs a decision or reaches 3 rounds.

Scenario: Same rules, same skills
  Given an approved plan, an approved test plan and, if needed, a saved login state
  When the workflow runs
  Then each stage agent runs the matching skill (or gets its file text, per the step 1 spike) and the
  workflow applies the same loop rules as deliver-change
  Test: `tests/deliver-change-bg-workflow.sh` (new) asserts the workflow file has `name:
  'deliver-change-bg'`, names `core:implement-change`, `core:verify-change` and
  `core:review-change`, the round limit 3, a tester agent per scenario given "tester.md" text and a
  reviewer agent given "reviewer.md" text. Fails today because the file does not exist.

Scenario: Stop and resume on a question
  Given a stage agent returns a Question block
  When the workflow receives it
  Then the workflow ends returning the question; the main session asks the user, records the answer
  in the plan's `## Decisions`, and relaunches so finished agents are reused
  Test: asserts the workflow returns a "question" result and deliver-change SKILL.md says
  "relaunch". Fails today, as above.

### Story: Exploring agents keep docs/ current
As a user, I get docs/ updates from any exploration, not only from plan-change and map-codebase.

Scenario: A subagent reports a fact docs/ is missing
  Given `docs/README.md` exists and a subagent returns a verified fact docs/ misses
  When the main agent gets the result
  Then it follows update-codebase-docs
  Test: `tests/codebase-docs-skills.sh` asserts the rule in `instructions/base/general.md` and that
  `plugins/core/hooks/hooks.json` has a `PostToolUse` hook on `Agent` naming update-codebase-docs.
  Fails today because neither exists.

Scenario: The background loop records facts
  Given the workflow's agents found facts docs/ misses
  When the workflow ends
  Then the workflow has an explicit docs step
  Test: `tests/deliver-change-bg-workflow.sh` asserts "update-codebase-docs". Fails today, as above.

### Story: Users can find it
Scenario: Listed for users
  Given the README and CONTRIBUTING
  When someone reads them
  Then they list deliver-change, deliver-change-bg, and where workflows and hooks go in a pack
  Test: `tests/library-layout.sh` asserts "deliver-change" in README.md and "workflows/" and
  "hooks/" in CONTRIBUTING.md. Fails today because none are documented.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| plan-change rules and step order | `tests/plan-change-skill.sh` | None (passes on HEAD; on the working tree it fails until its assertion is updated, see Existing tests to update) |
| implement-change test order, code rules, no commit | `tests/implement-change-skill.sh` | None |
| verify-change scope, approval order, code-blind tester, web only, no production | `tests/verify-change-skill.sh` | None |
| review-change reviewer, tags, verdict, chat only | `tests/review-change-skill.sh` | None |
| docs skills and writing rules | `tests/codebase-docs-skills.sh` | None |
| no `agents/` folder or subagent convention | `tests/library-layout.sh` | None |
| ai-dlc pack | `tests/ai-dlc-*.sh` | None |
| plugin manifest valid | `claude plugin validate .` | None |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/verify-change-skill.sh` | tester.md has "Do not read files, search the code or run commands" | tester.md has "Run only `playwright-cli` or `agent-browser` commands" and "Do not read files or search the code" |
| `tests/verify-change-skill.sh` | SKILL.md has "browser tool" and "Do not fall back" | Unchanged; "browser tool" now names the two CLIs |
| `tests/plan-change-skill.sh` | plan-change SKILL.md has "Refactor only after" | has "Always plan to refactor only after" (the user's uncommitted wording) |
| `tests/library-layout.sh` | header comment "ships only instructions and skills" | comment covers workflows and hooks; the `agents/` checks stay |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Shape | skills only; workflow only; both | Individual skills + foreground `deliver-change` skill + background `deliver-change-bg` workflow | User: transparent skills, plus a full and a background flow |
| Background questions | stop and resume; park and continue; escalate and end | Stop and resume | User; keeps "Do not collect questions into a list for later" (writing-rules.md) |
| Round limit | shared; per gate; full cycles | One shared counter, 3 feedback hand-offs, then the user | User |
| Reviewer findings auto-fixed | Blockers; + Suggestions; all but Questions | Blockers only; Questions to the user; Suggestions and Nits to the log | User |
| Verifier failure | test first then fix; always ask | Reproduce in an automated test first, then fix; outside the plan → re-plan | User |
| Docs updates | rule + hook; rule; hook | Rule in `instructions/base/general.md` + core `PostToolUse` hook on `Agent` + explicit workflow step | User |
| Browser | MCP tools; Claude in Chrome; CLIs | Playwright CLI and agent-browser; use the installed one, default Playwright CLI | User |
| Login | hand-off; env credentials; in chat | Hand-off only: headed login, state saved outside the repo (see Login state location), deleted at the end | User; spike 2026-10-21 |
| Logged-out scenarios | Given decides; always logged in | The scenario's Given decides | User |
| Run info | docs/README.md; separate file; ask each time | `docs/README.md` "Run and test" via update-codebase-docs | User; section exists in `plugins/core/skills/map-codebase/structure.md` |
| Workflow scope | loop only; everything with gates | Loop only, after plan and test plan approval | User |
| Re-verify after a fix | whole test plan; affected only | Whole approved test plan | User |
| Non-web change | skip verify; verify via interface | Skip, say "not applicable" with the reason | User |
| Names | deliver-change(-bg); change-loop(-bg); ship-change(-bg) | `deliver-change` + `deliver-change-bg` | User |
| Hand-off record | section in plan; separate file; chat | `## Delivery log` in `plans/<slug>.md` | User |
| Tester lock | instruction only; hook | Instruction only | User; same trade-off as commit 6a0913f |
| Real-repo trial | part of Done; before `status: tested` | Before `status: tested`, run later by the user; not part of Done | User; CONTRIBUTING.md Quality bar |
| Workflow file (spike a) | — | `plugins/core/workflows/deliver-change-bg.js`, `export const meta` first, runs as `/core:deliver-change-bg` | code.claude.com/docs/en/workflows.md; scratch plugin `spk` ran `/spk:probe` and `/spk:persist` with `--plugin-dir` |
| Skills in workflow agents (spike b) | invoke skill; pass file text | Stage agents invoke `core:<skill>` with the Skill tool | Spike: a workflow agent invoked `spk:hello` and returned its token. Its tools had Bash, Edit, Write, Read, Skill, but no Agent and no AskUserQuestion |
| Hook reach (spike c) | — | `PostToolUse` on `Agent` reaches the main agent; it does not fire when a workflow agent ends, so the workflow keeps its explicit docs step | Spike: main agent saw `HOOK-CTX-5512` after an Agent call; hook log had `Workflow` and `Skill` (with agent_id) but no `Agent` event for workflow agents |
| Tester and reviewer in the background | script starts them; accept the not-code-blind fallback | The script starts one code-blind tester agent per scenario with the full text of tester.md, and a reviewer agent with reviewer.md and the code rules. A verify-prep agent starts the app detached and returns the URL, scenarios and tester.md text | User; spike: an app started with `nohup … &` by one workflow agent answered HTTP 200 for the next agent |
| Login state location | temp folder outside the repo; gitignored in the repo | A `mktemp -d` working folder: state file, `.playwright-cli/` and tester runs live there; deleted at the end | User; a .gitignore edit would break verify-change's "Do not change … config" rule |
| Hook form | inline echo; script via `"${CLAUDE_PLUGIN_ROOT}"` | Inline `echo` of the hook JSON in `hooks.json` | User; one file, no path |
| When the test plan is approved | before coding, from the plan; after the first implement, in the foreground; workflow stops at the gate | Before coding: verify-change scopes from the plan's Context and Steps when there is no diff; a run compares the diff with Scope and adds missing files (asking) | User; verify-change step 1 scoped only from the diff, which does not exist before implementing |
| Uncommitted user edits | keep and fix the test; user commits first; leave the test failing | Keep both; update `tests/plan-change-skill.sh` to the new wording; edit `writing-rules.md` on top of them | User |

## Context
- `plugins/core/skills/update-codebase-docs/writing-rules.md` — No assumptions: "A subagent cannot
  ask the user. It returns what it is unsure about, and you ask." Gets the Question block rule.
  Has uncommitted user edits.
- `plugins/core/skills/implement-change/SKILL.md` — Steps and Re-plan. Gets a feedback-item input.
- `plugins/core/skills/verify-change/SKILL.md` — Prepare (browser tool, app start, account) and Run
  each scenario. Gets CLI choice and install, login hand-off, run-info recording, re-run.
- `plugins/core/skills/verify-change/tester.md` — "Use only your browser tool. Do not read files,
  search the code or run commands." Gets CLI-only commands, forbidden commands, state-load.
- `plugins/core/skills/verify-change/test-plan-template.md` — Environment. Gets the CLI and "Login:
  hand-off" in place of "Test account".
- `plugins/core/skills/review-change/SKILL.md` — verdict rule (step 3) read by the loop. Unchanged.
- `instructions/base/general.md` — §8 Documentation. Gets the docs/ rule.
- New: `plugins/core/skills/deliver-change/SKILL.md`, `plugins/core/workflows/deliver-change-bg.js`,
  `plugins/core/hooks/hooks.json` with an inline `echo` command.
- `README.md`, `CONTRIBUTING.md`, `plugins/core/.claude-plugin/plugin.json` and
  `.claude-plugin/marketplace.json` descriptions — list the new skill, workflow and hook folders.
- Tool facts used: Playwright CLI commands from `playwright-cli --help` (0.1.22) and
  https://github.com/microsoft/playwright-cli; agent-browser commands from
  https://github.com/vercel-labs/agent-browser (not exercised); Workflow has "No mid-run user input"
  and plugins ship workflows in `workflows/` as `/<plugin>:<name>` (code.claude.com/docs/en/workflows.md).

## Steps
1. Spike, no repo change: in a scratch plugin, confirm (a) the workflow file name and format the
   docs require, (b) whether a workflow `agent()` can invoke a plugin skill through the Skill tool,
   (c) whether the `PostToolUse` hook on `Agent` fires for workflow agents. Record each answer in
   Decisions. Verify: each answer has observed output.
2. Update the `tests/plan-change-skill.sh` assertion to the user's wording, then run every script in
   `tests/` and `claude plugin validate .`. Verify: all pass.
3. Add the new assertions to `tests/codebase-docs-skills.sh`, `tests/implement-change-skill.sh`,
   `tests/verify-change-skill.sh`, `tests/library-layout.sh`; add `tests/deliver-change-skill.sh` and
   `tests/deliver-change-bg-workflow.sh`; update the assertions in "Existing tests to update". Verify:
   each fails for the reason stated.
4. Question block rule — `writing-rules.md`. Verify: `tests/codebase-docs-skills.sh` assertion passes.
5. Feedback items — `implement-change/SKILL.md`. Verify: `tests/implement-change-skill.sh` passes.
6. Browser CLI, install, login hand-off, run info, re-run — `verify-change/SKILL.md`, `tester.md`,
   `test-plan-template.md`. Verify: `tests/verify-change-skill.sh` passes.
7. `deliver-change/SKILL.md`. Verify: `tests/deliver-change-skill.sh` passes.
8. `deliver-change-bg` workflow. Verify: `tests/deliver-change-bg-workflow.sh` passes and
   `claude plugin validate .` passes.
9. Docs rule in `instructions/base/general.md` and `plugins/core/hooks/hooks.json`. Verify:
   `tests/codebase-docs-skills.sh` passes.
10. README, CONTRIBUTING, plugin and marketplace descriptions. Verify: `tests/library-layout.sh`
    passes.
11. Run every script in `tests/` and `claude plugin validate .`. Verify: all pass.

## Risks and rollback
- Uncommitted user edits in `plan-change/SKILL.md` and `writing-rules.md` stay in the working tree.
  Step 4 edits `writing-rules.md` on top of them; the user's lines are never reverted.
- Prompt-only tests prove the words are there, not that agents behave; behaviour is proven only by
  the user's later trial on a real repo, so everything stays `status: draft` until then.
- Playwright CLI is at 0.1.x; command names may change. agent-browser was not exercised.
- The saved login state holds session tokens in plaintext; it lives outside the repo and is deleted.
- The `PostToolUse` hook fires after every `Agent` call in every session with the core pack, adding
  context each time.
- Rollback: all changes are new files or edits under `plugins/core/`, `instructions/`, `tests/`,
  `README.md`, `CONTRIBUTING.md`; revert the commit.

## Stop and re-plan if
- The step 1 spike shows plugins cannot ship workflows, or the workflow format differs from the docs.
- A workflow agent can neither invoke a skill nor follow a skill's file text with its tools.
- A PostToolUse hook on `Agent` cannot add context to the main agent.
- `claude plugin validate .` rejects `workflows/` or `hooks/` in the core plugin.
- Any change requires editing plan-change or review-change behaviour.

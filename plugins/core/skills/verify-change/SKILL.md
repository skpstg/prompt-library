---
name: verify-change
description: Verify a change to a web app the way a user would, in a real browser, on the developer's local machine. Scopes the branch's changes since the default branch plus uncommitted ones, and the plan from plan-change if there is one. Writes the scenarios (the plan's Given/When/Then plus a regression scenario for every user flow the changed code reaches, taken from the plan's protect rows), runs each with agent-browser, then a short off-script pass. Records results with screenshots and a severity table in the change folder's round-<N>/verification.md. Reports failures; never fixes them. Use when asked to verify, QA, acceptance-test or test a change like a user.
metadata:
  owner: skpstg
  status: draft
---

## When to use

- After changing a web app, usually with implement-change, to check the change works for a user in a
  real browser.

## When NOT to use

- For anything that is not a web app. Record `not-applicable` as the completion-evidence rules say.
- To fix what fails. Failures go back to implement-change as feedback items.
- To write or run automated tests. That is part of implement-change.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill creates it when there is none.
- Round N is the newest `round-<N>/` folder, or the next number if that folder already holds the file you are writing. The first round is `round-1/`. A round whose `verification.md` status is `running` is resumed: reuse its folder and run its scenarios again.
- Follow the [completion-evidence rules](completion-evidence.md). A blocked scenario, an empty scenario list or a result that is out of date cannot satisfy verification.
- **Act like a user.** Test only through `agent-browser`: clicks, typing, key presses, scrolling, back and refresh. Find elements by their visible text, label or role, never by CSS or XPath selectors or `data-testid`. Reach pages by clicking; do not type a deep URL the scenario does not give you. Never run JavaScript in the page (`agent-browser eval`), read its HTML, or call the app's API. Do not fall back to HTTP requests, scripts or reading the database to check a result. Judge a result only by what is on screen: the page, its text and its accessibility snapshot.
- Refuse to run against anything that is not a local address (`localhost`, `127.0.0.1`, `::1`). Never test against production or a shared environment.
- Write no password anywhere else than the file in [Login](#login). Not in the plan, a report, a log or the chat.
- Do not change code, tests or config. Write only the change folder's `test-plan.md` and `round-<N>/` files, the plan's `## Decisions` and protect rows, the `ai-workspace/local/` line in `.gitignore` when the user approves, and, through maintain-context if it is installed, `ai-workspace/context/`, and, when the user approves, the credentials file under `ai-workspace/local/`. Keep the browser tool's files in a working folder outside the repo. Do not commit.

## Steps

1. **Find the changes.** Find the repo's default branch (ask if unsure) and its base:
   `git merge-base <default branch> HEAD`. The changes are `git diff <base>`, which covers commits
   on the branch and uncommitted changes, plus untracked files from
   `git ls-files --others --exclude-standard`. Find the change folder,
   and read its `plan.md` from plan-change if there is one. If there are no changes yet and the plan
   is approved, the changes are the files and symbols the plan's Context and Steps name.

   If the folder's `test-plan.md` exists, reuse it. If a changed file is outside its Scope, do steps
   2 and 3 for those files only, adding to the test plan. Then go to step 4 and
   re-run every scenario as a new round.
2. **Trace to users.** For each changed file and symbol, follow its callers, and
   `ai-workspace/context/change-maps.md` if present, until you reach a page or flow a user can open in the web app.
   Record each in Scope. List a change no page reaches as "not reachable from the UI"; if that
   leaves no scenario, ask the user to approve the `not-applicable` classification and record it in
   the plan's Decisions. If a path is unclear, ask.
3. **Write the test plan.** If there is no change folder, create it, asking for the ticket ID.
   Start its `test-plan.md` from the [test plan template](test-plan-template.md), asking before
   overwriting an existing one. Without a plan.md, ask the user for each scenario's Given, When and
   Then, one at a time, and write them as given. Otherwise add:
   - from the plan: each Given/When/Then scenario a user can see in the browser, as written. List
     the others in Scope as "not visible in the browser".
   - Regression: one scenario for each flow from step 2 that no plan scenario covers. Take its Then
     from the plan's "Existing behaviour to protect" row for that flow. If the plan has no row for
     it, never infer it from the code: Ask the user what the flow should do, and
     add it to the plan as a protect row.

   For a Given a user cannot set up through the UI, such as seed data, ask how to set it up and
   record the documented route under "Setup outside the UI".
4. **Prepare.**
   - Check `command -v agent-browser`. If it is missing, show the user
     `npm install -g agent-browser` then `agent-browser install` (downloads Chrome for Testing).
     Run them only after the user approves. Do not fall back to anything else.
   - Create a working folder outside the repo with `mktemp -d`. Run every browser command from it.
     Set `AGENT_BROWSER_SESSION=<name>` so the session stays separate.
   - Find how to start the app in `ai-workspace/context/README.md` "Run and test", the README and
     the package manifests. Ask if unclear. Confirm the URL is a local address.
   - Start the app so it keeps running after the command returns, for example
     `nohup <command> > <working folder>/app.log 2>&1 &`, and wait until its URL responds.
   - [Log in](#login) if a scenario needs a logged-in user.
   - Start `round-<N>/verification.md` from the template's Round results, with N as the Rules
     say, and fill in Environment.
5. **Run each scenario.** Run every scenario in the test plan, one at a time, in order. For each:
   1. Do its setup outside the UI, if any, by its documented route.
   2. Open a fresh session (`agent-browser open <URL>`), loading the login state unless the Given
      says the user is logged out. Do each When as a user would. Take a snapshot to read the screen
      (`agent-browser snapshot -i`), and save a screenshot of the Then, or of the failure, into
      `round-<N>/screenshots/` (`agent-browser screenshot <path>`).
   3. Mark it pass when the screen matches the Then, fail when it does not or a When step cannot be
      done as written, blocked when the Given cannot be reached. On a failure, retry once from a
      fresh session.
   4. While you run it, also note as observations: loading, empty and error states you meet,
      console errors, and the same flow at a mobile-size viewport. Use `agent-browser --help` for
      the commands; if the tool has none, say so. Observations never fail a scenario.
   5. Write its result into `round-<N>/verification.md` before starting the next one.
6. **Off-script pass.** After the last scenario, spend a short, time-boxed effort (about 10
   minutes) on user-like exploration of the changed pages: back, refresh, cancel, invalid input,
   empty fields. Report what you find as observations. They never fail the run.
7. **Report.** Close the browser and stop the app. Delete the working folder and any saved login
   state: it holds session tokens. If you learned how to start the app, its URL, environment or a
   setup route, record it, never a secret: if the maintain-context skill is installed, in the "Run
   and test" section of `ai-workspace/context/README.md` with it; otherwise in your report.
   Fill in the round's Summary, the severity table and the observations, and set its status to
   `run on <YYYY-MM-DD>`. State the commit the run covers and whether files changed since, as the
   completion-evidence rules say; if code changed after the run, it is out of date. Tell the user the
   round's path, how many scenarios passed, failed and were blocked, and each failure in one line.
   Failures go back to implement-change as feedback items (see [The loop](#the-loop)). Report any blocked scenario as
   `blocked`, never as successful verification. Do not change code. Do not commit.

Next: review-change (the user decides; skip it if it is not available)

## The loop

The 2-round limit applies only when implement-change, verify-change and review-change are all available and run as a loop on one change. Failed scenarios go back to implement-change as feedback items. A round is one hand-off of feedback items to implement-change; the first verify and review run is not a round. At most 2 rounds. If failures remain after round 2, hand it to the user: what still fails and why. A missing result, a blocked scenario or an unanswered Question never means approval. Outside a loop, report the failures to the user and stop; do not start another skill yourself.

## Login

- **Until the agent has its own account**, the user logs in. Open the login page in a visible
  browser (`agent-browser open <login URL> --headed`), ask the user with your ask-the-user tool to
  log in there and tell you when done, then run `agent-browser state save <working folder>/login-state.json`
  and `agent-browser close`. Load that file in each scenario's session. It is deleted at the end of each run, so the user logs in again each round.
- **Once the agent has its own local account**, ask the user for its email and password and keep
  them in `ai-workspace/local/agent-account.md`. Before writing, run
  `git check-ignore -q ai-workspace/local/agent-account.md`. If that fails, ask the user whether to
  add `ai-workspace/local/` to `.gitignore`, add it if they agree, and run the check again. Write
  nothing unless the path is ignored. Later rounds log in with that account and do not ask the
  user.

## Severity

| Severity | Meaning |
|---|---|
| Critical | A scenario fails and the user cannot finish the flow, or data is lost or wrong |
| Major | A scenario fails but the user can finish by another route |
| Minor | An observation: friction or a cosmetic issue. Never fails a scenario or the run |

## Known failure modes

- Checking a result with an API call or a database query when the browser is awkward.
- Writing a regression Then from what the code does instead of the plan's protect row.
- Typing a deep URL or running JavaScript in the page to get past a hard-to-find control.
- Letting an observation fail the run, or skipping the observations to save time.

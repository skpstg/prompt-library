---
name: verify-change
description: Verify a change to a web app the way a user would, in a real browser, on the developer's local machine. Scopes the uncommitted changes, or the commit or branch you name, and the plan from plan-change if there is one. Writes the scenarios (the plan's Given/When/Then plus a regression scenario for every user flow the changed code reaches, taken from the plan's protect rows), runs each with agent-browser, then a short off-script pass. Reports the results and a severity table in the chat and writes no report file. Reports failures; never fixes them. Use when asked to verify, QA, acceptance-test or test a change like a user.
metadata:
  owner: skpstg
  status: draft
---

## When to use

- After changing a web app, usually with implement-change, to check the change works for a user in a
  real browser.

## When NOT to use

- For anything that is not a web app. Record `not-applicable` as the completion-evidence rules say.
- To fix what fails. That is implement-change's job, when the user asks for it.
- To write or run automated tests. That is part of implement-change.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill never creates it.
- Follow the [completion-evidence rules](completion-evidence.md). A blocked scenario, or an empty scenario list cannot satisfy verification.
- **Act like a user.** Test only through `agent-browser`: clicks, typing, key presses, scrolling, back and refresh. Find elements by their visible text, label or role, never by CSS or XPath selectors or `data-testid`. Reach pages by clicking; do not type a deep URL the scenario does not give you. Never run JavaScript in the page (`agent-browser eval`), read its HTML, or call the app's API. Do not fall back to HTTP requests, scripts or reading the database to check a result. Judge a result only by what is on screen: the page, its text and its accessibility snapshot.
- Refuse to run against anything that is not a local address (`localhost`, `127.0.0.1`, `::1`). Never test against production or a shared environment.
- Write no password anywhere else than the file in [Login](#login), except when the user gives it in the chat for that file. Not in the plan, a report or a log.
- Run every git command from the repo root.
- Do not change code, tests or config. Write no report file. Write only the plan's `## Decisions` and protect rows (ask first when the plan is `approved` or `done`, and add `Revised on <YYYY-MM-DD>: <what changed>` under its status; without a plan.md, keep them in the chat), the `ai-workspace/local/` line in `.gitignore` when the user approves, and, through maintain-context if it is installed, `ai-workspace/context/`, and, when the user approves, the credentials file under `ai-workspace/local/`. Keep the browser tool's files in a working folder outside the repo. Do not commit.

## Steps

1. **Find the changes.** Find the change folder, and read its `plan.md` from plan-change if there is
   one. The changes are what the user names: a commit id (`git diff <id>^ <id>`; for a root commit, `git show <id>`), a branch name
   (`git diff <base> <branch>`, with `<base>` from `git merge-base <default branch> <branch>`; ask for
   the default branch if unsure), or, by default, everything since the `Base commit:` in the newest `addendum-<N>.md` of the change folder (the highest N, as a number), if it has one, else in the
   folder's `plan.md`, if it has one, otherwise the uncommitted changes (`git diff HEAD`), plus, for the default only,
   untracked files from `git ls-files --others --exclude-standard -- . ':!ai-workspace'`. Add `-- . ':!ai-workspace'`
   to every diff: `ai-workspace/` is the change's own plan and addenda, not code. The scope documents are
   `plan.md` and every `addendum-<N>.md` whose `Base commit:` equals the scope's base commit; for a named commit
   or branch, all of them.
   The app must run that code: if the user named a commit or branch that is not checked out, ask them
   to check it out; never switch yourself. If there are no changes yet and the plan is approved, the
   changes are the files and symbols the plan's Context and Steps name.
2. **Trace to users.** For each changed file and symbol, follow its callers, and
   `ai-workspace/context/change-maps.md` if present, until you reach a page or flow a user can open in the web app.
   Note each in the Scope table of your scenario list. List a change no page reaches as "not reachable from the UI"; if that
   leaves no scenario, ask the user to approve the `not-applicable` classification and record it in
   the plan's Decisions. Without a plan.md, keep it in the chat. If a path is unclear, ask.
3. **Write the scenarios.** Write the Scope table and the scenarios in the chat, in the format of the
   [report template](report-template.md); save nothing. Without a plan.md, ask the user for each scenario's Given, When and
   Then, one at a time, and write them as given. Otherwise add:
   - from the scope documents: each Given/When/Then scenario a user can see in the browser, as written,
     in the plan's "User stories and tests" and in each addendum's Tests. List
     the others in Scope as "not visible in the browser".
   - Regression: one scenario for each flow from step 2 that no scenario above covers. Take its Then
     from the plan's "Existing behaviour to protect" row for that flow, or an addendum's Tests. If neither has a row for
     it, never infer it from the code: Ask the user what the flow should do, and
     add it to the plan as a protect row. Without a plan.md, keep it in the chat.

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
   - Check the app's port is free; if something already listens there, ask the user. Start the app so it
     keeps running after the command returns, for example
     `nohup <command> > <working folder>/app.log 2>&1 & echo $! > <working folder>/app.pid`, and wait until
     its URL responds. Note its port: [Clean up](#clean-up) stops the app by it.
   - [Log in](#login) if a scenario needs a logged-in user.
5. **Run each scenario.** Run every scenario in your list, one at a time, in order. For each:
   1. Do its setup outside the UI, if any, by its documented route.
   2. Open a fresh session (`agent-browser open <URL>`), loading the login state unless the Given
      says the user is logged out. Do each When as a user would. Take a snapshot to read the screen
      (`agent-browser snapshot -i`).
   3. Mark it pass when the screen matches the Then, fail when it does not or a When step cannot be
      done as written, blocked when the Given cannot be reached. On a failure, retry once from a
      fresh session.
   4. While you run it, also note as observations: loading, empty and error states you meet,
      console errors, and the same flow at a mobile-size viewport. Use `agent-browser --help` for
      the commands; if the tool has none, say so. Observations never fail a scenario.
   5. State its result in the chat before starting the next one.
6. **Off-script pass.** After the last scenario, spend a short, time-boxed effort (about 10
   minutes) on user-like exploration of the changed pages: back, refresh, cancel, invalid input,
   empty fields. Report what you find as observations. They never fail the run.
7. **Report.** [Clean up](#clean-up). If you learned how to start the app, its URL, environment or a
   setup route, record it, never a secret: if the maintain-context skill is installed and `ai-workspace/context/README.md` exists, in the "Run
   and test" section of `ai-workspace/context/README.md` (follow only its steps 1-4 and 6); otherwise in your report.
   Report in the chat in the format of the [report template](report-template.md): the scope verified,
   the summary, the severity table, each scenario's result and the observations. Tell the user how many
   scenarios passed, failed and were blocked, and each failure in one line. Report any blocked scenario
   as `blocked`, never as successful verification. Fixing is implement-change's job; the user asks for
   it. Do not start another skill yourself. Do not change code. Do not commit.

Next: review-change (the user decides; skip it if it is not available)

## Clean up

Do this however the run ends: after the last scenario, and also when a scenario is blocked, the user stops
the run or a step is declined. Close the browser. Stop the app: `npm run dev` and similar commands start child
processes, so `kill` of the saved PID is not enough; run `kill $(lsof -ti tcp:<port> -sTCP:LISTEN)`, which stops only what listens on the
app's port (skip it if that prints nothing; a browser connected to the port is not a listener) (you checked it was free before starting), then `kill $(cat <working folder>/app.pid)` if that process is
still alive. Delete the working folder and any saved login state: it holds session tokens.

## Login

- **If `ai-workspace/local/agent-account.md` does not exist**, the user logs in. Open the login page in a visible
  browser (`agent-browser open <login URL> --headed`), ask the user with your ask-the-user tool to
  log in there and tell you when done, then run `agent-browser state save <working folder>/login-state.json`
  and `agent-browser close`. Load it in each scenario's session with `agent-browser state load <file>`. It is deleted at the end of each run, so the user logs in again each run.
- **If `ai-workspace/local/agent-account.md` exists**, log in with its email and password on the
  login page, save and load the state as above, and do not ask the user. To create it, ask the user
  for the account's email and password and keep them in that file. Before writing, run
  `git check-ignore -q ai-workspace/local/agent-account.md`. If that fails, ask the user whether to
  add `ai-workspace/local/` to `.gitignore`, add it if they agree, and run the check again. Write
  nothing unless the path is ignored.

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

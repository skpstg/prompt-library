---
name: verify-change
description: Verify a change the way its real consumer uses it, on the developer's local machine - a web app like a user in a real browser, an HTTP API with real requests. Scopes the uncommitted changes, or the commit or branch you name, and the plan from plan-change if there is one. Classifies each change by its consumer and asks you to confirm. Writes the scenarios (the plan's Given/When/Then plus a regression scenario for every flow the changed code reaches, taken from the plan's protect rows), runs each with agent-browser or curl, then a short off-script pass. A change no supported mode reaches (CLI, library, job and others) is reported blocked, not verified, with a manual checklist, until you run the checklist and paste the output (user-run). Reports the results and a severity table in the chat and writes no report file. Reports failures; never fixes them. Use when asked to verify, QA, acceptance-test or test a change like a user or a client.
metadata:
  owner: skpstg
  version: 1.0.0
  status: tested
  last_verified: "2026-11-23"
---

## When to use

- After changing a web app (or a locally served static site) or an HTTP API, usually with implement-change,
  to check the change works for its consumer: a user in a real browser, or a client sending real requests.
- After any other change, to classify it and report honestly what was not verified.

## When NOT to use

- For a change with no consumer at all, such as docs only. Record `not-applicable` as the
  completion-evidence rules say.
- To fix what fails. That is implement-change's job, when the user asks for it.
- To write or run automated tests. That is part of implement-change.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Repo root: `AGENTS.md` and `ai-workspace/` live at the git root, found with `git rev-parse --show-toplevel`, even when the session starts in a package or subfolder. Outside a git repo, stop and ask. If you may not write at the root, say so and suggest starting the session at the repo root.
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill never creates it.
- Follow the [completion-evidence rules](completion-evidence.md). A blocked scenario cannot satisfy verification. Nor can an empty scenario list, unless Not verified lists at least one change and every checklist there has a `user-run` pass (step 5).
- Each scenario runs in one mode, set by its consumer: `browser` or `API`. An API request never stands in for a browser scenario: a scenario a user sees in the browser runs in the browser only.
- **Act like a user** in a browser scenario. Test only through `agent-browser`: clicks, typing, key presses, scrolling, back and refresh. Find elements by their visible text, label or role, never by CSS or XPath selectors or `data-testid`. Reach pages by clicking; do not type a deep URL the scenario does not give you. Never run JavaScript in the page (`agent-browser eval`), read its HTML, or call the app's API. Do not fall back to HTTP requests, scripts or reading the database to check a result. Judge a result only by what is on screen: the page, its text and its accessibility snapshot.
- **Call it like a client** in an API scenario. Send each When as a real HTTP request with `curl` to the running app, through its public routes only, as the API's consumer would. Judge the Then by the response's status code, headers and body, and an effect (data saved, changed or deleted) only through another public request, never the database, logs or the app's internals. The expected result comes from the scenario's Then, never from the code or a response.
- Refuse to run against anything that is not a local address (`localhost`, `127.0.0.1`, `::1`); this holds for every request URL. Never test against production or a shared environment. These limits are for what you run; a `user-run` API scenario (step 4) is run by the user, never by you.
- Before a step that runs code (a reproduction, a test, a check, the app), check it can run here. If it cannot, never skip it silently: say what is missing and ask the user to choose: you run it in an environment `ai-workspace/context/environments.md` names, by its documented command (offer this only when that file names one; ask every time; never production; never a step another rule of this skill keeps local); the user runs the exact commands you give and pastes the output, which you judge against the expected result; or stop, and the step is not verified. Record the choice in the plan's `## Decisions`, or the addendum's (in the chat while there is no `plan.md`), with a short result: the command, where it ran, who ran it, pass or fail and the lines that show it, secrets as `<redacted>`, never the full output. Report where each such step ran, the exact commands and the output. What nobody ran is not verified; a statement with no output is not evidence.
- Write no password anywhere else than the file in [Login](#login), except when the user gives it in the chat for that file. Not in the plan, a report or a log. Keep an API token only in the working folder. Show any token or password in a request or response as `<redacted>`.
- Run every git command from the repo root.
- Do not change code, tests or config. Write no report file. Write only the plan's `## Decisions` and protect rows (ask first when the plan is `approved` or `done`, and add `Revised on <YYYY-MM-DD>: <what changed>` under its status; without a plan.md, keep them in the chat), the `ai-workspace/local/` line in `.gitignore` when the user approves, and, through maintain-context if it is installed, `ai-workspace/context/`, and, when the user approves, the credentials file under `ai-workspace/local/`. Keep the browser tool's files and saved responses in a working folder outside the repo. Do not commit.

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
2. **Classify each change by its consumer.** For each changed file and symbol, follow its callers, and
   `ai-workspace/context/change-maps.md` if present, until you reach what uses it from outside the code:
   - `browser`: a page or flow a user opens in the web app, or in a locally served static site
   - `HTTP API`: a route a client calls on the app's HTTP API
   - another kind, such as a CLI, library, job, worker, native app or infrastructure: not verified here
   - none: nothing uses it, such as docs only

   Note each in the Scope table of your scenario list with its consumer and the evidence (the caller
   chain, page or route). If a change's consumer is unclear, ask; never skip it or call it `not-applicable`.
   Show the table and ask the user to confirm the classification. A change with no consumer is
   `not-applicable` only when the user approves it, with the reason, recorded in the plan's Decisions.
   Without a plan.md, keep it in the chat.
3. **Write the scenarios.** Write the Scope table and the scenarios in the chat, in the format of the
   [report template](report-template.md); save nothing. Without a plan.md, ask the user for each scenario's Given, When and
   Then, one at a time, and write them as given. Otherwise add:
   - from the scope documents: each Given/When/Then scenario a user can see in the browser or a client
     can observe through the HTTP API, as written, in the plan's "User stories and tests" and in each
     addendum's Tests, with its mode. List the others in Scope as "not visible to a consumer".
   - Regression: one scenario for each browser or HTTP API flow from step 2 that no scenario above covers. Take its Then
     from the plan's "Existing behaviour to protect" row for that flow, or an addendum's Tests. If neither has a row for
     it, never infer it from the code: Ask the user what the flow should do, and
     add it to the plan as a protect row. Without a plan.md, keep it in the chat.
   - Not verified: for each change of another kind, a manual checklist of what a user would run and
     what they should see, taken from the scope documents or the protect rows; if neither has it, ask
     the user. Never run it yourself. Each makes the outcome `blocked` until the user has run it (step 5).

   For a Given a user cannot set up through the UI, such as seed data, ask how to set it up and
   record the documented route under "Setup outside the UI".
4. **Prepare.**
   - For browser scenarios, check `command -v agent-browser`. If it is missing, show the user
     `npm install -g agent-browser` then `agent-browser install` (downloads Chrome for Testing).
     Run them only after the user approves. Do not fall back to anything else.
   - For API scenarios, check `command -v curl`. If it is missing, the API scenarios are `blocked`;
     install nothing.
   - Create a working folder outside the repo with `mktemp -d`. Run every browser command and request from it.
     Set `AGENT_BROWSER_SESSION=<name>` so the session stays separate.
   - Find how to start the app in `ai-workspace/context/README.md` "Run and test", the README and
     the package manifests. Ask if unclear. Confirm the URL is a local address.
   - Check the app's port is free; if something already listens there, ask the user. Start the app so it
     keeps running after the command returns, for example
     `nohup <command> > <working folder>/app.log 2>&1 & echo $! > <working folder>/app.pid`, and wait until
     its URL responds. Note its port: [Clean up](#clean-up) stops the app by it.
   - If the app cannot start here, follow the "check it can run here" bullet of Rules, within these limits: you
     never run a scenario anywhere else; an API scenario may be `user-run` (give the user the exact `curl`
     commands, with a placeholder for any secret, to run where the app runs, never production, and judge the
     output they paste against the Then); a browser scenario that cannot run here stays `blocked`.
   - [Log in](#login) if a scenario needs a logged-in user or client.
5. **Run each scenario.** Run every scenario in your list, one at a time, in order. For each:
   1. Do its setup outside the UI, if any, by its documented route.
   2. In a browser scenario, open a fresh session (`agent-browser open <URL>`), loading the login state unless the Given
      says the user is logged out. Do each When as a user would. Take a snapshot to read the screen
      (`agent-browser snapshot -i`). In an API scenario, send each When with `curl -sS -i`, adding the
      token unless the Given says the client is logged out, and check each effect with another public request.
      Read a token or a body holding a secret from a file in the working folder
      (`-H @<working folder>/auth-header`, `--data @<working folder>/login.json`): a secret is never in a command.
   3. Mark it pass when the screen, or the response and its effects, match the Then, fail when they do not or a When step cannot be
      done as written, blocked when the Given cannot be reached. On a failure, retry once from a
      fresh session.
   4. While you run a browser scenario, also note as observations: loading, empty and error states you meet,
      console errors, and the same flow at a mobile-size viewport. Use `agent-browser --help` for
      the commands; if the tool has none, say so. Observations never fail a scenario.
   5. State its result in the chat before starting the next one.

   Then, for each change under Not verified, ask the user whether they will run its checklist now. If
   they will, give the exact commands and judge the output they paste against the checklist's "what to see":
   `pass` or `fail`, marked `user-run`. If they decline, or answer without the output, it stays `blocked`.
6. **Off-script pass.** After the last scenario, spend a short, time-boxed effort (about 10
   minutes) on user-like exploration of the changed pages: back, refresh, cancel, invalid input,
   empty fields; and of the changed routes: missing or invalid fields, a wrong method, no token.
   Report what you find as observations. They never fail the run.
7. **Report.** [Clean up](#clean-up). If you learned how to start the app, its URL, environment or a
   setup route, record it, never a secret: if the maintain-context skill is installed and `ai-workspace/context/README.md` exists, in the "Run
   and test" section of `ai-workspace/context/README.md` (follow only its steps 1-4 and 6); otherwise in your report.
   Report in the chat in the format of the [report template](report-template.md): the scope verified,
   the summary, the severity table, each scenario's result, what was not verified and the observations. Tell the user how many
   scenarios passed, failed and were blocked, and each failure in one line. Report any blocked scenario,
   and every change under Not verified whose checklist the user did not run with pasted output, as `blocked`,
   never as successful verification. Say where each result ran: here or `user-run`. Fixing is implement-change's job; the user asks for
   it. Do not start another skill yourself. Do not change code. Do not commit.

Next: review-change (the user decides; skip it if it is not available)

## Clean up

Do this however the run ends: after the last scenario, and also when a scenario is blocked, the user stops
the run or a step is declined. Close the browser. Stop the app: `npm run dev` and similar commands start child
processes, so `kill` of the saved PID is not enough; run `kill $(lsof -ti tcp:<port> -sTCP:LISTEN)`, which stops only what listens on the
app's port (skip it if that prints nothing; a browser connected to the port is not a listener) (you checked it was free before starting), then `kill $(cat <working folder>/app.pid)` if that process is
still alive. Delete the working folder and any saved login state or API token: they hold session tokens.

## Login

The first two bullets are for browser scenarios.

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
- **For an API scenario**, get a token through the app's public login request with the credentials in
  `ai-workspace/local/agent-account.md`, or ask the user for one in the chat. Keep it only in the working folder.
  Write the login body to `<working folder>/login.json` with your file tool and send it with
  `--data @<working folder>/login.json`; write the token's header to `<working folder>/auth-header` and send it
  with `-H @<working folder>/auth-header`.

## Severity

| Severity | Meaning |
|---|---|
| Critical | A scenario fails and the user or client cannot finish the flow, or data is lost or wrong |
| Major | A scenario fails but the user can finish by another route |
| Minor | An observation: friction or a cosmetic issue. Never fails a scenario or the run |

## Known failure modes

- Checking a browser result with an API call or a database query when the browser is awkward.
- Taking an API scenario's expected result from the response or the code instead of its Then.
- Recording a CLI, library or job change as `not-applicable` instead of not verified.
- Marking a check `pass` on the user's word, without the output they pasted.
- Skipping a step that cannot run here without saying what is missing.
- Writing a regression Then from what the code does instead of the plan's protect row.
- Typing a deep URL or running JavaScript in the page to get past a hard-to-find control.
- Letting an observation fail the run, or skipping the observations to save time.

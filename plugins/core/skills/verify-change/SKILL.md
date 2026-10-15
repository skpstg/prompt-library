---
name: verify-change
description: Verify a change to a web app the way a user would, in a real browser. Scopes the branch's changes since the default branch plus uncommitted ones, and the plan from plan-change if there is one. Writes a test plan of Given/When/Then scenarios, including a regression scenario for every user flow the changed code reaches, and gets it approved. Then runs each scenario through a code-blind tester subagent and records each result, with screenshots, in plans/<slug>-verification.md. Reports failures; never fixes them. Use when asked to verify, QA, acceptance-test or test a change like a user.
metadata:
  owner: skpstg
  status: draft
---

## When to use

- After changing a web app, usually with [implement-change](../implement-change/SKILL.md), to check
  the change works for a user in a real browser.

## When NOT to use

- For anything that is not a web app.
- To fix what fails. Failures go back to [implement-change](../implement-change/SKILL.md) as a
  re-plan.
- To write or run automated tests. That is part of implement-change.

## Rules

- Follow the "No assumptions" and "Certainty" rules in the
  [writing rules](../update-codebase-docs/writing-rules.md).
- Never make a decision yourself. When something is unclear or you would have to choose, stop and
  ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer.
- Run only the scenarios in the test plan. Do not explore beyond them.
- Test only through a browser tool, such as Playwright MCP, Chrome DevTools MCP or Claude in
  Chrome. Do not fall back to HTTP requests, scripts or reading the database to check a result.
- Never test against production.
- Never write a password or other secret into the test plan.
- Do not change code, tests or config. Write only the test plan, its screenshots and the link to it
  in the plan. Do not commit.

## Steps

1. **Find the changes.** Find the repo's default branch (ask if unsure) and its base:
   `git merge-base <default branch> HEAD`. The changes are `git diff <base>`, which covers commits
   on the branch and uncommitted changes, plus untracked files from
   `git ls-files --others --exclude-standard`. If a `plans/<slug>.md` from
   [plan-change](../plan-change/SKILL.md) covers this change, read it. If more than one might,
   ask which.
2. **Trace to users.** For each changed file and symbol, follow its callers, and
   `docs/change-maps.md` if present, until you reach a page or flow a user can open in the web app.
   Record each in Scope. List a change no page reaches as "not reachable from the UI". If a path is
   unclear, ask.
3. **Write the test plan.** If there is no plan, ask the user for a short kebab-case slug. Start
   `plans/<slug>-verification.md` from the [test plan template](test-plan-template.md), asking
   before overwriting an existing file. Add:
   - from the plan: each Given/When/Then scenario a user can see in the browser, as written. List
     the others in Scope as "not visible in the browser".
   - Regression: one scenario for each flow from step 2 that no plan scenario covers. Write its
     Given and When. Ask the user for the expected outcome of each, one at a time, and write it as
     the Then.

   For a Given a user cannot set up through the UI, such as seed data or a test account, ask how
   to set it up and record the documented route under "Setup outside the UI". Link it from
   `plans/<slug>.md`, if there is one, on the line after its Status.
4. **Get approval.** Tell the user the test plan's path and summarise its scope and scenarios. Ask
   them to approve it or say what to change. Revise until they explicitly approve, then set its
   status to `approved on <YYYY-MM-DD>`.
5. **Prepare.**
   - Check you have a browser tool. If not, stop and tell the user to install one. Do not fall back
     to anything else.
   - Find how to start the app in `docs/README.md`, the README and the package manifests. Ask if
     unclear. Ask which environment and test account to use, and confirm it is not production.
   - Start the app and wait until its URL responds. Fill in Environment.
   - Check you can delegate to a subagent that has your browser tool. If you cannot, set
     `Tester: main agent (not code-blind)` and follow [tester.md](tester.md) yourself.
6. **Run each scenario.** Send scenarios one scenario at a time, in order. For each:
   1. Do its setup outside the UI, if any, by its documented route.
   2. Send a new subagent the full text of [tester.md](tester.md), and only the scenario's
      Given/When/Then, the app's URL, the test account and the screenshot folder
      `plans/<slug>-verification/`. Nothing about the code or the diff.
   3. Write its result into the test plan after each scenario, before starting the next one. If you
      could not send it, for example because its setup failed, mark it blocked with the reason.
7. **Report.** Stop the app. Fill in Summary and set the status to `run on <YYYY-MM-DD>`. Tell the
   user the test plan's path, how many scenarios passed, failed and were blocked, and each failure
   in one line. Failures go back to [implement-change](../implement-change/SKILL.md) as a re-plan.
   Do not change code. Do not commit.

## Known failure modes

- Checking a result with an API call or a database query when the browser is awkward.
- Writing a regression Then from what the code does instead of what the user said.
- Giving the tester hints from the code, such as selectors or internal names. It is then no longer
  code-blind.

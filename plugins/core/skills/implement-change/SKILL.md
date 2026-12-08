---
name: implement-change
description: Implement a change test first, from an approved plan in ai-workspace/changes/<change>/plan.md (made with plan-change or not; with no plan it asks you for the change and records it). Adds the tests that protect existing behaviour and sees them pass, adds the new tests and sees them fail for the stated reason, then changes the code one plan step at a time under checkable code rules, ticking each step. Ends with one self-review pass and a run of every static check and test the repo has. Records any later change in addendum-<N>.md (verification or review feedback, a change of direction, anything else) and does it the same way, with a reproducing test first. Never assumes; asks the user about any choice the plan and the code's conventions do not settle and records the answer in the plan. Does not commit. Use when asked to implement, build or fix something, or to change it further after verification or review.
metadata:
  owner: skpstg
  version: 1.0.0
  status: tested
  last_verified: "2026-11-23"
---

## When to use

- To implement a change, with a plan the user approved (from plan-change or any other source) or with none.
- To change such a change further once its plan is done. See [Addenda](#addenda).

## When NOT to use

- To commit, push or open a PR. The user asks for that when they are satisfied.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Repo root: `AGENTS.md` and `ai-workspace/` live at the git root, found with `git rev-parse --show-toplevel`, even when the session starts in a package or subfolder. Outside a git repo, stop and ask. If you may not write at the root, say so and suggest starting the session at the repo root.
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. Create it only when there is no plan yet (see "Before starting"), after asking for the ticket ID (offer the one in the branch name).
- Follow the [code rules](code-rules.md) for every changed line, and change only what the plan's Steps name, with the least code that works.
- Write unit and integration tests only. A scenario that needs a real browser is left to a browser check (verify-change, if you use it); say so in the report.
- Never edit, skip or loosen a test to make it pass, unless the plan or its addendum lists it under "Existing tests to update".
- Before a step that runs code (a reproduction, a test, a check, the app), check it can run here. If it cannot, never skip it silently: say what is missing and ask the user to choose: you run it in an environment `ai-workspace/context/environments.md` names, by its documented command (offer this only when that file names one; ask every time; never production; never a step another rule of this skill keeps local); the user runs the exact commands you give and pastes the output, which you judge against the expected result; or stop, and the step is not verified. Record the choice in the plan's `## Decisions`, or the addendum's (in the chat while there is no `plan.md`), with a short result: the command, where it ran, who ran it, pass or fail and the lines that show it, secrets as `<redacted>`, never the full output. Report where each such step ran, the exact commands and the output. What nobody ran is not verified; a statement with no output is not evidence.
- Run every git command from the repo root.
- Do not commit.

## Before starting

1. Find the change folder, as the Rules say, and read its `plan.md`.
   - If its status is `approved on <YYYY-MM-DD>` or `done on <YYYY-MM-DD>`, use it.
   - If there is a plan that is not approved, show it to the user and ask them to approve it or say
     what to change.
   - If there is no `plan.md`, do not stop. Ask the user for the change: what to build or fix,
     the expected behaviour for the normal case, edge cases and errors, what must stay as it is, and
     what is out of scope. Read the code involved, show the user each viable approach with its
     evidence and trade-offs, and ask the user to choose the approach, even when you found only one.
     Write the Steps as `- [ ] <file: symbol, and the tests it needs>` items, one per change. Create the folder if there is none, asking for the ticket ID, and write
     their answers to `plan.md`. Start it with a `# <title>` line, `Status: draft` and
     `Mode: <feature | bugfix | refactor | config | docs>` and `Size: quick`, then `## Problem`, `## Done when` and
     `## Out of scope`, a short `## Context` (the code involved and every other place the same rule lives),
     then the headings the Steps read: `## User stories and tests`
     (each scenario as Given/When/Then, with its test and "Fails today because"),
     `### Existing behaviour to protect`, `### Existing tests to update`, `## Steps`,
     `## Decisions` and `## Stop and re-plan if`. Set its status to `approved on <YYYY-MM-DD>`
     only after the user confirms it.
2. Read the code the plan's Context names, and `ai-workspace/context/README.md` with the docs it indexes that
   touch this change, if they exist.
3. Find every static check and test the repo has: test suites, linters, type checkers, formatter
   checks, build. Look in the package manifests, build files, CI config and pre-commit config. If
   how to run one is unclear, ask.
4. Run `git status`. If `plan.md` has a `Base commit:` line, keep it. Otherwise, if
   `git status --porcelain -- . ':!ai-workspace'` lists anything, ask the user to commit or stash it and
   wait. Then write `Base commit: <output of git rev-parse HEAD>` under its status line. Run every check found in
   step 3 and record the result. For a check or test that cannot run here, now or in any step below, follow
   the "check it can run here" bullet of Rules. If anything fails before you change a line, show the user and ask
   how to proceed; record an accepted failure in the plan's `## Decisions`.

## Steps

Follow the plan's Steps in order. After each step, run the tests it names. Do not start the next step
until they pass, and tick the step in `plan.md` when they do.

1. **Protect existing behaviour.** Add each test in "Existing behaviour to protect" and run it.
   Each must pass on today's code. If one fails, today's behaviour is not what the plan says:
   re-plan.
2. **Add the new tests.** Add one test per scenario, named after it; Given, When and Then become
   arrange, act and assert. Update each test in "Existing tests to update". Run them. Each must
   fail with the reason in its "Fails today because". If it fails for another reason, such as an
   import error or a broken fixture, fix the test. If it passes, re-plan.
3. **Change the code.** One plan step at a time. Before adding a function, search the repo for one
   that already does it and reuse it. Write the least code that makes the step's tests pass.
4. **Refactor.** Only if the plan has a refactoring step. One change at a time, with no change to
   behaviour or tests. The step's tests pass after each change.
5. **Self-review.** Only after the last step, in one pass. Check the full diff (`git diff <base commit> -- . ':!ai-workspace'` plus each untracked file from
   `git ls-files --others --exclude-standard -- . ':!ai-workspace'`; `ai-workspace/` is the change's own
   plan and reports, not code) against every [code rule](code-rules.md), using its Check column, and fix each rule
   that fails. If a rule cannot be fixed without a choice the plan does not settle, ask the user.
   Do not repeat the pass: a rule that still fails is listed in the report as open.
6. **Check everything.** Only after the last step, run every static check and test the repo has, as
   found in "Before starting", including the tests from step 1. All must pass, apart from failures
   the user accepted before you started, recorded in the plan's `## Decisions`. A check or test nobody ran
   has not passed: report it as not run and the change as `blocked`. Fix what your change broke here, inside this skill: a
   failure in this run is fixed here; it needs no addendum. If you cannot fix it after 3 attempts with
   no new information, stop and report. If the fix is not in the plan, re-plan.
7. **Report:** the base commit; per plan step, the files changed and each test's failing and then
   passing output; each check's exact command, where it ran and who ran it, exit code and observed output; every re-plan and the
   decision recorded; open rule failures; anything you noticed but did not change; and, under
   "Conventions followed", one line per convention followed, with the file you followed, so the user
   can overrule it. Follow the [completion-evidence rules](completion-evidence.md): state
   when the checks ran and map every plan scenario to its test and Then assertion. Include
   any baseline failure the user accepted, with its `## Decisions` entry. Missing required work or an
   unresolved decision cannot be reported as complete. Do not commit.

Next: verify-change (the user decides; skip it if it is not available)

## Addenda

When every step in `plan.md` is ticked and more code must change, for any reason (verification or
review findings, a change of direction, anything else), leave the plan as it is. Write
`addendum-<N>.md` in the change folder, N the highest N, as a number, plus 1 (1 if none), and work from it. A finding or
request the user gave you is the requirement; ask for the reason and what to change if you were not
told. If the plan still has unticked steps, [Re-plan](#re-plan) instead. Do "Before starting", but in step 4
write its Base commit line instead of asking for a commit or stash: if
`git status --porcelain -- . ':!ai-workspace'` lists anything, copy the newest earlier Base commit (that work is
still uncommitted); otherwise write `git rev-parse HEAD`. Diff against it in Step 5. Then write the
addendum:

```markdown
# Addendum <N>: <title>
Status: in progress | done on YYYY-MM-DD
Base commit: <written when the addendum starts>
Reason: <qa feedback | review feedback | change of direction | other: say what>

## What to change
<The user's request or the finding, in their words, and where it was found.>

## Tests
<Each as Given/When/Then with its test and "Fails today because". For a broken code rule: None.>

## Existing tests to update
<Each test whose assertion the change makes wrong, and why, or None. Ask the user before listing one.>

## Steps
- [ ] <file: symbol, and the tests it needs>

## Decisions
<Each choice you asked the user about, and the answer.>
```

1. If the change needs a file, behaviour or choice you cannot settle, ask the user.
2. Add an automated test that reproduces it and see it fail for the reason the addendum gives. If it
   is a plan scenario without a test, add that test. If it is a broken code rule, no test can
   reproduce it; go to step 3 with every test passing. If it passes, stop and ask the user: the finding
   may already be fixed or wrong. Update each test under "Existing tests to update".
3. Then fix the code, as in Steps 3, 5 and 6, ticking each step.
4. Report as in Step 7, per addendum instead of per plan step, and set its status to
   `done on <YYYY-MM-DD>`.

## Re-plan

Re-plan when anything in the plan's "Stop and re-plan if" happens, a test does not behave as the
plan says, or the work needs a file, behaviour or choice the plan does not cover.

1. Stop changing code.
2. Show the user what you found, with evidence, and every option, with your recommendation marked.
   Ask with your ask-the-user tool and wait for the answer.
3. Update the plan: record the decision in `## Decisions`, and change the affected sections, such
   as tests, Context, Steps, and Risks and rollback. Add a line under the status:
   `Revised on <YYYY-MM-DD>: <what changed>`.
4. Continue from the step that stopped.

## Known failure modes

- Choosing a name, an error type or where a helper goes when neither the plan nor an existing
  convention settles it. Ask.
- Making a failing test pass by changing the test instead of the code.
- Cleaning up code next to the change. It is out of scope unless the plan includes it.

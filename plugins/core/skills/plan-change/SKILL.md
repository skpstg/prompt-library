---
name: plan-change
description: Plan a bug fix, feature, refactor, config or docs change before any code changes, test first. Explores the code, records new facts in ai-workspace/context/, writes user stories with Given/When/Then scenarios and the failing and regression tests to add, gets them approved, then plans the steps with their dependencies, rollback and risks. The user decides what to build, what done means and which approach; never assumes. Proposes a size first: quick (one short plan, one approval) for a small change, full otherwise. Use when asked to plan a fix, a feature or any other change.
metadata:
  owner: skpstg
  version: 1.0.0
  status: tested
  last_verified: "2026-11-23"
---

## When to use

- Before changing code, config or docs, when the user wants an agreed plan first.

## When NOT to use

- To implement. This skill ends when the user approves the plan.
- To document a codebase without a change in mind. Use maintain-context.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Repo root: `AGENTS.md` and `ai-workspace/` live at the git root, found with `git rev-parse --show-toplevel`, even when the session starts in a package or subfolder. Outside a git repo, stop and ask. If you may not write at the root, say so and suggest starting the session at the repo root.
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill creates it, after asking for the ticket ID (offer the one in the branch name).
- In this skill the user also decides the direction and how to test it: ask about each, even when you are confident.
- Tests come first. Do not discuss code changes until the user approves the stories and tests; in `quick`, list them first and approve them with the approach in one ask.
- Always plan to refactor only after the tests that protect existing behaviour and the tests for the new behaviour are in place, and only if the user asked for it.
- Before a step that runs code (a reproduction, a test, a check, the app), check it can run here. If it cannot, never skip it silently: say what is missing and ask the user to choose: you run it in an environment `ai-workspace/context/environments.md` names, by its documented command (offer this only when that file names one; ask every time; never production; never a step another rule of this skill keeps local); the user runs the exact commands you give and pastes the output, which you judge against the expected result; or stop, and the step is not verified. Record the choice in the plan's `## Decisions`, or the addendum's (in the chat while there is no `plan.md`), with a short result: the command, where it ran, who ran it, pass or fail and the lines that show it, secrets as `<redacted>`, never the full output. Report where each such step ran, the exact commands and the output. What nobody ran is not verified; a statement with no output is not evidence.
- Do not change code, tests or config. Write only the change folder's `plan.md` and, through maintain-context if it is installed, `ai-workspace/context/`.

## Modes

| Mode | Use for | The plan adds or drops |
|---|---|---|
| `feature` | A new capability | Full template |
| `bugfix` | Wrong behaviour | Root cause with a reproduction; one scenario reproduces the bug |
| `refactor` | Structure changes, behaviour does not | "Existing behaviour to protect" is the core; no new scenarios; the refactor is the main step |
| `config` | Settings, build or infrastructure | Done when names the observable effect and the command that shows it; stories "None" |
| `docs` | Documentation only | Done when lists the docs and the check (paths and links resolve); tests "None" |

## Sizes

| Size | Propose when | Process |
|---|---|---|
| `quick` | The change touches one or two files, has no open product or design decision and needs no new dependency | Steps 1-4 with one short plan and one approval, then step 8 |
| `full` | Anything else | Steps 1-8 |

Quick drops sections and gates, never a Rule. In both sizes, reproduce a bug before naming its cause.
Whenever a quick criterion fails or the root cause is not verified, at the start or during the investigation (a decision is open, or the change spreads
to more than two files or a new dependency), tell the user which one, recommend `full` and ask; the user decides. For `full`, continue at step 4.

## Before starting

- If `ai-workspace/context/README.md` exists, read it and the docs it indexes that touch this change.
  Use them as the starting map. Verify any statement before the plan relies on it.
- If it does not exist and the maintain-context skill is installed, ask the user whether to run it
  first or plan without docs. If they choose maintain-context, follow it, then continue here. If it
  is not installed, plan without docs.

## Steps

1. **Understand the request.** Restate the problem in your own words: for a bug, what happens, what
   should happen and how to reproduce it; for a feature, who needs what and why. Ask the user to
   confirm it, what "done" means and what is out of scope. Ask the user to confirm the mode and the size:
   propose each with its reason, e.g. "bugfix, quick: one file, no open decision, no new dependency".
2. **Explore.** Read the code involved. Delegate an area to a subagent where the harness has one; it
   returns facts with evidence and its doubts, and writes nothing. Find:
   - for a bug, the root cause. Reproduce it by running the code or an existing test; if it cannot run here,
     follow the "check it can run here" bullet of Rules. If nobody ran it, the root cause is not verified:
     say so in the plan's Problem. A symptom is not a cause.
   - code to reuse, where new code belongs and the types to extend: fill the Context tables
   - every other place the same rule lives, and its callers (see `ai-workspace/context/change-maps.md` if present)
   - every existing behaviour the change touches, and the tests that cover each one, or "no test"
   - what else the change could break: data, APIs, other modules, deployment

   Note each verified, non-obvious fact that `ai-workspace/context/` is missing or gets wrong.
3. **Record the new facts.** If `ai-workspace/context/README.md` exists and the maintain-context
   skill is installed, follow only its steps 1-4 and 6 with them (not AGENTS.md or the close-out). Otherwise list them in your final report, and if
   `ai-workspace/context/README.md` does not exist, suggest maintain-context.
4. **Write the stories and tests.** In `quick`, keep only the sections the template names for
   `quick`; the split and the section approval below become one approval at the end of this step.
   Show the user the behaviours the change touches, split into those the requirement changes and
   those that must stay. In `full`, ask them to confirm the split. Then
   find the change folder, as the Rules say. If there is none, create it, asking for the ticket ID.
   Start its `plan.md` from the
   [plan template](plan-template.md), asking before overwriting an existing one. Fill in Problem,
   Done when, Out of scope and User stories and tests:
   - a user story for each capability; for a bug, a story for the correct behaviour
   - Given/When/Then scenarios for each story, covering the normal case, edge cases and errors.
     For a bug, one scenario reproduces it. Each scenario is one test that fails today.
   - for each behaviour that must stay and has no test, a test that passes on today's code
   - existing tests that assert behaviour the requirement changes, and their new expectation

   Describe tests by behaviour, not by implementation, so they hold whichever approach is chosen.
   In `full`, ask the user to approve this section and record the date in it.

   In `quick`, also fill Decisions, a short Context, Steps (ordered as step 6 says, for the approach
   you recommend) and Stop and re-plan if. Tell the user the plan's path; show the split, the stories
   and tests, then each viable approach with its evidence (if only one, say why the others fail);
   and ask the user to approve them and the plan in one ask. Revise until they explicitly approve, then set
   the status to `approved on <YYYY-MM-DD>`, record the date in User stories and tests, and go to
   step 8.
5. **Choose the direction.** Show the user each viable approach with its evidence, trade-offs and
   what it touches, and ask them to choose. If you found only one, say why the others fail and ask
   them to confirm it.
6. **Finish the plan:** Decisions, Context, Steps, Risks and rollback, Stop and re-plan if. Order
   the steps: add the tests that protect existing behaviour and run them to see them pass; add the
   new tests and run them to see them fail for the expected reason; then change the code. Make each
   code step a vertical slice that can be verified on its own, with its dependencies and its own
   rollback. Refactoring, if the user asked for it, comes last with every test passing. Every
   statement is a verified fact with evidence or a decision the user made. If writing the plan
   raises a choice the user has not made, stop and ask.
7. **Get approval.** Tell the user the plan's path and summarise it. Ask them to approve it or say
   what to change. Revise until they explicitly approve, then set its status to
   `approved on <YYYY-MM-DD>`.
8. **Report:** the plan's path, the docs you changed, and any facts you listed for later.
   Do not implement. Do not commit.

Next: implement-change (the user decides; this skill ends at the approved plan)

## Known failure modes

- Treating a choice that shapes the change as cheap or obvious. If it is on the ask list in the
  "Ask first, decide little" bullet of Rules, ask.
- Writing tests against the planned implementation instead of the behaviour, so they must be
  rewritten when the approach changes.

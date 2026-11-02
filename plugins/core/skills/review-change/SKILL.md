---
name: review-change
description: Review a change's code before it is committed or merged. Scopes the branch's changes since the default branch plus uncommitted ones, and the plan from plan-change if there is one. A reviewer checks the code does what the plan says and passes every shared code rule, verifies each finding, and reports tagged findings ([Blocker], [Suggestion], [Question], [Nit]), a pass/fail row per rule and a verdict in the chat, saved per round in the change folder. Only objective failures block, so a review ends. Never fixes anything. Use when asked to review or code-review a change, branch or diff.
metadata:
  owner: skpstg
  status: draft
---

## When to use

- After a change, usually after implement-change and verify-change, to review its code before it is
  committed or merged.

## When NOT to use

- To fix the findings. The user decides what to do with them, for example fixing them with
  implement-change.
- For style a linter or formatter catches.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill never creates it.
- Round N is the newest `round-<N>/` folder, or the next number if that folder already holds the file you are writing. The first round is `round-1/`.
- Review against the [code rules](code-rules.md). Do not add rules of your own.
- Report in the chat. If the change has a folder, also save the report as its `round-<N>/review.md`. Write no other file, create no GitHub issues, and post no PR comments unless the user then asks. Do not change code. Do not commit.

## Steps

1. **Find the changes.** Find the repo's default branch (ask if unsure) and its base:
   `git merge-base <default branch> HEAD`. The changes are `git diff <base>`, which covers commits
   on the branch and uncommitted changes, plus untracked files from
   `git ls-files --others --exclude-standard`. Count the changed lines: added plus removed lines
   from `git diff --numstat <base>`, plus the lines of each untracked file. Find the change folder,
   and use its `plan.md` if there is one (from plan-change or any other source).
2. **Review.** Delegate to a subagent where the harness has one. Send it the full text of
   [reviewer.md](reviewer.md), of the [code rules](code-rules.md) and of the [completion-evidence rules](completion-evidence.md), the base commit and
   the plan's path, if there is one. Nothing else. Where the harness has none, follow reviewer.md
   yourself and set `Reviewer: main agent (not independent)` in the report.
3. **Decide the verdict.** Follow the [completion-evidence rules](completion-evidence.md).
   `REQUEST_CHANGES` if there is any `[Blocker]`. Otherwise `COMMENT` if there is any `[Question]`,
   required work was not checked, or required evidence is missing or out of date. Only a complete,
   current review with no unresolved Blocker or Question is `APPROVE`. Classify irrelevant
   exclusions as `not-applicable` with the reason; never infer that missing review work is
   irrelevant.
4. **Report.** Write the review in the chat in this format, with findings grouped by file and most
   severe first:

   ````markdown
   ## Verdict: APPROVE | REQUEST_CHANGES | COMMENT
   - Size: <N> changed lines, <focused | over 400: consider splitting it>
   - Plan: <ai-workspace/changes/<change>/plan.md | none>
   - Reviewer: <subagent | main agent (not independent)>
   - Covers: <HEAD commit>; files changed since: <none | the files>
   - Requirements checked: <each plan scenario, its test and assertion, and the result>
   - Traced: <from the reviewer, or None>
   - Callers checked: <from the reviewer, or None>
   - Not checked: <each work item, required | not-applicable, and the reason; or None>
   - Question resolutions: <each explicit user resolution, or None; unresolved means COMMENT>

   <2–3 sentences: what the change does well and the main concerns.>

   ## Rules
   | Rule | Result | Where |
   |---|---|---|
   | 1 | PASS | |
   | 2 | FAIL | `path/to/file.ext`: `symbol` |
   | 3 | n/a: <reason> | |

   ## Findings

   ### `path/to/file.ext` (lines X-Y)
   **[Tag] <issue>**
   *Reasoning:* <reasoning>
   *Suggested change:* <for a [Blocker], the before and after as code blocks>
   ````

   One row per code rule. Write "No findings" when there are none. If the change has a folder, save
   the same text as `round-<N>/review.md`, with N as the Rules say. Every `[Suggestion]`
   and `[Nit]` stays in the report for the user to decide.

Next: maintain-context (the user decides; skip it if it is not available)

## When a review ends

- Only an objective failure is a `[Blocker]`: see reviewer.md. Everything else is a `[Suggestion]`,
  a `[Question]` or a `[Nit]` and never blocks.
- First review: report every Blocker at once, so one fix pass covers them. Do not hold any back.
- Re-review after the fixes: re-check the earlier Blockers and the code the fixes changed, and
  raise nothing new on code the fixes did not touch.
- No Blocker and no unresolved Question left: `APPROVE`. A Blocker left after the loop's 2 rounds
  goes to the user. It is never approved.

## The loop

The 2-round limit applies only when implement-change, verify-change and review-change are all available and run as a loop on one change. Each `[Blocker]`, and each `[Question]` the user answers with a change, goes back to implement-change as a feedback item. A round is one hand-off of feedback items to implement-change; the first verify and review run is not a round. At most 2 rounds. If failures remain after round 2, hand it to the user: what still fails and why. A missing result, a blocked scenario or an unanswered Question never means approval. Outside a loop, report the failures to the user and stop; do not start another skill yourself.

## Known failure modes

- Flagging code the change did not touch.
- Reporting a finding the reviewer could not support with evidence.
- Flagging an alternative that works as well as the current code.
- Turning a doubt about intent into a `[Blocker]` instead of a `[Question]`.
- Making a taste or structure point a `[Blocker]`, which makes reviews loop.

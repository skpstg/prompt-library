---
name: review-change
description: Review a change's code before it is committed or merged. Scopes the uncommitted changes, or the commit or branch you name, and the plan from plan-change if there is one. A reviewer checks the code does what the plan says and passes every shared code rule, verifies each finding, and reports tagged findings ([Blocker], [Suggestion], [Question], [Nit]), a pass/fail row per rule and a verdict in the chat, in the chat only. Only objective failures block, so a review ends. Never fixes anything. Use when asked to review or code-review a change, branch or diff.
metadata:
  owner: skpstg
  version: 1.0.0
  status: tested
  last_verified: "2026-11-23"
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
- Repo root: `AGENTS.md` and `ai-workspace/` live at the git root, found with `git rev-parse --show-toplevel`, even when the session starts in a package or subfolder. Outside a git repo, stop and ask. If you may not write at the root, say so and suggest starting the session at the repo root.
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill never creates it.
- Review against the [code rules](code-rules.md). Do not add rules of your own.
- Run every git command from the repo root.
- Report in the chat. Write no file, create no GitHub issues, and post no PR comments unless the user then asks. Do not change code. Do not commit.

## Steps

1. **Find the changes.** Find the change folder, and use its `plan.md` if there is one (from
   plan-change or any other source). The changes are what the user names: a commit id (`git diff <id>^ <id>`; for a root commit, `git show <id>`), a branch name
   (`git diff <base> <branch>`, with `<base>` from `git merge-base <default branch> <branch>`; ask for
   the default branch if unsure), or, by default, everything since the `Base commit:` in the newest `addendum-<N>.md` of the change folder (the highest N, as a number), if it has one, else in the
   folder's `plan.md`, if it has one, otherwise the uncommitted changes (`git diff HEAD`), plus, for the default only,
   untracked files from `git ls-files --others --exclude-standard -- . ':!ai-workspace'`. Add `-- . ':!ai-workspace'`
   to every diff: `ai-workspace/` is the change's own plan and addenda, not code. The scope documents are
   `plan.md` and every `addendum-<N>.md` whose `Base commit:` equals the scope's base commit; for a named commit
   or branch, all of them. Count the changed lines:
   added plus removed lines from `git diff --numstat` with the same arguments (count a binary file as 0 lines), plus the lines of each
   untracked file.
2. **Review.** Delegate to a subagent where the harness has one. Send it the full text of
   [reviewer.md](reviewer.md), of the [code rules](code-rules.md) and of the [completion-evidence rules](completion-evidence.md), the base and head
   (read a file at a commit or branch that is not checked out with `git show <head>:<path>`) and the
   paths of the scope documents, if there are any. Nothing else. Where the harness has none, follow reviewer.md
   yourself and set `Reviewer: main agent (not independent)` in the report. If the reviewer returns a Question block,
   ask the user its question, then run the review again with the answer; decide no verdict before that.
3. **Decide the verdict.** Follow the [completion-evidence rules](completion-evidence.md).
   `REQUEST_CHANGES` if there is any `[Blocker]`. Otherwise `COMMENT` if there is any `[Question]`,
   required work was not checked, or required evidence is missing. Only a complete,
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
   - Scope: <uncommitted | commit <id> | branch <name>>, base <commit>
   - Requirements checked: <each scenario of the scope documents, its test and assertion, the result and where it ran>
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

   One row per code rule. Write "No findings" when there are none. Every `[Suggestion]`
   and `[Nit]` stays in the report for the user to decide.

Next: maintain-context (the user decides; skip it if it is not available)

## When a review ends

- Only an objective failure is a `[Blocker]`: see reviewer.md. Everything else is a `[Suggestion]`,
  a `[Question]` or a `[Nit]` and never blocks.
- First review: report every Blocker at once, so one fix pass covers them. Do not hold any back.
- Re-review after the fixes: re-check the earlier Blockers (this session's, or the ones the user names) and the code the fixes changed, and
  raise nothing new on code the fixes did not touch.
- No Blocker and no unresolved Question left: `APPROVE`. A Blocker left is never approved.

## After the review

Report the findings and stop. The user decides what to do with them; changes go through
implement-change, which records them in an addendum. Do not start another skill yourself. A missing
result, a blocked item or an unanswered Question never means approval.

## Known failure modes

- Flagging code the change did not touch.
- Reporting a finding the reviewer could not support with evidence.
- Flagging an alternative that works as well as the current code.
- Turning a doubt about intent into a `[Blocker]` instead of a `[Question]`.
- Making a taste or structure point a `[Blocker]`, which makes reviews loop.

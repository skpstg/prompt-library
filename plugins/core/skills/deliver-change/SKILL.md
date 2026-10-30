---
name: deliver-change
description: Deliver an approved plan end to end. Gets the browser test plan approved before any code changes, then loops implement-change (test first), verify-change (in a real browser) and review-change, sending failed scenarios and review Blockers back to the implementer, until the verifier and the reviewer both pass or 3 rounds are used, then hands to the user. Asks the user about each choice that is theirs. Records a delivery log in the change folder. Does not commit. Use when asked to deliver, build and verify, or take an approved plan to done. In Claude Code, /core:deliver-change-bg runs the same loop in the background.
metadata:
  owner: skpstg
  status: draft
---

## When to use

- After [plan-change](../plan-change/SKILL.md), when the user wants the whole loop run for them.
  implement-change, verify-change and review-change must be installed alongside this skill; it
  runs them.

## When NOT to use

- Without an approved plan. Follow [plan-change](../plan-change/SKILL.md) first.
- To run one stage. Use [implement-change](../implement-change/SKILL.md),
  [verify-change](../verify-change/SKILL.md) or [review-change](../review-change/SKILL.md) directly.
- To commit, push or open a PR. The user asks for that when they are satisfied.

## Rules

- Follow the "No assumptions" and "Certainty" rules in the
  [writing rules](../_shared/writing-rules.md).
- Apply the [completion-evidence gates](../_shared/completion-evidence.md) in both foreground and
  background runs. Missing evidence, blocked work or an unresolved Question cannot mean passed.
- Follow the [decision rules](../_shared/decisions.md): decide only what they say is yours; ask about
  everything else. The plan, the approved test plan and these
  rules settle the loop. Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and
  wait. When a stage returns a Question block, obtain an explicit resolution, record it in the
  plan's `## Decisions`, and give it back to that stage to confirm it resolves the Question.
  Ambiguous, unrelated, negative or missing answers keep the result `awaiting-user`.
- Only these go back to the implementer without the user: failed scenarios and `[Blocker]`
  findings. Ask the user about each `[Question]`; if the answer needs a change, it goes back too.
  Each `[Suggestion]` and `[Nit]` goes in the Delivery log for the user to decide.
- A round is one hand-off of feedback items from the verifier or the reviewer to the implementer.
  The two share one limit of 3 rounds.
- Do not commit.

## Before starting

1. Find the change folder as the [workspace layout](../_shared/workspace.md) says, and read its
   `plan.md`. Its status must be `approved on <YYYY-MM-DD>`. If not, stop and tell
   the user to approve it or plan it with [plan-change](../plan-change/SKILL.md).
2. Record and get explicit approval for the evidence-backed consumer/interface classification.
   Record browser classification in the test plan's Scope and approve it with that document.
   Get the browser test plan approved before any code changes: follow
   [verify-change](../verify-change/SKILL.md) steps 1 to 4, which scope it from the plan. Skip this
   if the folder's `test-plan.md` is already approved. If verify-change finds no page reaches
   the change, ask the user to approve the `not-applicable` exception and its traced reason in the
   plan's Decisions before skipping Verify below. Omitted classification cannot disable verification.
   Required verification needs a nonempty, complete approved scenario inventory.
3. Start the folder's `delivery-log.md` in the format below.

## Steps

1. **Implement.** Follow [implement-change](../implement-change/SKILL.md) for the plan.
   Require per-requirement test/assertion evidence, every repository-check command with its exit
   code and output, and the current source and approved-document fingerprints. Incomplete required
   work or an unapproved check failure blocks delivery; a stage summary alone does not complete it.
   If blocked, record the cause and go to step 6 without running Verify or Review.
2. **Verify.** Follow [verify-change](../verify-change/SKILL.md). It re-runs the whole approved
   test plan. Give it the working folder and login state from the previous round, and leave its
   step 7 clean-up of them to step 6, so the user logs in once. A blocked or unexecuted required
   scenario means `blocked`, not an empty failure list: record the cause and go to step 6 without
   running Review. Otherwise each failed scenario is a feedback item; if any, go to step 4.
3. **Review.** Follow [review-change](../review-change/SKILL.md). Required work reported as not
   checked means `blocked`: record the cause and go to step 6 without approval. Irrelevant
   exclusions need explicit classification and evidence. Resolve every `[Question]`: only an
   explicit "no change" with its reason can leave it without a feedback item. Save the resolutions
   and final verdict in the review report. Each `[Blocker]` and explicitly requested change is a
   feedback item; if any, go to step 4. Otherwise go to step 5.
4. **Next round.** Write this round into the Delivery log. If 3 rounds are used, hand to the user:
   write `failed`, what still fails and why under Result, and go to step 6. Otherwise give the
   feedback items to implement-change as in its Feedback items section, then go back to step 2.
   After every fix, verification re-runs the whole approved test plan, then the review runs again.
5. **Completion gate.** Read the actual saved evidence and recompute the current fingerprints.
   Require approved scope implemented, required checks complete, every required consumer scenario
   passed, required review explicitly approved, and no unresolved Blocker or Question. Evidence
   must match the current code and approved scope. If it is stale, refresh checks, the whole
   approved test plan and review before deciding again. Only then set `passed`. Missing approvals
   or decisions mean `awaiting-user`; unavailable or incomplete evidence means `blocked`;
   execution failures and exhausted feedback handoffs mean `failed`, never approval.
6. **Finish.** Stop the app. Delete the login state and the working folder. Write the last round
   and the Result into the Delivery log. Tell the user the result, the open findings and the
   delivery log's path. Do not commit.

## Delivery log

````markdown
# Delivery log
Consumer: browser | not-applicable: <traced reason and explicit approval>
Plan: plan.md, <approval status, document SHA-256 and approval evidence>
Browser verification: test-plan.md, <approval status and document SHA-256> | not applicable: <approved reason>

## Round <n>
- Revision: <HEAD and source-diff SHA-256, including untracked content>
- Implementation: <per-requirement test/assertion evidence; required check commands, exit codes and output>
- Verifier: round-<N>/verification.md: <passed, failed and blocked counts; each failure in one line>
- Reviewer: round-<N>/review.md: <verdict; each [Blocker]; classified exclusions and evidence>
- Question resolutions: <each exact Question and explicit resolution, or None>
- Fixed: <each feedback item: the test that reproduces it, the files changed>
- Conventions followed: <each choice you took from a convention, with the file you followed>

## Result
<passed in round <n> | awaiting-user: <approval or Question> | blocked: <missing work/evidence> |
failed: <execution failure, or what still fails after 3 feedback handoffs and why>>
Open for the user: <each [Suggestion] and [Nit], or None>
````

## Background run

In Claude Code, `/core:deliver-change-bg` runs Steps in the background. Its agents cannot ask the
user, so all questions come before it starts or stop it.

1. Do Before starting. If browser verification is required, do verify-change step 5, Prepare, here:
   choose the browser tool, create the working folder, start the app and hand the login to the user.
2. Compute the current `revision` by the shared completion-evidence recipe. Launch with `args`:
   `change` (the change folder's name), explicit `web` (false only for the approved exception),
   `revision` (`{ head, diff }`), `tool`, `workDir`, `loginState` (or null) and `answers: []`.
   The workflow independently reads approvals, requirements, checks and scenario inventory.
3. When it returns `awaiting-user`, write the partial round and reason into the Delivery log.
   For a Question with `resolutions` and `answerIndex`, ask with your ask-the-user tool for an
   explicit choice from those resolutions and its answer/reason. Do not turn arbitrary free text,
   uncertainty or refusal into a resolution. Record a confirmed resolution in `## Decisions`.
   Store `{ question: <the exact returned Question including source revision>,
   resolution: <resolved | change | no change>, answer: <the explicit answer/reason> }` at
   `answers[answerIndex]`. Reviewer Questions allow only `change` or `no change`; other stage
   Questions require `resolved`. Missing prerequisites without an answerIndex must be corrected
   before relaunch, not inserted as Question answers.
   Recompute `revision` after recording Decisions, then relaunch the same run with updated `args`.
   Finished agents are reused only while their source and approved scope remain valid; a changed
   launch revision changes the first prompt and refreshes subsequent evidence.
4. When it returns `passed`, `blocked` or `failed`, write its rounds, status and reason into the
   Delivery log, each round's `conventionChoices` on that round's "Conventions followed" line. Then do
   verify-change step 7's clean-up: stop the app, delete the login state and the working folder,
   and record how to run the app. Report as in step 6. A blocked run needs its cause resolved and
   fresh evidence before relaunch; a failed handoff lists `stillFailing`. Neither means passed.

## Known failure modes

- Fixing a `[Suggestion]` or `[Nit]` because it is quick. The user decides those.
- Counting each scenario or finding as a round. A round is one hand-off, however many items it has.
- Verifying only the scenarios a fix touched instead of the whole approved test plan.

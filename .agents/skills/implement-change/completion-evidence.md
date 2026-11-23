# Completion evidence

Missing information is not approval. A summary, or an empty list of failures, is not proof of
completion. Use these rules in implementation, verification and review. A result describes the code
as it was when it ran: after any code change, run it again.

## What to record

- **Plan:** its path and `approved on <date>` or `done on <date>` status. A draft, a missing approval or an unresolved
  decision means `awaiting-user`. With no `plan.md` at all, record `Plan: none` and mark the plan-dependent review work `not-applicable` (reason: no plan); that does not block approval.
- **Checks:** list the repo's required checks from manifests, CI config and repo instructions, with
  where you found each. For each, record the command, the exit code and what it printed. A failure
  is accepted only if the approved plan accepted that exact failure beforehand,
  recorded in the plan's `## Decisions`.
- **Where it ran:** for each check, test and scenario: here, `user-run` (the user ran it and pasted the
  output) or the environment named in `ai-workspace/context/environments.md`, with the exact commands. A
  `user-run` result counts only when the user ran the exact commands given and pasted their output in this
  session, and the output matches the expected result (the check's pass, the scenario's Then, the
  checklist's "what to see"). A statement with no output is not evidence: it stays `blocked`.
  What nobody ran is not verified. A browser scenario is never `user-run`. Show a secret in pasted
  output as `<redacted>`; only a short result goes into a file (the plan's `## Decisions`), never the full output.
- **Scenarios:** for each plan scenario, the test and assertion that check its Then, and the result.
- **Verification scenarios:** the full list of browser and API scenarios, each with its result. A
  blocked scenario or a scenario that did not run cannot pass. A change whose consumer
  neither mode supports (a CLI, library, job or another kind) is `blocked`, not verified, with the
  checks a user would run listed, until the user has run them as **Where it ran** says.
  An empty list cannot pass either, with one exception: a change that has only such consumers has no scenarios, and
  can pass once every listed check has a recorded `user-run` pass. `not-applicable` is only for a change with no consumer, such as docs
  only, with the reason and the user's approval in the plan's Decisions (in the chat when there is no `plan.md`). Ask for
  it without running verify-change.
- **Review exclusions:** mark each work item skipped as `required` or `not-applicable`, with the
  reason. Required work not checked blocks approval.

## Outcomes

- `passed`: approved scope implemented; required checks complete with no unapproved failure;
  every browser and API scenario ran and passed, and every check listed for a change neither mode
  supports passed, each where its skill allows: here or as recorded `user-run` or other-environment evidence; review approved; no unresolved Blocker or Question;
  each result complete. Suggestions and Nits stay for the user.
- `awaiting-user`: an approval or explicit decision is missing. An ambiguous, unrelated or missing
  answer is not a resolution; ask again.
- `blocked`: a required capability, setup, scenario, check or piece of evidence is unavailable,
  incomplete. Record what is missing; do not run later stages as though it passed.
- `failed`: an execution failed. Hand it to the user. It never means approval.

Implementation alone is "implemented, awaiting verification", not done. A clean, complete change
needs no manufactured finding or retry.

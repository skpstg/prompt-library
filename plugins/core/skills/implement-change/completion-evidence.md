# Completion evidence

Missing information is not approval. A summary, or an empty list of failures, is not proof of
completion. Use these rules in implementation, verification and review.

## What to record

- **Plan:** its path and `approved on <date>` or `done on <date>` status. A draft, a missing approval or an unresolved
  decision means `awaiting-user`.
- **Checks:** list the repo's required checks from manifests, CI config and repo instructions, with
  where you found each. For each, record the command, the exit code and what it printed. A failure
  is accepted only if the approved plan accepted that exact failure beforehand,
  recorded in the plan's `## Decisions`.
- **Scenarios:** for each plan scenario, the test and assertion that check its Then, and the result.
- **Browser scenarios:** the full list, each with its result. An empty list, a blocked scenario or a
  scenario that did not run cannot pass. A change no page reaches, or a repo that is not a web app, is
  `not-applicable` only with the reason and the user's approval in the plan's Decisions. Ask for
  it without running verify-change.
- **Review exclusions:** mark each work item skipped as `required` or `not-applicable`, with the
  reason. Required work not checked blocks approval.

## Freshness

Every report states the commit it covers (`git rev-parse HEAD`) and whether files changed after it
(`git status -- . ':!ai-workspace'` and `git diff <commit> -- . ':!ai-workspace'` show nothing;
the skills' own reports in `ai-workspace/` do not count). If code changed after a verification or a
review, that result is out of date: run it again. Never use an out-of-date result as evidence.

## Outcomes

- `passed`: approved scope implemented; required checks complete with no unapproved failure; every
  browser scenario ran and passed; review approved; no unresolved Blocker or Question; each report
  read back and complete for the current code. Suggestions and Nits stay for the user.
- `awaiting-user`: an approval or explicit decision is missing. An ambiguous, unrelated or missing
  answer is not a resolution; ask again.
- `blocked`: a required capability, setup, scenario, check or piece of evidence is unavailable,
  incomplete or out of date. Record what is missing; do not run later stages as though it passed.
- `failed`: an execution failed, or failures remain after the 2 rounds of a loop. Hand it to the
  user. It never means approval.

Implementation alone is "implemented, awaiting verification", not done. A clean, complete change
needs no manufactured finding or retry.

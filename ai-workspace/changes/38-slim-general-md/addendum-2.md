# Addendum 2: say what general.md's budget leaves for a repo's facts
Status: done on 2026-11-23
Base commit: bb04fa8
Reason: review feedback

## What to change
Review of bb04fa8: `CONTRIBUTING.md` "Where things go" and `ai-workspace/context/change-maps.md` "general.md token
budget" say general.md's budget means a repo's AGENTS.md "fits 2,000", but the sample measured in `verification.md`
Addendum 1 is 2,011 tokens. Replace that claim in both with "leaves at least 550 tokens of the 2,000-token AGENTS.md
budget for the repo's own facts". Nothing else changes; `instructions/base/general.md` is not touched.

## Tests
None: docs wording only. `tests/library-layout.sh` (CONTRIBUTING names `tests/general-md.sh`) and
`tests/context-docs.sh` still pass.

## Existing tests to update
None.

## Steps
- [x] `CONTRIBUTING.md` "Where things go": reword the budget line.
- [x] `ai-workspace/context/change-maps.md` "general.md token budget": the same wording.

## Decisions
- Sample AGENTS.md at 2,011 tokens (11 over 2,000): user, 2026-11-23: "(a)". It is accepted; the criterion is that
  general.md leaves at least 550 tokens of the 2,000-token AGENTS.md budget for a repo's own facts, not that one
  sample fits.

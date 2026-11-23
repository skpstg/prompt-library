# Addendum 1: restore dropped clauses under a 1,450-token limit
Status: done on 2026-11-23
Base commit: 19a6c01
Reason: review and qa feedback

## What to change
Review and QA of 19a6c01 found clauses dropped from `instructions/base/general.md` that the approved rule inventory
never listed. User: "Raise general.md limit to 1450". The limit becomes 1,450 tokens (5,800 characters) in
`tests/general-md.sh` and CONTRIBUTING. Restore, as short as possible, in this priority order:
1. A commit, push or PR needs the user's explicit approval of that specific action.
2. Ask "even when there is only one option and you are confident".
3. `ai-workspace/local/` is never committed.
4. The reasons "line numbers go stale" and "chat history is not durable project memory".
5. What counts as verified: read the code or ran it.
6. "If none matches, there is no folder yet".

Also: "Ask exploring subagents to report" (the sentence had lost who asks).

## Tests
- Given general.md, when `tests/general-md.sh` reads it, then each restored clause is present: `explicitly approves
  that action`, `and you are confident`, `never committed`, `go stale`, `not durable`, `read the code or ran it`,
  `there is no folder yet`, `ask exploring subagents`. Test: `tests/general-md.sh`. Fails today because 19a6c01
  dropped each clause.
- Given general.md, when `tests/general-md.sh` measures it, then it is under 1,450 tokens. Test: `tests/general-md.sh`.
  Fails at the old limit of 1,400 once the clauses are back.

## Existing tests to update
- `tests/general-md.sh`: the phrase `acceptance criteria` matched three lines, so it did not pin the QA role; it
  becomes `a separate **QA**` (review finding, requested in the round-2 brief). `LIMIT_TOKENS` 1400 becomes 1450 (user).

## Steps
- [x] `tests/general-md.sh`: add the eight phrases, replace the QA phrase; see each new phrase fail.
- [x] `tests/general-md.sh`: `LIMIT_TOKENS=1450`. `instructions/base/general.md`: restore the clauses.
- [x] `CONTRIBUTING.md` "Where things go" and `ai-workspace/context/change-maps.md` "general.md token budget": 1,450.
- [x] `verification.md`: round-2 numbers.

## Decisions
- Limit: user, 2026-11-23: "Raise general.md limit to 1450".
- If not everything fits under 1,450: stop and report which items did not fit; never drop a rule to make room.

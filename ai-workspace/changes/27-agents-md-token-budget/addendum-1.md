# Addendum 1: Slimming allowed by step 5; size measure names no tool
Status: done on 2026-11-23
Base commit: 9e8f931
Reason: review feedback

## What to change
Review S743 (score 8.5/10, verdict clean) on 69b26da:
- nit, `maintain-context/SKILL.md` step 5: "change it only when an every-session fact changed" read literally forbids
  slimming or removing history, which the same step and agents-md.md "Size" ask for. Fix: "add to it or edit its facts
  only when an every-session fact changed".
- nit, `maintain-context/agents-md.md` "Size": "(`wc -c < AGENTS.md`, divided by 4)" counts bytes, not characters, and
  names a Unix tool in a skill meant to be system-agnostic. Fix: drop the parenthetical; "estimated as characters / 4"
  is enough.

## Tests
- N1. Given SKILL.md step 5, then it says "add to it or edit its facts only when an every-session fact changed".
  `tests/maintain-context-skill.sh`. Fails today because step 5 says "change it only when".
- N2. Given agents-md.md, then it names no `wc` command. `tests/maintain-context-skill.sh`. Fails today because "Size"
  names `wc -c`.

## Existing tests to update
- `tests/maintain-context-skill.sh`: the `step_has 5 "only when an every-session fact changed"` assert follows the new
  wording (N1). The reviewer asked for it.

## Steps
- [x] `tests/maintain-context-skill.sh`: add N1, N2 and see each fail.
- [x] `maintain-context/SKILL.md` step 5 wording (N1).
- [x] `maintain-context/agents-md.md` "Size": drop the `wc` parenthetical (N2).

## Decisions
None.

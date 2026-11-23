# Addendum 1: A change with only user-run checks can pass; wording fixes
Status: done on 2026-11-23
Base commit: 886179b319d14c54584d768230c0a8d7a6cbfae0
Reason: qa feedback and review feedback

## What to change
1. QA blocker. "A CLI, library, job or skill-only change cannot reach `passed` even when every Not verified
   checklist is `pass (user-run)`: its scenario list is empty, and 'an empty scenario list cannot satisfy
   verification' / 'An empty list ... cannot pass' / 'Zero scenarios ... cannot mean passed' still hold."
   Found in `verify-change/SKILL.md` Rules (completion-evidence bullet), the three `completion-evidence.md` copies
   ("Verification scenarios") and `verify-change/report-template.md` (Summary note). Exempt from the empty-list
   rule only a change whose every Not verified row has a recorded user-run pass (the pasted output of the exact
   commands). An empty list with no such evidence still cannot pass.
2. Review and QA should-fix. The `passed` line in the three `completion-evidence.md` copies ("and every check
   listed for a change neither mode supports, here or as recorded ...") has no verb and lets "here" read onto
   checks verify-change never runs itself. Use the review's wording.
3. Review and QA should-fix. `verify-change/SKILL.md` Rules, local-address bullet: "Never test against production
   or a shared environment" reads as covering the user-run API scenario of step 4. Say the limits are for what
   the agent runs.
4. Nits. `tests/shared-rules.sh`: the "PR #25 review 4" comment sits above the #29 block, not above the two
   `$GENERAL` lines it describes. `maintain-context/SKILL.md` description lists the context files and omits
   environments.

## Tests
Grep assertions, the repo's convention. EVID = each of the three `completion-evidence.md` copies.
| # | Given / When / Then | Test | Fails today because |
|---|---|---|---|
| A1 | Given a change whose only consumers are ones neither mode supports, when every listed check has a recorded `user-run` pass, then it can be `passed` | `tests/shared-rules.sh`: each EVID has "can pass once every listed check has a recorded \`user-run\` pass"; `tests/verify-change-skill.sh`: SKILL has "every checklist there has a \`user-run\` pass", TEMPLATE has "every row is \`pass (user-run)\`" | The empty-list rule has no exception |
| A2 | Given an empty scenario list and no user-run evidence, when the outcome is decided, then it cannot pass | `tests/shared-rules.sh`: each EVID has "An empty list cannot pass either"; `tests/verify-change-skill.sh`: SKILL has "Nor can an empty scenario list, unless", TEMPLATE has "Zero scenarios can mean passed only when" | The rule is worded without the exception, so these phrases are absent |
| A3 | Given the `passed` outcome, when read, then it says the listed checks passed and where each kind of evidence is allowed | `tests/shared-rules.sh`: each EVID has "supports passed, each where its skill allows" | The line has no verb |
| A4 | Given a user-run API scenario, when the local-address rule is read, then it is clear the limits are for what the agent runs | `tests/verify-change-skill.sh`: SKILL has "These limits are for what you run" | Said only in step 4 |
| A5 | Given the maintain-context description, when read, then it lists environments with the other context files | `tests/maintain-context-skill.sh`: `grep '^description:.*decisions, environments)'` | The list ends at decisions |

## Existing tests to update
None. The phrases the #16 and #29 loops assert ("is \`blocked\`, not verified", "every browser and API scenario
ran and passed", "recorded \`user-run\` or other-environment evidence", "until the user has run them", "Never test
against production or a shared environment") all stay.

## Steps
- [x] `tests/shared-rules.sh`, `tests/verify-change-skill.sh`, `tests/maintain-context-skill.sh`: add A1-A5 and see each fail
- [x] The three `completion-evidence.md` copies, "Verification scenarios": the empty-list exception (A1, A2); kept identical
- [x] `verify-change/SKILL.md` Rules, completion-evidence bullet, and `report-template.md` Summary note: the same exception (A1, A2)
- [x] The three `completion-evidence.md` copies, `passed`: the verb and "each where its skill allows" (A3)
- [x] `verify-change/SKILL.md` Rules, local-address bullet: the limits are for what the agent runs (A4)
- [x] `tests/shared-rules.sh`: move the "PR #25 review 4" comment; `maintain-context/SKILL.md` description: add environments (A5)
- [x] `ai-workspace/context/change-maps.md`: the rule and its places in "verify-change consumer modes"

## Decisions
- Q658 (a), user, 2026-11-23: review-change's `reviewer.md` stays unchanged in this change; the follow-up is
  issue #40.
- The `passed` wording is the review's (S764), which the QA finding (S766) confirms: "every check listed for a
  change neither mode supports passed, each where its skill allows: here or as recorded `user-run` or
  other-environment evidence".

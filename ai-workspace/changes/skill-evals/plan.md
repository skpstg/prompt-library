# Behavioural evals for every skill
Status: approved on 2026-10-22
Type: feature

## Problem
The scripts in `tests/` check that agreed wording is in the prompts. Nothing shows that an agent
picks a skill up unprompted or behaves as the skill says, so prompt changes cannot be measured.

## Done when
Every skill has eval cases under `plugins/<pack>/evals/<skill>/`, `tests/evals-layout.sh` prints
`PASS`, and `claude plugin eval` passes each pack at 3 runs per case with the baseline arm.

## Out of scope
- Copilot (decided: later).
- verify-change's browser run, deliver-change's full loop and anything needing a local server:
  the eval sandbox blocks local ports and home-directory tools, and cannot be configured
  (plugin-evals docs; spike on 2026-10-22).
- CI (decided: run by hand before a PR).

## User stories and tests
Approved on 2026-10-22 (the user chose scope, runner, pass bar and timing in chat)

### Story: a skill change is measured before it merges
As a contributor, I run one command per pack and see, per skill, whether the agent picked it up and
did what it says, so that I know a prompt change made things better and not worse.

Scenario: every skill has cases
  Given the skills in each pack
  When `tests/evals-layout.sh` runs
  Then each skill has at least one case with a prompt and a grader
  Test: `tests/evals-layout.sh`. Fails today because there are no evals.

Scenario: the suite passes
  Given the cases
  When `claude plugin eval plugins/<pack> --scaffold --trust-plugin --allow-tools Bash Write Edit` runs
  Then every case passes in all 3 runs
  Test: the eval run itself.

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Skills covered | review-change only, review plus asking, every skill | Every skill | The user's choice |
| Agents | Claude Code now, both now | Claude Code now, Copilot later | The user's choice |
| Pass bar | baseline or not, all or 2 of 3 runs | 3 runs, all pass, baseline arm on | The user's choice |
| When | before a PR, CI | By hand before a PR | The user's choice |
| Runner | plugin eval with real git, own runner, hybrid | `claude plugin eval` | The user's choice; the user will not install git |
| git in the sandbox | install git, Command Line Tools git | Each case's `append_system_prompt` names `/Library/Developer/CommandLineTools/usr/bin/git` if `git` fails | `/usr/bin/git` is blocked in the sandbox, the Command Line Tools binary runs (spike) |
| Multi-step skills | `history_file`, answers in the prompt | Give the answers in the prompt | `AskUserQuestion` is unavailable in eval runs (spike), and a prompt is simpler than recorded transcripts |

## Context
`claude plugin eval` reads `evals/**/prompt.md`, `case.yaml` and `graders/*.md`; graders are
`regex`, `tool_used`, `tool_order`, `file_exists`, `llm` and `baseline`
(https://code.claude.com/docs/en/plugin-evals.md). `input_match` is a regex on the tool input
(spike). Fixture repos come from each case's `scaffold_script`, which needs `--scaffold`.

## Steps
1. Add `tests/evals-layout.sh`. Verify: it fails.
2. Add fixtures and cases per skill. Verify: `tests/evals-layout.sh` passes.
3. Run each pack with 1 run and no baseline; fix cases, or the skill when the eval shows a real
   defect, test first. Verify: every case passes.
4. Run each pack at the agreed bar. Verify: every case passes.

## Risks and rollback
LLM graders and agent runs vary, so a case can fail one run in three. Each run costs money on the
runner's account. Delete `plugins/*/evals/` to undo.

## Stop and re-plan if
A skill's main behaviour cannot be graded in one headless run.

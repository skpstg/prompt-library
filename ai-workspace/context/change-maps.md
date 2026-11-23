# Change maps

Rules that live in more than one file. Change every place, then run the test named.

## Shared Rules block
Rule: four Rules bullets, from "Never assume" to "Keep responses minimal", are identical in every core skill so each works alone (`CONTRIBUTING.md` "Where things go").
Lives in: `plugins/core/skills/*/SKILL.md`: "## Rules" — one copy per skill. Not in the ai-dlc pack.
Find all: `grep -nE '^- (Never assume|Ask with your|Ask first, decide little|Keep responses minimal)' plugins/*/skills/*/SKILL.md`
Checked by: `tests/library-layout.sh` (the essentials loop and the identical-bullets loop).

## Files copied into several skills
Rule: a file two skills need is an identical copy in each; only these two files are copied (`CONTRIBUTING.md` "Where things go").
Lives in:
- `plugins/core/skills/implement-change/code-rules.md`, `plugins/core/skills/review-change/code-rules.md`
- `plugins/core/skills/implement-change/completion-evidence.md`, `plugins/core/skills/verify-change/completion-evidence.md`, `plugins/core/skills/review-change/completion-evidence.md`

Find all: `find plugins -name code-rules.md -o -name completion-evidence.md`
Checked by: `tests/library-layout.sh` (`cmp` loop and the copy-pair loop); their content by `tests/shared-rules.sh`.

## verify-change consumer modes
Rule: verify-change verifies a change through its consumer: browser (web app, locally served static site) or HTTP API (curl); any other consumer (CLI, library, job and others) is `blocked`, not verified, with a manual checklist, until the user runs the checklist and pastes the output (`user-run`); `not-applicable` only for a change with no consumer. An empty scenario list passes only when every such checklist has a `user-run` pass. Adding a mode changes every place.
Lives in: `plugins/core/skills/verify-change/SKILL.md` (description, Rules completion-evidence bullet, steps "Classify each change by its consumer" to "Report"); `plugins/core/skills/verify-change/report-template.md` (Scope table "Consumer" column, Summary note, "Not verified" section); the three `completion-evidence.md` copies ("Verification scenarios", `passed`); `README.md` core row.
Find all: `grep -rlE 'HTTP API|browser and API|not verified,|## Not verified' README.md plugins/core/skills`
Checked by: `tests/verify-change-skill.sh` (SKILL, template, README); `tests/shared-rules.sh` (completion-evidence copies).

## Steps that cannot run here
Rule: before a step that runs code, the skill checks it can run here; if not it says what is missing and asks: run it in an environment the repo's `environments.md` context doc names (asked every time, never production), the user runs the given commands and pastes the output (`user-run`), or stop. Where it ran is recorded; what nobody ran is not verified. verify-change runs its own scenarios locally only: an API scenario may be `user-run`, a browser scenario never. review-change's reviewer follows the rule for the scenario tests in its own words: it cannot ask, so it returns a Question block; it writes no file, so where a test ran goes in the report; when the user stops, the scenarios are Not checked, `required`.
Lives in: the "Before a step that runs code" Rules bullet, same words, in `plugins/core/skills/plan-change/SKILL.md`, `plugins/core/skills/implement-change/SKILL.md` and `plugins/core/skills/verify-change/SKILL.md`, and the steps that point at it (plan-change step 2; implement-change "Before starting" 4, Steps 6 and 7; verify-change steps 3, 4, 5 and 7); `plugins/core/skills/plan-change/plan-template.md` "## Problem"; the three `completion-evidence.md` copies ("Where it ran", "Verification scenarios", `passed`); `plugins/core/skills/verify-change/report-template.md` (`Ran:`, "Not verified" Result column); `plugins/core/skills/maintain-context/structure.md` (`environments.md`); `plugins/core/skills/review-change/reviewer.md` ("## Review" step 2, `Requirements checked:`) and `plugins/core/skills/review-change/SKILL.md` (report `Requirements checked:`); `README.md` core row (names the three skills only).
Find all: `grep -rlE 'can run here|user-run|environments\.md' README.md plugins/core/skills`
Checked by: `tests/shared-rules.sh` (the three-skill bullet loop and the completion-evidence loop); `tests/verify-change-skill.sh`, `tests/plan-change-skill.sh`, `tests/implement-change-skill.sh`, `tests/maintain-context-skill.sh` (#29 lines); `tests/review-change-skill.sh` (#40 lines).

## Required AGENTS.md rules
Rule: the four rules maintain-context adds to a repo's `AGENTS.md` use the same words everywhere.
Lives in: `instructions/base/general.md` §1 "Never assume", §6 "Presentation", §8 "Documentation"; `plugins/core/skills/maintain-context/agents-md.md` "Required rules"; this repo's `AGENTS.md`.
Find all: `grep -rlF 'Update context in same session' --include=*.md --exclude-dir=ai-workspace .`
Checked by: `tests/shared-rules.sh` (general.md and agents-md.md); `tests/context-docs.sh` (`AGENTS.md`); `tests/maintain-context-skill.sh`.

## AGENTS.md token budget
Rule: a repo's `AGENTS.md` stays under one token budget, estimated as characters / 4, and holds no history.
Lives in: `plugins/core/skills/maintain-context/agents-md.md` "## Size" (the number's only home in the skill) and "## What goes in" (leave-out list); `plugins/core/skills/maintain-context/SKILL.md` steps 5 and 6 and "Known failure modes" (say "the token budget", never the number); `tests/context-docs.sh` (the same number, for this repo's `AGENTS.md`).
Find all: `grep -rnE 'token budget|2,?000' plugins/core/skills/maintain-context tests/context-docs.sh tests/maintain-context-skill.sh`
Checked by: `tests/maintain-context-skill.sh` (`BUDGET`); `tests/context-docs.sh`.

## This repo's directives vs general.md
Rule: `AGENTS.md` (this repo's directives) and `instructions/base/general.md` (shipped to other repos) overlap in meaning but are separate texts; editing one does not change the other.
Lives in: `AGENTS.md`; `instructions/base/general.md`.
Find all: `grep -niE 'minimal responses|human-readable artifacts' AGENTS.md instructions/base/general.md`
Checked by: `tests/shared-rules.sh` for "Minimal responses" and "Human-readable artifacts" in both; the rest has no test.

## general.md token budget
Rule: `instructions/base/general.md` stays under 1,450 tokens (characters / 4), which leaves at least 550 tokens of the 2,000-token `AGENTS.md` budget for the repo's own facts. A new rule there needs room made or a budget decision.
Lives in: `tests/general-md.sh` (`LIMIT_TOKENS`); `CONTRIBUTING.md` "Where things go".
Find all: `grep -rnE '1,?450' tests/general-md.sh CONTRIBUTING.md`
Checked by: `tests/general-md.sh` (size and one phrase per rule); `tests/library-layout.sh` (CONTRIBUTING names it).

## ai-workspace/ layout
Rule: skills write under `ai-workspace/`; one change folder per change, `<TICKET>-<slug>` or `<slug>`, never a date.
Lives in: `instructions/base/general.md` §9 "Workspace"; `README.md` "Where the skills write"; each `plugins/core/skills/*/SKILL.md` "## Rules" (Change folder bullet).
Find all: `grep -rlF 'ai-workspace/' README.md instructions plugins/core/skills`
Checked by: `tests/library-layout.sh` (general.md texts, README names `ai-workspace/`, "Match the ticket ID first" in each skill).

## Core skill list
Rule: the core pack holds exactly the five lifecycle skills.
Lives in: `plugins/core/skills/` folders; `README.md` "Packs"; `.claude-plugin/marketplace.json` and `plugins/core/.claude-plugin/plugin.json` descriptions; `tests/library-layout.sh` (`ACTUAL`).
Find all: `grep -rlE 'five(-skill| lifecycle)|plan-change' README.md .claude-plugin plugins/core/.claude-plugin tests/library-layout.sh`
Checked by: `tests/library-layout.sh` (folders and README); the two descriptions have no test.

## Pinned CI tool versions
Rule: local checks use the versions CI uses: Node, Python, Claude Code and OpenSpec.
Lives in: `CONTRIBUTING.md` "Before opening a PR"; `.github/workflows/checks.yml` (`node-version`, `python-version`, "Install validation tools").
Find all: `grep -rnE 'claude-code@|openspec@|node-version|python-version|Node [0-9]|Python [0-9]' CONTRIBUTING.md .github`
Checked by: no test.

## Plan size (quick | full)
Rule: plan-change proposes `quick` or `full`; a quick plan keeps a fixed set of sections, and implement-change's no-plan path writes a quick plan.
Lives in: `plugins/core/skills/plan-change/SKILL.md` "## Sizes", steps 1 and 4 and the tests-first Rules bullet; `plugins/core/skills/plan-change/plan-template.md` ("A `quick` plan keeps only", `Size:` line); `plugins/core/skills/implement-change/SKILL.md` step 1 (`Size: quick` and its headings); `README.md` "Packs" core row.
Find all: `grep -rnE 'quick' README.md plugins/core/skills/plan-change plugins/core/skills/implement-change`
Checked by: `tests/plan-change-skill.sh` (#28 block), `tests/implement-change-skill.sh` (`Size: quick`), `tests/library-layout.sh` (README). The two quick section lists (template note, implement-change step 1) match; no test compares them.

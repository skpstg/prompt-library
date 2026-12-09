# Change maps

Rules that live in more than one file. Change every place, then run the test named.

## Shared Rules block
Rule: four Rules bullets, from "Never assume" to "Keep responses minimal", are identical in every core skill so each works alone (`CONTRIBUTING.md` "Where things go").
Lives in: `plugins/core/skills/*/SKILL.md`: "## Rules" — one copy per skill. Not in the ai-dlc pack.
Find all: `grep -nE '^- (Never assume|Ask with your|Ask first, decide little|Keep responses minimal)' plugins/*/skills/*/SKILL.md`
Checked by: `tests/library-layout.sh` (the essentials loop and the identical-bullets loop).

## Files copied into several skills
Rule: a file two skills need is an identical copy in each; only these two files are copied (`CONTRIBUTING.md` "Where things go"). Separately, `plugins/core/skills/maintain-context/general.md` is a copy of `instructions/base/general.md` (see "Shared rules block in AGENTS.md").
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
Rule: the four required rules use the same words everywhere; a repo gets them inside the shared rules block.
Lives in: `instructions/base/general.md` §1 "Never assume", §6 "Presentation", §8 "Documentation"; its copy `plugins/core/skills/maintain-context/general.md`; this repo's `AGENTS.md`.
Find all: `grep -rlF 'Update context in same session' --include=*.md --exclude-dir=ai-workspace .`
Checked by: `tests/shared-rules.sh` (general.md and its copy); `tests/context-docs.sh` (`AGENTS.md`); `tests/maintain-context-skill.sh`.

## Shared rules block in AGENTS.md
Rule: maintain-context writes its `general.md` into a repo's `AGENTS.md` between `<!-- prompt-library core <version>: start -->` and `<!-- prompt-library core: end -->`, `<version>` being its `metadata.version`; it changes nothing outside the markers, replaces an older block, leaves a newer one, and asks on a same-version difference; rules outside the markers that repeat a block rule word for word are listed and removed only on the user's approval.
Lives in: `plugins/core/skills/maintain-context/agents-md.md` "Shared rules block"; `plugins/core/skills/maintain-context/general.md` (a byte copy of `instructions/base/general.md`); `plugins/core/skills/maintain-context/SKILL.md` step 5; `README.md` "Use it"; `CONTRIBUTING.md` "Where things go".
Find all: `grep -rlF 'prompt-library core' plugins README.md CONTRIBUTING.md tests`
Checked by: `tests/shared-rules.sh` (`cmp` of the copy); `tests/maintain-context-skill.sh` (markers and version rules); `tests/release-metadata.sh` (no literal version in the markers).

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
Lives in: `instructions/base/general.md` §9 "Workspace"; `README.md` "Where the skills write"; each `plugins/core/skills/*/SKILL.md` "## Rules" (Change folder and Repo root bullets: the git root from `git rev-parse --show-toplevel`; outside git, stop and ask).
Find all: `grep -rlF 'ai-workspace/' README.md instructions plugins/core/skills`
Checked by: `tests/library-layout.sh` (general.md texts, README names `ai-workspace/`, "Match the ticket ID first" and one identical Repo root bullet in each skill).

## Core skill list
Rule: the core pack holds exactly the five lifecycle skills.
Lives in: `plugins/core/skills/` folders; `README.md` "Packs"; `.claude-plugin/marketplace.json` and `plugins/core/.claude-plugin/plugin.json` descriptions; `tests/library-layout.sh` (`ACTUAL`); `tests/install-skills.sh` (`SKILL_NAMES`). `install.sh` reads the folders (`skill_names`), so it needs no change.
Find all: `grep -rlE 'five(-skill| lifecycle)|plan-change' README.md .claude-plugin plugins/core/.claude-plugin tests/library-layout.sh tests/install-skills.sh`
Checked by: `tests/library-layout.sh` (folders and README); `tests/release-metadata.sh` (the two descriptions are equal; it does not check they name five skills).

## Pack version and release
Rule: the `core` version is one number, changed once per release in the pull request that prepares it; a release is the tag `v<version>` on that pull request's merge commit (`CONTRIBUTING.md` "Releases").
Lives in: `plugins/core/.claude-plugin/plugin.json` (`version`); `plugins/core/skills/*/SKILL.md` frontmatter (`metadata.version`); `tests/library-layout.sh` (`has_version`). `install.sh` reads `plugin.json` (`source_version`) and writes it to the target's `prompt-library.version`.
Find all: `grep -rnE '"version"|^  version:|has_version' plugins/core tests/library-layout.sh`
Checked by: `tests/release-metadata.sh` (each `SKILL.md` equals `plugin.json`; three numbers; no `version` in the marketplace); `tests/library-layout.sh` (the pinned number).

## Core skill status
Rule: a release marks a core skill `tested` with `last_verified`, only with real-repository use named in the pull request; what that use covered is stated without overstating.
Lives in: `plugins/core/skills/*/SKILL.md` frontmatter (`metadata.status`, `metadata.last_verified`); `README.md` "What is released, and its limits"; `CONTRIBUTING.md` "Releases" (Status) and "Quality bar".
Find all: `grep -rnE 'status: (draft|tested)|last_verified|tested' plugins/core/skills/*/SKILL.md README.md CONTRIBUTING.md`
Checked by: `tests/release-metadata.sh` (frontmatter lines, README and policy phrases, the forbidden words).

## Marketplace and pack metadata
Rule: every folder under `plugins/` has one marketplace entry with the same `name`, `source` `./plugins/<name>` and `description`; `version` is set in `plugin.json` only.
Lives in: `.claude-plugin/marketplace.json` (`plugins[]`); `plugins/<pack>/.claude-plugin/plugin.json`; `CONTRIBUTING.md` "Where things go".
Find all: `grep -rnE '"(name|source|description|version)"' .claude-plugin plugins/*/.claude-plugin`
Checked by: `tests/release-metadata.sh` (it reads the files line by line: keep one key per line, two-space indent in `plugin.json`).

## Installed layout
Rule: `install.sh` puts the five core skills in a target repo's ".agents/skills/" folder, links ".claude/skills" to "../.agents/skills", and writes `prompt-library.version` (pack, version, commit) there; a real ".claude/skills" folder is used in place; `--dir`, `--move`, `--add-ignores` and `--allow-downgrade` change that. It never commits. It refuses a target that is not the top of its repo, an install folder or any file in it that git ignores, uncommitted changes there, and a newer or unreadable stamp; an ignore-file line counts when it is the folder or a parent of it. `--user` instead replaces the five folders in `${CLAUDE_CONFIG_DIR:-~/.claude}/skills` (no stamp, no link; a newer `metadata.version` is refused; a folder that differs from the source is first copied to a new `skills-backup/<UTC time>/` beside it; a config path, or the real skills path, holding a control character is refused before anything is copied) and adds `Read(//<real skills path>/**)`, plus the linked path when the skills folder is reached through a symlink, to `permissions.allow` in `settings.json` there (created, merged with `jq`, or printed without `jq`); it takes no target or repo option.
Lives in: `install.sh` (the constants at the top, `usage`); `README.md` "Use it" and "What is released, and its limits"; `CONTRIBUTING.md` "Where things go" and "Releases"; `tests/install-skills.sh` (`STAMP`, the path patterns, the output phrases); `tests/release-metadata.sh` (README phrases); for this repo's own copy, `.github/workflows/checks.yml` (`paths-ignore`) and `tests/ci-checks.sh` (the same two paths).
Find all: `grep -rlE '\.agents/skills|prompt-library\.version|add-ignores|allow-downgrade' install.sh README.md CONTRIBUTING.md tests .github`
Checked by: `tests/install-skills.sh` (cases I1-I22 against scratch git repos, I23-I32 against a scratch `CLAUDE_CONFIG_DIR`); `tests/ci-checks.sh` (the workflow's `paths-ignore`); that Claude Code reads the link has no test: check it by hand in a fresh clone (`ai-workspace/changes/8-internal-release/verification.md` H1).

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

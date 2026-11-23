# Release core 1.0.0 internally: policy, version, agent-agnostic install, docs (#8)
Status: approved on 2026-11-23
Mode: feature
Size: full
Base commit: fc306a07e34f822de0ae3af24251b4ca693dc5cb
Revised on 2026-11-23: the `agents/` check in `tests/library-layout.sh` joined "Existing tests to update", because it
rejected `.agents/skills`, which D10 requires the docs to name. `install.sh` refuses a source checkout that is not a git
checkout or has uncommitted changes under `plugins/core`, so the stamp's commit (D11) is true.

## Problem
[Issue #8](https://github.com/skpstg/prompt-library/issues/8). Verified at 4556ff6 and again at fc306a0:

1. Teammates who installed `core` do not receive what was merged since the last bump.
   `plugins/core/.claude-plugin/plugin.json` says `"version": "0.2.0"` (set in c3edba7, #25); #34, #35, #36, #37,
   #39, #41 and #42 changed the pack without changing it. Claude Code replaces an installed copy only when the
   version changes. Reproduced in an isolated configuration (scenario H6 below): a content change under the same
   version gives "already at the latest version".
2. No rule says when to bump or what a release is: `CONTRIBUTING.md` and `README.md` say nothing about versions or
   releases; the repository has no tag and no GitHub release.
3. The only install path is the Claude Code plugin, from a private repository. The maintainer commits the skills into
   each repo instead and wants that agent-agnostic. Nothing installs or updates such a copy, and a committed copy
   shows no version.
4. The docs give no prerequisites, update commands, release scope or limitations. All five core `SKILL.md` say
   `metadata.status: draft` although the pilot is over.
5. Nothing checks that marketplace and pack metadata agree beyond `claude plugin validate`.

Who needs it: the maintainer, to roll the core pack out to the team by committing a known version of the skills into
each repo; teammates, who must know what version a repo holds and how it is updated.

## Done when
- Every scenario test below failed first for its stated reason and now passes; every protect test passes;
  `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` ends with validation passed and every `tests/*.sh` printing PASS.
- The core pack version is `1.0.0` in `plugin.json` and in each of the five `SKILL.md`; the five have
  `metadata.status: tested` and `last_verified` set to the date of the release PR. `ai-dlc` is unchanged.
- The hand-run scenarios H1-H7 pass, run by the build and again by someone other than the author, in scratch repos and
  an isolated Claude Code configuration outside this repo; commands and a short result per scenario are in
  [verification.md](verification.md):
  - H1 fresh install into an empty git repo; committed, cloned fresh, Claude Code lists the five skills.
  - H2 update from an install made from c3edba7: version from and to and changed files printed; nothing committed.
  - H3 a repo with the skills as real folders in `.claude/skills/`: updated in place; then `--move`.
  - H4 pipelines: ignore lines and pipeline files printed, nothing edited; `--add-ignores` edits the ignore files only.
  - H5 Claude Code plugin path: fresh install, and update from c3edba7 printing "updated from 0.2.0 to 1.0.0".
  - H6 control: the same plugin update with content changed and the version unchanged prints "already at the latest
    version".
  - H7 isolation: the personal plugin files have the same checksums before and after.
- No tag, no GitHub release, no licence file and no visibility change made by this change.

## Out of scope
- Creating the tag and the GitHub release (see "After the merge"). Closing issue #7.
- Running `install.sh` in a real repo, or moving a real repo's `.claude/skills/` copies.
- The target repo's `AGENTS.md`: `install.sh` leaves it alone; `instructions/base/general.md` stays a manual copy.
- A licence, making the repository public, directory submission.
- The `ai-dlc` pack: no bump, no version stamp, not installed by `install.sh`.
- Any change to a skill's text other than the frontmatter lines `metadata.version`, `metadata.status` and
  `metadata.last_verified`; `instructions/base/general.md`; this repo's `AGENTS.md`; `templates/skill/SKILL.md`.
- Windows support for the symlink layout (not verified; a stated limitation). Editing pipeline files or code-configured
  linters in a target repo. Paid agent runs. Checks against the real private repository.

## User stories and tests
Approved on 2026-11-23

Tests are bash, the repo's convention. `tests/release-metadata.sh` holds the metadata and docs assertions.
`tests/install-skills.sh` runs `install.sh` against scratch git repos it creates under a temp folder and removes.

### Story: a committed copy has a known version
As a teammate, I can see which version of the core skills a repo holds, so that I know whether it is current.

Scenario: N1 the core pack is 1.0.0
  Given the release PR
  When I read `plugins/core/.claude-plugin/plugin.json`
  Then `version` is `1.0.0`
  Test: `tests/library-layout.sh` (`has_version`). Fails today because `plugin.json` says `0.2.0`.

Scenario: N2 each skill shows the pack version
  Given a core `SKILL.md`
  When I read its frontmatter
  Then `metadata.version` equals the `plugin.json` version
  Test: `tests/release-metadata.sh`. Fails today because no `SKILL.md` has a version.

Scenario: N25 the five core skills are marked tested
  Given a core `SKILL.md`
  When I read its frontmatter
  Then it has `status: tested` and `last_verified: "YYYY-MM-DD"`, and the policy says a release marks a skill `tested`
  only with real-repository use named in the PR
  Test: `tests/release-metadata.sh`. Fails today because all five say `status: draft` and there is no "Releases" section.

### Story: a written release policy
As a maintainer, I can read when a version is bumped and what a release is, so that teammates receive changes.

Scenario: N3 when a version is bumped
  Given `CONTRIBUTING.md`
  When I read "## Releases"
  Then it says the version changes once per release, in the PR that prepares it, and that an installed copy receives
  nothing until it changes
  Test: `tests/release-metadata.sh`. Fails today because there is no such section.

Scenario: N4 what the numbers mean
  Then MAJOR, MINOR and PATCH each have their meaning, and `1.0.0` is the first release the team relies on
  Test: same. Fails today because it is not stated.

Scenario: N5 a release maps to a commit
  Then a release is the tag `v<version>` on the evaluated commit on `main`, one version for the repository while only
  `core` is released
  Test: same. Fails today because it is not stated.

Scenario: N6 where the version lives
  Then the policy names `plugin.json`, the `SKILL.md` `metadata.version` lines and `tests/release-metadata.sh`
  Test: same. Fails today because it is not stated.

Scenario: N7 the release steps are written down
  Then the policy lists the steps in order (checks, install and update check, bump in the release PR, merge, the
  maintainer's go, `git tag`, `gh release create`) and says tagging and releasing need the maintainer's explicit go
  Test: same. Fails today because it is not stated.

### Story: install and update without any one agent
As a maintainer, I can put a version of the core skills into a repo with one command, so that it is committed there.

Each scenario is a case in `tests/install-skills.sh`; each fails today because `install.sh` does not exist.

Scenario: N8 (I1) fresh install
  Given an empty git repo
  When I run `bash install.sh <repo>`
  Then the five folders are in `.agents/skills/`, `.claude/skills` is a symlink to `../.agents/skills`, nothing else
  changed and nothing is committed or staged

Scenario: N9 (I2) version stamp
  Then `.agents/skills/prompt-library.version` names the pack, the `plugin.json` version and the source commit

Scenario: N10 (I3) update
  Given an older committed install with a changed file and a file that no longer exists upstream
  When I run the command again
  Then the content matches the source, the stale file is gone, the output names the version from and to and each
  changed file; a second run reports nothing to change

Scenario: N11 (I4) local edits are never overwritten silently
  Given an uncommitted change in a target skill folder
  Then the script exits non-zero, names the file and changes nothing

Scenario: N12 (I5) no downgrade unless told
  Given a stamp newer than the source
  Then the script refuses; with `--allow-downgrade` it installs

Scenario: N13 (I6) a target that is missing or not a git repo is refused with a clear message

Scenario: N14 (I7, I8) an existing real `.claude/skills/` is used in place
  Given the five skills and one other skill as real folders in `.claude/skills/`
  Then the five are updated in place, the other is untouched, no `.agents/` appears, the output says why and prints
  the `--move` command. With only another skill there, the five are installed in place.

Scenario: N15 (I9) `--move`
  Then every skill folder moves to `.agents/skills/`, `.claude/skills` becomes the link and the stamp moves with them

Scenario: N16 (I10) never two live copies
  Given a real copy of a skill in both places
  Then the script refuses and changes nothing

Scenario: N17 (I11) `--dir <folder>` installs into that folder with its stamp, and creates no `.agents/` and no link

Scenario: N18 (I12, I13) pipelines
  Given `.prettierignore`, `.dockerignore` and a pipeline file
  Then the output has the lines to add, names the pipeline file and the note for linters configured in code, and no
  file changed. With `--add-ignores` the existing ignore files gain the lines, each change is printed, no file is
  created and the pipeline file is unchanged.

Scenario: N19 (I14) nothing else is touched
  Then after every case `git log` is unchanged, `git status` lists only the skills folders, the stamp, the link and
  (I13) the ignore files, and `AGENTS.md` is unchanged

### Story: docs that say what is released
As a teammate, I can read how to install and update, what the release covers and what it does not.

Scenario: N20 install and update commands
  Then `README.md` has `bash install.sh`, says the same command updates, and has
  `claude plugin marketplace update prompt-library` and `claude plugin update core@prompt-library`
  Test: `tests/release-metadata.sh`. Fails today because the README has the two plugin install commands only.

Scenario: N21 prerequisites
  Then `README.md` names bash and git, a checkout of this repository at the wanted version, and for the plugin path
  Claude Code, read access and working git credentials
  Test: same. Fails today because it is not stated.

Scenario: N22 release scope
  Then `README.md` says the release is the `core` pack, for internal use, and `ai-dlc` is not part of it
  Test: same. Fails today because it is not stated.

Scenario: N23 what the pilot covered, and limitations
  Then `README.md` says the five core skills are `tested` on a pilot (the `core` pack, 5 developers, pull requests in a
  real repository); that the changes made after the pilot were checked by tests and QA, not by renewed team use; that
  `install.sh` and the `.agents/skills` layout were not part of the pilot; that `ai-dlc` is `draft`; lists the
  limitations; and has none of "adoption-ready", "production-ready", "stable release"
  Test: same. Fails today because the README does not contain "pilot".

Scenario: N24 install and update work for real
  H1-H7 of "Done when", hand-run; recorded in [verification.md](verification.md). Not a `tests/` script (decision D7).

### Existing behaviour to protect
| # | Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|---|
| P1 | The marketplace and both packs pass `claude plugin validate` | `.github/scripts/check.sh` | none |
| P2 | Every folder under `plugins/` has a `plugin.json` and one marketplace entry with the same `name` and `source` `./plugins/<name>`; every entry has its folder | no test | `tests/release-metadata.sh` |
| P3 | A marketplace entry's `description` equals its pack's `plugin.json` `description` | no test | `tests/release-metadata.sh` |
| P4 | `version` is set in `plugin.json`, never in a marketplace entry | no test | `tests/release-metadata.sh` |
| P5 | Every pack's `version` has the shape `<number>.<number>.<number>` | no test | `tests/release-metadata.sh` |
| P6 | `README.md` keeps `claude plugin marketplace add skpstg/prompt-library` and `claude plugin install core@prompt-library` | no test | `tests/release-metadata.sh` |
| P7 | The core pack holds exactly the five lifecycle skills; README lists each; each skill is self-contained | `tests/library-layout.sh` | none |
| P8 | Each skill's frontmatter keeps `name`, `description` and `metadata.owner`; every skill's text below the frontmatter stays as it is | `tests/library-layout.sh`, the five `tests/*-skill.sh` | `tests/release-metadata.sh`: `name: <its folder>`, `description:` and `owner:` |
| P9 | This repo's context docs resolve and `AGENTS.md` keeps its directives and budget | `tests/context-docs.sh` | none |
| P10 | The `ai-dlc` pack is unchanged | no test | none: `git diff main -- plugins/ai-dlc` is empty |
| P11 | CI runs every `tests/*.sh`, so new test files need no pipeline change | `tests/ci-checks.sh` | none |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/library-layout.sh` `has_version` | `plugin.json` contains `"version": "0.2.0"` | contains `"version": "1.0.0"`; the number is pinned so a bump is deliberate |
| `tests/library-layout.sh` "documents agents/" check | `README.md` and `CONTRIBUTING.md` do not contain `agents/` | they do not contain `agents/` unless it is `.agents/`, the installed folder (D10); a pack's `agents/` folder stays forbidden |

## Decisions
All made by the user on 2026-11-23.

| # | Decision | Options considered | Chosen | Why |
|---|---|---|---|---|
| D1 | Version | `0.3.0` now and `1.0.0` later; `1.0.0` now | `1.0.0` in this PR. MAJOR = a repo already using the skills must change something (the `ai-workspace/` layout or a file format existing change folders or context docs must follow, a skill removed or renamed, a rule reversed). MINOR = a skill behaves differently or gains something and everything already committed stays valid. PATCH = wording or a bug fix with no change in what a skill does | "No more pilot. Pilot is over. Feedback is in and is being incorporated. We are going to release 1.0.0"; `1.0.0` "indicates that this is first release which people will actually rely on" |
| D2 | When a version is bumped | every PR; once per release | Once per release, in the PR that prepares it; README states the limitation | user's choice |
| D3 | Where the policy lives | CONTRIBUTING; README; a context doc | "Releases" in `CONTRIBUTING.md` plus `README.md` "Use it" | user's choice |
| D4 | Access | teammates clone the private repo; skills committed per repo | Skills are committed into each repo by the maintainer or a collaborator; an agent-agnostic command installs and updates them; the Claude Code plugin stays documented as a convenience. The real private repository is not used for checks | "everything should be agent agnostic" |
| D5 | `ai-dlc` | bump too; leave | Untouched at `0.1.0`, `draft`, named as not part of the release | user's choice |
| D6 | "Earlier version" for the update checks | c3edba7; other | c3edba7 (`0.2.0`) | no tag exists |
| D7 | Proof without paid runs | bash tests plus hand runs | Bash tests in `tests/` failing first, plus hand-run scripts in scratch repos and an isolated configuration; scripts and raw output not committed | user's choice |
| D8 | Tag | `claude plugin tag`; plain tag | Plain repository tag `v<version>`; one version for the repository while only `core` is released | "I want everything to be agent agnostic" |
| D9 | The command | a script; documentation only | One bash script `install.sh` at the repo root, run from a checkout at the wanted version; bash and git only, no network; leaves the target's `AGENTS.md` alone | user's choice |
| D10 | Where skills land | `.claude/skills/`; `.agents/skills/` | `.agents/skills/<skill>/` with Claude Code pointed there; `--dir` for other layouts; a repo that already holds them in `.claude/skills/` is not forced to move | "like our instructions live in AGENTS.md and CLAUDE.md points to it"; "I dont think we should force those who have intalled skills in .claude/skills/" |
| D11 | Version stamp | plugin file only; in each skill | `metadata.version` in each `SKILL.md`, equal to `plugin.json` by test, plus `prompt-library.version` in the target skills folder with version and source commit | agent-neutral |
| D12 | Update safety | overwrite; refuse on local edits | Refuse when the target skill folders have uncommitted changes; replace the five folders; print version from and to and every changed file; never commit; refuse a downgrade unless told | nothing changes silently |
| D13 | The pointer | per-skill links; one link; a setting | `.claude/skills` itself is a symlink to `../.agents/skills`. Undocumented in Claude Code (verified on 2.1.330, macOS): the README says so. The script never replaces or deletes a real `.claude/skills` folder | user's choice |
| D14 | CI and CD in the target repo | edit pipelines; print; documentation only | Print the lines to add to each existing line-based ignore file (`.prettierignore`, `.eslintignore`, `.markdownlintignore`, `.stylelintignore`, `.dockerignore`), the pipeline files found (`.github/workflows/*`, `bitbucket-pipelines.yml`, `.gitlab-ci.yml`, `Jenkinsfile`) and a note for linters configured in code. `--add-ignores` appends to the ignore files only and prints each change; never creates a file, never touches a pipeline file | "make sure that .agents or .cluade floder is excluded from ci checks"; "I mean both ci/cd checks." |
| D15 | A real `.claude/skills` folder | replace; refuse; use in place | Install or update the five in place there, say so and why, print the `--move` command, which moves every skill in that folder to `.agents/skills/` and creates the link. Refuse when both places hold a real copy of a skill | not forced to move |
| D16 | Status | leave `draft`; mark `tested` | `tested` with `last_verified` = the date of the release PR. Stated, and nothing beyond it: real-repository use is the completed pilot (5 developers, `core` pack, pull requests in a private product repository, issue #7) and the feedback issues fixed since (#16, #27, #28, #29, #32, #38); no separate reviewer was named, the pilot developers' use and feedback is the review by the target role; the fixes made after the pilot were checked by tests and QA, not by renewed team use | user's choice "(a)" |
| D17 | Tag and release | in this change; after the merge | Not run by this change. They follow the merge, each with the maintainer's OK, the release notes text included. The PR says "Part of #8" | leaves the session |

## Context
- `plugins/core/.claude-plugin/plugin.json`: `version`. `plugins/core/skills/<skill>/SKILL.md`: frontmatter `metadata:`.
- `.claude-plugin/marketplace.json`: `plugins[]` entries (`name`, `source`, `description`), no `version` key; the
  marketplace `name` is `prompt-library`.
- `README.md` "Use it" and "Packs"; `CONTRIBUTING.md` "Where things go", "Quality bar", "Before opening a PR".
- `tests/library-layout.sh`: `has_version`; its `fail()` and `has()` helpers are the pattern for new tests. It forbids
  `workflows/` and `hooks/` in `CONTRIBUTING.md` and "evals/" in docs and tests: say "pipeline".
- Other places the version lives after this change: `plugin.json`, the five `metadata.version` lines, the
  `tests/library-layout.sh` pin.
- Claude Code facts (https://code.claude.com/docs/en/ `plugins/loading`, `plugins/host-marketplace`, `skills`): the
  manifest's `version` decides an update; users update with `claude plugin marketplace update <name>` and
  `claude plugin update <plugin>@<name>`; project skills are read from `.claude/skills/<skill>/SKILL.md`;
  `CLAUDE_CONFIG_DIR` moves settings and plugins to another directory.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `fail()`, `has()` | `tests/library-layout.sh` | the same helpers in the two new test files |
| temp folder with `trap` cleanup | `tests/ci-checks.sh` | `tests/install-skills.sh` |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| `install.sh` | repo root | D9 |
| metadata and docs assertions | `tests/release-metadata.sh` | `tests/` convention; picked up by `check.sh` |
| installer cases | `tests/install-skills.sh` | same |

### Types to extend
None.

## Steps
- [x] 1. Add the tests in "Existing behaviour to protect" (`tests/release-metadata.sh`: P2-P6, P8). Verify: they pass.
- [x] 2. Add the scenario tests N2-N7, N20-N23, N25 to `tests/release-metadata.sh`, update `has_version` (N1), add
   `tests/install-skills.sh` (I1-I14). Verify: each fails for the reason stated.
- [x] 3. Plugin control H6 on today's content — outside the repo. Verify: "already at the latest version (0.2.0)".
- [x] 4. Version and status — `plugins/core/.claude-plugin/plugin.json`: `version`; the five core `SKILL.md`:
   `metadata.version`, `status`, `last_verified`.
   Depends on: 2. Verify: N1, N2, N25 (SKILL half), P1, P7, P8. Rollback: revert the lines.
- [x] 5. `install.sh`: fresh install, link, stamp, `--dir`, refusals for a missing or non-git target.
   Depends on: 2. Verify: I1, I2, I6, I11. Rollback: delete the file.
- [x] 6. `install.sh`: update path (refuse on uncommitted changes, replace, report, downgrade).
   Depends on: 5. Verify: I3, I4, I5. Rollback: revert.
- [x] 7. `install.sh`: existing real `.claude/skills`, `--move`, two live copies.
   Depends on: 6. Verify: I7, I8, I9, I10. Rollback: revert.
- [x] 8. `install.sh`: pipelines and `--add-ignores`.
   Depends on: 5. Verify: I12, I13, I14; `tests/install-skills.sh` prints PASS. Rollback: revert.
- [x] 9. Release policy — `CONTRIBUTING.md`: "## Releases", and `install.sh` in "Where things go".
   Depends on: none. Verify: N3-N7, N25, `tests/library-layout.sh`. Rollback: revert.
- [x] 10. `README.md` "Use it": prerequisites, install and update, plugin commands, moving an existing repo, scope,
   pilot, limitations.
   Depends on: 5-8. Verify: N20-N23, P6, `tests/library-layout.sh`. Rollback: revert.
- [x] 11. Hand-run H1-H5 and H7 and write `verification.md`. Verify: each scenario shows its expected result.

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| `tested` or the README claims more than the evidence | medium | high | D16's wording used as it is; N23 | revert |
| `install.sh` deletes or overwrites something it should not | medium | high | N11, N14, N16, N19; it replaces only the five named folders, refuses on uncommitted changes, never commits | `git checkout` / `git clean` in the target |
| The `.claude/skills` symlink stops working in a later Claude Code, or on Windows | medium | medium | README limitation; H1 and H3; `--dir .claude/skills` remains | install with `--dir .claude/skills` |
| The five version lines and `plugin.json` drift | medium | low | N2; change-maps entry | none |
| `--add-ignores` gives a false sense that pipelines are covered | medium | low | it prints what it cannot edit every time; README limitation | none |
| A skill changes on `main` before the tag | low | medium | the tag goes on the release PR's merge commit | none |
| The hand runs touch the personal plugin installation | low | high | `CLAUDE_CONFIG_DIR` and `GIT_CONFIG_GLOBAL` set inside the scratch script only; H7 | none needed |

## Stop and re-plan if
- Adding `metadata.version` to a `SKILL.md` fails `claude plugin validate` or changes how a skill loads.
- H1 or H3 shows Claude Code does not list the skills through the `.claude/skills` link in a fresh clone.
- `install.sh` cannot meet a case with bash and git alone, or needs to change something in the target repo that D9-D15
  do not name.
- Metadata consistency needs a change in the `ai-dlc` pack.
- Anything needs a tag, a release, a licence, a visibility change, a change to a skill's text beyond the three
  frontmatter lines, or a run against a real repo.
- Marking a skill `tested` needs a statement D16 does not give.

## After the merge (not part of this change; D17)
1. The release PR is merged to `main` with checks green.
2. With the maintainer's OK, on that merge commit: `git tag -a v1.0.0 -m "core 1.0.0" <merge commit>` and
   `git push origin v1.0.0`.
3. With the maintainer's OK of the exact notes text: `gh release create v1.0.0 --verify-tag --title "v1.0.0"
   --notes-file <notes>`. The notes name the commit, the changes since `0.2.0`, the install and update check, and the
   pilot evidence in D16's words.
4. Tick the remaining boxes of issue #8 and close it.

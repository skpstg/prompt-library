# Install the released core skills (1.0.0) in this repo
Status: approved on 2026-11-23
Revised on 2026-11-23: the maintainer approved the plan with the release step in scope; added its story and steps 5-7.
Mode: config
Size: full
Base commit: dbb4a49a8895a0ca7a030bf964abba6c319804a3

## Problem
People and agents working on prompt-library have no committed copy of its released skills: the repo holds only the
source under `plugins/core/skills/`, which changes between releases. The maintainer wants the released 1.0.0 skills
installed here as in any other repo, with the released `install.sh`, in `.agents/skills/` with `.claude/skills`
linked to it, and kept out of this repo's CI checks.

Checked in a scratch clone of this branch (2026-11-23, here), installer from a checkout of tag `v1.0.0`
(commit `dbb4a49`, the same commit as this branch's base):

- `bash install.sh <clone> --add-ignores` exits 0. It has no check on the target being its own source repo. It
  writes the five skill folders (16 files), `.agents/skills/prompt-library.version` and the link
  `.claude/skills -> ../.agents/skills`; `diff -r` against the tag's `plugins/core/skills` shows only the stamp.
- `--add-ignores` changes nothing here: the repo has none of the ignore files it knows. It names
  `.github/workflows/checks.yml` as needing a path filter by hand.
- `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes with the copy installed (3 validations, 15 tests).
  With every installed `.md` overwritten it still passes; with `plugins/core/skills/plan-change/SKILL.md`
  overwritten it fails in `tests/library-layout.sh`. So the checks read the source only.

## Done when
- `.agents/skills/` holds the five core skills byte-identical to tag `v1.0.0`; `.claude/skills` is a link to
  `../.agents/skills`; `prompt-library.version` says `version: 1.0.0`.
- `.github/workflows/checks.yml` does not run for a change that touches only the installed folders, and the new
  test below passes.
- `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes.
- A Claude Code session started in the repo lists the five skills.
- `CONTRIBUTING.md` "Releases" has the step that updates this repo's own copy, and its test passes.

## Out of scope
- Any change to `install.sh` or to the source skills.
- A test that compares the installed copy to its tag (CI checks out one commit, so it cannot read the tag).

## User stories and tests
Approved on 2026-11-23

### Story: A change to the installed copy alone runs no checks
As a maintainer, I can update the installed skills without the repository checks running on files they do not
read, so that an update is not held up by CI.

Scenario: path filter on both triggers
  Given `.github/workflows/checks.yml`
  When a pull request or a push to `main` changes only files under the installed folders
  Then the workflow does not start: both triggers list the installed folders under `paths-ignore`
  Test: `tests/ci-checks.sh` (new assertions on the workflow file). Fails today because the workflow has no
  `paths-ignore`.

### Story: The installed copy follows each release
As a maintainer, I can read in the release steps how to update this repo's own copy, so that it does not go stale.

Scenario: release step for the repo's own copy
  Given `CONTRIBUTING.md` "Releases", "Steps"
  When a release is tagged
  Then a step after `gh release create` says to update this repo's own copy with `bash install.sh .` from the
  tagged commit, in the next pull request
  Test: `tests/release-metadata.sh` (the ordered step list). Fails today because the section has no such step.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Checks run on every pull request and push to `main` that touches anything else | no test | `tests/ci-checks.sh`: the workflow still has the `pull_request` trigger and the `push` trigger on `main` |
| The checks read the source skills, not the installed copy | `tests/*.sh` set `SKILLS` to `plugins/core/skills`; shown by the overwrite runs above | None |
| `install.sh` installs from this checkout into another repo | `tests/install-skills.sh` | None |

### Existing tests to update
None.

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Layout | `.claude/skills` real folder; `.agents/skills` with link | `.agents/skills` with link | Maintainer: "it should be in .agents/skills/ and claude should point to it" |
| Keep the installed copy out of CI | - | Yes | Maintainer: ".agents or .claude folder is excluded from ci checks in repos where these are installed" |
| Go ahead with a second copy in the source repo | (a) install, with a Codemap line saying the copy is never edited by hand; (b) no install | (a) | Maintainer, 2026-11-23: "(a)"; the checks do not read the copy |
| Paths in the filter | (a) `.agents/skills/**` and `.claude/skills`; (b) `.agents/**` and `.claude/**`; (c) no workflow change | (a) | Maintainer, 2026-11-23: "(a)"; another file under `.claude/` still runs the checks |
| Release-process line in `CONTRIBUTING.md` | (a) add step 8 in this change; (b) leave it out | (a) | Maintainer, 2026-11-23: "(a)"; otherwise the copy goes stale silently |

## Context
- `.github/workflows/checks.yml`: `on` — triggers `pull_request` and `push` to `main`, no path filter.
- `tests/ci-checks.sh` — tests `.github/scripts/check.sh` with a stub `claude`; does not read the workflow file.
- `install.sh`: `explain_pipelines` — never edits a pipeline file, prints the ones that need a filter.
- `ai-workspace/context/README.md` "Codemap" — has no row for an installed copy.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `install.sh` at tag `v1.0.0` | checkout of the tag | The install itself |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| Workflow trigger assertions | `tests/ci-checks.sh` | The existing CI test |

### Types to extend
None.

## Steps
- [x] 1. Add the test that the workflow keeps its two triggers — `tests/ci-checks.sh`. Verify: it passes.
- [x] 2. Add the `paths-ignore` test — `tests/ci-checks.sh`. Verify: it fails because the workflow has no
   `paths-ignore`.
- [x] 3. Add `paths-ignore` to both triggers — `.github/workflows/checks.yml`: `on`.
   Depends on: 2
   Verify: `tests/ci-checks.sh` passes
   Rollback: revert the file
- [x] 4. Run `bash <v1.0.0 checkout>/install.sh . --add-ignores` in this repo.
   Depends on: none
   Verify: `diff -r` against the tag's `plugins/core/skills` shows only the stamp; the link and the stamp are as
   "Done when" says; the full check passes
   Rollback: `rm -rf .agents .claude`
- [x] 5. Try `bash install.sh .` with this repo as source and target, in a scratch clone.
   Depends on: none
   Verify: it exits 0, fresh and again on a clone that already holds the copy
   Result (2026-11-23, here, scratch clone): both runs exit 0. The second run changes only the stamp's `commit`,
   because the clone's HEAD had moved: so the step says "from the tagged commit".
   Rollback: none (scratch clone)
- [x] 6. Add the release-step test — `tests/release-metadata.sh`: the ordered step list. Verify: it fails because
   the section has no such step.
- [x] 7. Add step 8 to `CONTRIBUTING.md` "Releases", "Steps".
   Depends on: 5, 6
   Verify: `tests/release-metadata.sh` passes
   Rollback: revert the file
- [x] 8. Record the installed copy in `ai-workspace/context/` (maintain-context).
   Depends on: 4, 7
   Verify: `tests/context-docs.sh` passes
   Rollback: revert the docs

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| A contributor edits `.agents/skills/` instead of `plugins/core/skills/`; no test notices | low | medium | Codemap row says the copy is installed, never edited by hand; the next `install.sh` run replaces it | revert the edit |
| The installed copy stays at 1.0.0 while the source moves on | certain, intended | low | It is the released version; the stamp names it | run `install.sh` from the next tag |
| Someone with the `core` plugin installed sees each skill twice in this repo (`/core:plan-change` and `/plan-change`) | medium | low | None in this change; reported to the maintainer | remove the plugin or the copy |
| With required status checks on `main`, a pull request touching only the installed folders would wait for a check that never starts | low (no branch protection today) | medium | None needed today | remove `paths-ignore` |

## Stop and re-plan if
- The install writes anything other than the five folders, the stamp and the link.
- The full check fails with the copy installed.
- Claude Code does not list the skills through the link.

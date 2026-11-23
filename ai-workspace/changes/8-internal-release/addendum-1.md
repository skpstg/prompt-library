# Addendum 1: install.sh never loses a local edit unseen, and matches ignore entries whole
Status: done on 2026-11-23
Base commit: fff88fa
Reason: review feedback and qa feedback

## What to change
Findings of the review and the independent verification of fff88fa, all in `install.sh`:
1. Blocker. A target that gitignores the install folder (`.agents/` or `.claude/`) loses local edits silently and gets
   "Nothing to change.", because `git status` lists nothing for ignored paths.
2. Blocker. `--dir` through the `.claude/skills` link skips the local-edit check: git lists nothing beyond a link.
3. Blocker. The ignore-file check treats any mention of the first path segment as covered: a `.prettierignore` holding
   `.claude/settings.local.json` hides `.claude/skills`; with `--dir tools/skills` any line containing "tools" does.
4. Should-fix. A stamp version that is not three numbers breaks the downgrade check (`1.0`: "unbound variable") or
   skips it (`v2.0.0`).
5. Should-fix. The `--add-ignores` hint leads to a refusal right after a fresh install (the skills are uncommitted).
6. Nits. `--dir --move` installs into a folder named `--move`; the printed `--move` command leaves the target
   unquoted; a plain file at `.claude/skills` means no link, without a word; a subfolder of a repo is accepted as target.

## Tests
All in `tests/install-skills.sh` unless named. Each fails on fff88fa for the reason given.
- I15. Given a target whose `.gitignore` has `.agents/` (or `.claude/`), when `install.sh` runs, then it exits non-zero
  with "ignored by git" and writes nothing; given an installed, committed copy whose folder is ignored afterwards and
  has a local edit, the edit is kept. Fails today because: exit 0, "Nothing to change.", the edit is gone.
- I16. Given a default install with an uncommitted edit, when `--dir .claude/skills` is given, then it refuses, naming
  `.agents/skills/plan-change/SKILL.md`, and keeps the edit; given a link that leads outside the target, `--dir` through
  it is refused; given a fresh repo, `--dir .claude/skills` makes a real folder. Fails today because: exit 0, the edit
  is overwritten; the outside folder is written.
- I17. Given `.prettierignore` with `.claude/settings.local.json` and `# .agents notes`, then both "Add to" lines are
  printed; given `.dockerignore` with `/.agents/` and `.claude`, none is printed; given `--dir tools/skills`, a line
  `tools-cache` does not cover it and a line `tools/` does. Fails today because: any mention of the first segment counts.
- I18. Given a stamp with `version: 1.0` or `version: v2.0.0`, then the run refuses, naming the stamp file and
  `--allow-downgrade`, and changes nothing; with `--allow-downgrade` it installs. Fails today because: a bash error, or
  it installs.
- I19. Given the pipeline repo, then the hint says to commit, then run again with `--add-ignores`, and doing that adds
  the lines. `tests/release-metadata.sh`: `README.md` says the same. Fails today because: the wording is absent.
- I20. `--dir --move` is refused with the usage text; the printed `--move` command quotes a target with a space; a
  plain file at `.claude/skills` is named in the output and kept; a subfolder of a repo is refused. Fails today
  because: none of the four is handled.

## Existing tests to update
- `tests/install-skills.sh` I7: expects `bash install.sh <target> --move`; the finding asks for the target in quotes, so
  it expects `bash install.sh "<target>" --move`. Follows from nit 6 as given; not asked separately.

## Steps
- [x] `tests/install-skills.sh`: I15-I20, I7; `tests/release-metadata.sh`: the README phrase; seen failing
- [x] `install.sh`: `check_trackable` (1), `resolve_custom_dir` (2), `is_covered` (3)
- [x] `install.sh`: `check_no_downgrade` (4), `explain_pipelines` (5), `parse_args`, `explain_in_place`,
      `link_claude_skills`, `check_target` (6)
- [x] `README.md` "Use it" and limits; `install.sh` `usage`
- [x] Hand runs repeated, `verification.md` updated; every check and test run

## Decisions
No user decision D1-D17 changes. Choices the findings and the round's brief settle:
- 1: refuse, not compare content (brief: "pick refuse ... it changes nothing silently"). Any ignore rule covering the
  install folder or the link refuses, tracked files included (`git check-ignore --no-index`), because a new upstream
  file would be invisible there. A path git cannot check at all (a link in the middle of it) is refused the same way.
- 2: the `--dir` folder is resolved through links before any check (brief: "resolve the real path before checking"),
  so `--dir .claude/skills` over the link checks and updates `.agents/skills`; a path that resolves outside the target
  is refused.
- 3: an ignore entry covers a path when the whole line equals the path or one of its parent folders, with or without
  a leading or trailing slash (the review's rule). Comments and longer paths do not. Glob patterns are not read: a
  folder covered only by a glob gets a line it did not need, never a missed one.
- 4: `--allow-downgrade` installs over a stamp of any shape (the review's fix names the flag).

# Verification: install and update, run by hand (#8, scenario N24)

Run by the build on 2026-11-23, here (macOS, bash 3.2, git, Claude Code 2.1.330), in scratch folders outside this
repo. `<S>` is the scratch folder, `<repo>` this checkout. An independent run by someone other than the author follows
in QA. Raw output is not committed.

Sources: `<S>/src` is a clone of `<repo>` with the files of this change committed in it (the "build", `1.0.0`);
`<S>/old` is a clone at c3edba7 (`0.2.0`) with today's `install.sh` copied in and committed, because c3edba7 has no
installer. A target is made with `git init <S>/hN` plus one commit.

| # | Scenario | Result |
|---|---|---|
| H1 | Fresh install; Claude Code in a fresh clone | pass |
| H2 | Update from c3edba7 | pass |
| H3 | Existing real `.claude/skills`, then `--move` | pass |
| H4 | Pipelines, then `--add-ignores` | pass |
| H5 | Claude Code plugin: update `0.2.0` to `1.0.0`, and fresh install | pass |
| H6 | Control: content changed, version unchanged | pass (shows the problem) |
| H7 | Personal plugin installation untouched | pass, with one note |

## H1 fresh install
```bash
bash <S>/src/install.sh <S>/h1
git -C <S>/h1 status --short && git -C <S>/h1 log --oneline
git -C <S>/h1 add -A && git -C <S>/h1 commit -m "core skills" && git clone <S>/h1 <S>/h1-clone
cd <S>/h1-clone && claude -p "Reply with the single word ok." --max-turns 1 --output-format stream-json --verbose
```
- `core not installed -> 1.0.0 (commit <build commit>) in <S>/h1/.agents/skills`; the five folders and
  `prompt-library.version` (`pack: core`, `version: 1.0.0`, `commit: <build commit>`) are in `.agents/skills/`.
- `readlink .claude/skills` gives `../.agents/skills`; git stores it with mode `120000`.
- `git status --short` lists `.agents/` and `.claude/` only, untracked; `git log` still has the one first commit.
- In the fresh clone the session's init message lists `implement-change`, `maintain-context`, `plan-change`,
  `review-change`, `verify-change`.

## H2 update from c3edba7
```bash
bash <S>/old/install.sh <S>/h2 && git -C <S>/h2 add -A && git -C <S>/h2 commit -m "core 0.2.0"
bash <S>/src/install.sh <S>/h2
grep -c '^## Sizes' <S>/h2/.agents/skills/plan-change/SKILL.md
```
- `core 0.2.0 -> 1.0.0 (commit <build commit>)`, then 15 changed files listed, each ` M`.
- `## Sizes` (only after #36): 0 before, 1 after. `git log` unchanged: nothing committed.
- With an uncommitted edit in a skill folder the next run exits 1 with "uncommitted changes in the target skill
  folders" and the file names.

## H3 existing real `.claude/skills`
```bash
mkdir -p <S>/h3/.claude/skills/other            # plus a SKILL.md for "other"
cp -R <S>/old/plugins/core/skills/* <S>/h3/.claude/skills/ && git -C <S>/h3 add -A && git -C <S>/h3 commit -m "by hand"
bash <S>/src/install.sh <S>/h3
git -C <S>/h3 add -A && git -C <S>/h3 commit -m "in place"
bash <S>/src/install.sh <S>/h3 --move
```
- In place: `core unknown version -> 1.0.0 ... in <S>/h3/.claude/skills`; `other` untouched; no `.agents/`; output ends
  with ".claude/skills is a real folder in this repo ..." and the `--move` command.
- `--move`: "Moved every skill in .claude/skills to .agents/skills." and "Linked .claude/skills -> ../.agents/skills";
  the five, `other` and the stamp are in `.agents/skills/`; nothing committed.
- Committed and cloned fresh, Claude Code lists the five and `other`.

## H4 pipelines
```bash
# <S>/h4 holds .prettierignore, .dockerignore and .github/workflows/ci.yml, committed
bash <S>/src/install.sh <S>/h4
git -C <S>/h4 add -A && git -C <S>/h4 commit -m skills
bash <S>/src/install.sh <S>/h4 --add-ignores
```
- First run prints `Add to .prettierignore: .agents/skills`, `Add to .prettierignore: .claude/skills`, the same two
  for `.dockerignore`, the pipeline file `.github/workflows/ci.yml` and the note for linters configured in code;
  `git status` shows only `.agents/` and `.claude/`.
- With `--add-ignores`: four `Added to ...` lines; `git status` shows ` M .dockerignore` and ` M .prettierignore`
  only; each file ends with the two lines; the pipeline file is unchanged.

## H5 and H6 Claude Code plugin, isolated configuration
No remote and no personal configuration is used: a bare clone stands in for the remote.
```bash
export CLAUDE_CONFIG_DIR=<S>/cfg DISABLE_AUTOUPDATER=1 GIT_CONFIG_GLOBAL=<S>/gitconfig
# <S>/gitconfig: [url "file://<S>/pl.git"] insteadOf = https://scratch.invalid/pl.git
git clone --bare <S>/src <S>/pl.git && git -C <S>/pl.git update-ref refs/heads/main c3edba7
claude plugin marketplace add https://scratch.invalid/pl.git && claude plugin install core@prompt-library
git -C <S>/pl.git update-ref refs/heads/main <newer commit>
claude plugin marketplace update prompt-library && claude plugin update core@prompt-library
claude plugin list --json
```
- H6, `<newer commit>` = fc306a0 (content changed by #34-#42, version still `0.2.0`):
  "core is already at the latest version (0.2.0)."; the installed copy has no `## Sizes`.
- H5, `<newer commit>` = the build: `Plugin "core" updated from 0.2.0 to 1.0.0`; `claude plugin list --json` shows
  `core@prompt-library` at `1.0.0`. A fresh install with `main` at the build also gives `1.0.0`.

## H7 isolation
`shasum ~/.claude/plugins/installed_plugins.json ~/.claude/plugins/known_marketplaces.json` before and after every
plugin command.
- `installed_plugins.json` does not exist, before and after.
- `known_marketplaces.json` has the same checksum before and after each run (H6: all three commands; H5: all four).
- Note: its checksum differs between the H6 run and the H5 run. The file changed once in between, at a time no
  scratch command was running: the `lastUpdated` of its only entry, `claude-plugins-official`, was refreshed by Claude
  Code itself. It holds no `prompt-library` entry.

## Round 2 (addendum 1), run by the build on 2026-11-23
After the fixes of `addendum-1.md`, H1-H4 were run again the same way and gave the same results as above (Claude
Code 2.1.330 lists the five skills in a fresh clone, and `other` after `--move`). H5-H7 were not repeated: the plugin
path does not use `install.sh`. The findings' cases, each in a scratch repo, `<S>/old` installed and committed first
where an earlier copy is needed:

| # | Case | Result |
|---|---|---|
| R1 | `.gitignore` holds `.agents/` and `.claude/`; `bash <S>/src/install.sh <S>/r1` | pass: exit 1, "is ignored by git", nothing written. With the folder ignored after a committed install and a local edit: exit 1, the edit is kept |
| R2 | Default install, local edit, `--dir .claude/skills` | pass: exit 1, "uncommitted changes", ` M .agents/skills/plan-change/SKILL.md`, the edit is kept. Without the edit: `core 0.2.0 -> 1.0.0 ... in <S>/r2/.agents/skills`, 16 files listed |
| R3 | `.prettierignore` holds `.claude/settings.local.json` and `# .agents notes`; `--add-ignores` | pass: both lines added and printed |
| R4 | Stamp `version:` `1.0`, `v2.0.0`, `1.0.0-rc1` | pass: exit 1 each, names the stamp file and `--allow-downgrade`, no bash error |
| R5 | The hint, then commit, then `--add-ignores` | pass: "Commit the installed skills, then run again with --add-ignores ..."; the second run adds the lines |
| R6 | `--dir --move`; a target with a space; a plain file at `.claude/skills`; `<S>/r6c/sub` | pass: usage and exit 2; the `--move` command quotes the target; "exists and is not a folder or a link"; exit 1 "not the top folder", nothing written |

## Round 3 (addendum 2), run by the build on 2026-11-23
After the fix of `addendum-2.md`, the re-review's cases and the two nits, each in a scratch repo with the worktree's
`install.sh`; before the fix every case but S3 gave the wrong result the finding describes. H1-H7 were not repeated:
a run that is not refused does what it did before (`tests/install-skills.sh` I1-I20 pass unchanged).

| # | Case | Result |
|---|---|---|
| S1 | `.gitignore` holds `*.md`; `bash install.sh <S>/a` | pass: exit 1, "ignored by git", names `.gitignore:1:*.md` and `.agents/skills/implement-change/code-rules.md`; `git status` empty, nothing written |
| S2 | Committed install, then `.gitignore` gets `.agents/skills/plan-change/` (or `notes.md`) and an untracked `notes.md` in that folder | pass: exit 1 each, names the rule; `notes.md` is kept |
| S3 | `.gitignore` holds `dist/` and `*.log` | pass: installs, 16 files and the link listed |
| S4 | A dangling `.claude/skills` link and `--dir .claude/skills` | pass: exit 1, ends "use --dir with a folder that has no link on the way" |
| S5 | `.prettierignore` holds `.agents` with a CRLF line end and `.claude` with trailing spaces | pass: no "Add to .prettierignore" line |
| S6 | Real `.claude/skills/other`, `.gitignore` holds `.agents/skills/other/`; `--move` | pass: exit 1, names the rule; nothing moved |

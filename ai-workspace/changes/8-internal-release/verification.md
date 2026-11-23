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

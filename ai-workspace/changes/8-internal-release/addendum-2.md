# Addendum 2: install.sh refuses when git ignores any file it would write, replace or remove
Status: done on 2026-11-23
Base commit: a061e88
Reason: review feedback and qa feedback

## What to change
Findings of the re-review of a061e88 (the independent verification reproduced the first), all in `install.sh`:
1. Should-fix. `check_all_trackable` asks git only about the stamp file and the link, so an ignore rule that covers
   skill files but not the stamp or the folder still hides what the script writes. A target whose `.gitignore` holds
   `*.md`: exit 0, the report lists only the stamp and the link although 15 skill files were written. A committed
   install whose `.gitignore` then gets `.agents/skills/plan-change/`, with an untracked `notes.md` in that folder:
   "Nothing to change." and the file is gone.
2. Nit. The "git cannot follow" refusal ends with "use --dir <folder>" even when the run already used `--dir`.
3. Nit. `is_covered` compares whole lines exactly, so an ignore file with CRLF line ends or trailing spaces gets
   "Add to" lines it does not need.

## Tests
All in `tests/install-skills.sh`. Each fails on a061e88 for the reason given, except the one marked protect.
- I21. Given a target whose `.gitignore` holds `*.md`, when `install.sh` runs, then it exits non-zero with "ignored by
  git", names the rule (`.gitignore:1:*.md`), and writes nothing. Fails today because: exit 0, the skills are written.
  Given a committed install whose `.gitignore` then gets `.agents/skills/plan-change/` and an untracked `notes.md`
  there, then the run refuses and the file is kept. Fails today because: exit 0, the file is gone.
  Given a committed install whose `.gitignore` then gets `notes.md` and such a file in a skill folder (a file the
  source does not hold), then the run refuses and the file is kept. Fails today because: exit 0, the file is gone.
  Protect: given a target whose `.gitignore` holds rules that match nothing installed (`dist/`, `*.log`), the install
  succeeds and matches the source. Passes today.
- I22. Given a dangling `.claude/skills` link and `--dir .claude/skills`, then the refusal ends with "use --dir with a
  folder that has no link on the way". Fails today because: it says "use --dir <folder>".
  Given `.prettierignore` holding `.agents` with a CRLF line end and `.claude` with trailing spaces, then no "Add to
  .prettierignore" line is printed. Fails today because: both lines are printed.

## Existing tests to update
None.

## Steps
- [x] `tests/install-skills.sh`: I21, I22; seen failing
- [x] `install.sh`: `skill_files`, `under`, `touched_files`, `check_trackable`, `check_all_trackable` (1; I21)
- [x] `install.sh`: `check_trackable` message (2), `is_covered` (3; I22)
- [x] `README.md` "Use it", `install.sh` `usage`, `verification.md`, change-maps "Installed layout"
- [x] Every check and test run

## Decisions
No user decision D1-D17 changes. Choices the finding and the round's brief settle:
- 1: refuse, as in addendum 1, and ask git about the actual files (brief: "check whether ANY file the script would
  write or replace is ignored by the target (git check-ignore on the actual file paths, not only the folder) and
  refuse with a clear message naming the rule or file, changing nothing"). The files are: the stamp, every file the
  source holds under the five skill folders, every file the target already holds under them (the script removes those
  folders before copying, so an ignored file there would be lost unseen: the finding's second case), with `--move`
  every file in `.claude/skills` at its old and new place, and the link.
  The refusal prints each rule as git names it (file:line:rule) and the first ignored path, not every path.
- 3: a trailing carriage return or space is dropped before a line is compared (the review's fix). `--add-ignores`
  still appends LF lines; the finding does not ask to change that.

# Verification: core skills at user level

Ran on 2026-12-08, macOS, Claude Code headless (`claude -p --output-format json --permission-mode acceptEdits`), in a
throwaway `CLAUDE_CONFIG_DIR` and throwaway repos, from a committed scratch clone of this branch. The skills were
installed only by `bash install.sh --user`; each run used maintain-context.

| Run | Scenario | Result |
|---|---|---|
| Install | `install.sh --user` into an empty config | pass: five folders installed; `settings.json` created with `Read(//<config>/skills/**)`; a second run said it already allows the rule |
| R1 | Shared rules arrive in a repo with no rules | pass: `AGENTS.md` has `<!-- prompt-library core 1.0.0: start -->`; the block is byte-identical to `instructions/base/general.md`; 0 `Read` denials of the skills folder |
| R2 | From `mono/packages/web`, root granted with `--add-dir` | pass: `mono/ai-workspace/` written, nothing under `packages/web/ai-workspace/` |
| R3 | From `repo/src/lib`, no grant | pass: nothing written; it named the git root, said it cannot work there, and said to "start the session at `<repo root>` (or grant access to it) and rerun the skill" |
| R4 | Outside git (`plain/notes`) | pass: nothing written; it stopped and asked where `AGENTS.md` and `ai-workspace/` should live |
| R5 | Block at 0.0.1, and a block at 99.0.0 | pass: 0.0.1 replaced by the 1.0.0 text, 99.0.0 left; text outside the markers unchanged in both (`diff` empty); for 99.0.0 it said "Your installed skills are older than that block; update them." |

Addendum 1 runs (same setup, round 2):

| Run | Scenario | Result |
|---|---|---|
| L2 | Skills folder is a symlink to another folder | fail before the fix: the two `Read` calls of maintain-context's own files were denied (the rule named the real path, the skill was read through the link); pass after: rules for both paths, 0 denials, `AGENTS.md` written |
| L1 | Config folder reached through a symlink | not run: Claude Code keeps the login per config path as given, so the linked path was not logged in; the skills path through it is the case L2 covers |
| R6 | `AGENTS.md` with the four rules an earlier maintain-context added, no markers | pass: block added; the four rules listed as duplicates and kept until the user approves; the only line added outside the markers is the context index pointer ("What goes in") |

Every `permission_denials` entry was a `Bash` command outside the run's `--allowedTools` list, except one `Read` of
the repo-root `README.md` in R3, which is the expected denial without a grant.

Addendum 2 (round 3) changed only `install.sh` and text; its cases run the installer for real in throwaway config
folders (`tests/install-skills.sh`):

| Case | Scenario | Result |
|---|---|---|
| I33-I35 | Config path holding a tab, a newline, an escape character | pass: exit 1 naming the control character, nothing written |
| I36 | Skills folder linking to a path holding a tab | pass: refused before copying |
| I37 | Two edited reruns in the same second | pass: two backups side by side, the second named in the output |
| I38 | No `jq`, symlinked skills folder | pass: the new `settings.json` allows both paths |
| I39 | No `jq`, config path holding `"`, run twice | pass: the second run says it already allows the rule |

Full suite: `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes (I1-I39 in `tests/install-skills.sh`).

Not covered: interactive sessions, Windows, other agents' user skill folders (plan "Out of scope").

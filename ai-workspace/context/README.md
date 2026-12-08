# prompt-library

Prompts for Claude Code: always-on instructions that become other repos' `AGENTS.md`, and skills
shipped as plugin packs. This repo's own `AGENTS.md` is its core directives, not a copy of
`instructions/base/general.md`.

## Codemap
| Module | Path | Purpose |
|---|---|---|
| core pack | `plugins/core/` | The five lifecycle skills, one folder each under `plugins/core/skills/` |
| ai-dlc pack | `plugins/ai-dlc/` | `ai-dlc-baseline` skill on top of OpenSpec |
| Instructions | `instructions/base/general.md` | Written into a repo's `AGENTS.md` by maintain-context as the shared rules block (its copy: `plugins/core/skills/maintain-context/general.md`) |
| Skill template | `templates/skill/SKILL.md` | Starting file for a new skill |
| Marketplace | `.claude-plugin/marketplace.json` | Lists the packs; `plugins/<pack>/.claude-plugin/plugin.json` holds each pack's name and version |
| Installer | `install.sh` | Copies the core skills of this checkout into another git repo, where they are committed, or with `--user` into the user's Claude Code skills folder and adds the read rule to its `settings.json`; bash and git (`jq` for the settings merge) |
| Tests | `tests/` | Bash scripts that check the prompt text and pack layout; each prints `PASS` |
| CI | `.github/` | `.github/workflows/checks.yml` runs `.github/scripts/check.sh`; a change under the installed copy alone starts no run (`paths-ignore`) |
| Installed copy | `.agents/skills/` | The released core skills, installed with `install.sh` for work on this repo; `prompt-library.version` there names the version; `.claude/skills` links to it. Never edit it by hand: change `plugins/core/skills/`. The tests read the source, not this copy |
| Change folders | `ai-workspace/changes/` | One folder per change of this repo, with its `plan.md` |

## Dependency rules
- A skill folder links only to files inside itself and works copied alone; checked by
  `tests/library-layout.sh` ("Each skill is self-contained").
- `instructions/base/general.md` is copied into other repos, so it must not link a path that dangles
  there; `tests/library-layout.sh` rejects `_shared` in it.

## Gotchas
- `tests/lifecycle-flow.sh` reads `ai-workspace/changes/five-lifecycle-skills/plan.md`: moving or
  deleting that change folder fails the suite.
- `tests/lifecycle-flow.sh` rejects round-counting words in every skill ("2 rounds", "feedback round",
  "The loop"): write "one approval", not "one approval round".
- `tests/library-layout.sh` rejects the folder names "workflows/" and "hooks/" in `CONTRIBUTING.md`, and "agents/" in
  `README.md` and `CONTRIBUTING.md` unless it is ".agents/": write "pipeline", not the folder name.
- `install.sh` refuses to run from a checkout with uncommitted changes under `plugins/core` (its stamp names the
  commit): to try it on uncommitted work, commit a copy in a scratch clone, as `tests/install-skills.sh` does.
- A rule often lives in several files. Check [change-maps.md](change-maps.md) before editing one.

## Run and test
```bash
DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh
```
It validates the marketplace and every pack with `claude plugin validate`, then runs every
`tests/*.sh` and stops at the first failure. Tool versions and install: `CONTRIBUTING.md` "Before
opening a PR".

## Docs index
| Doc | Holds |
|---|---|
| [change-maps.md](change-maps.md) | Rules that live in more than one file, how to find every place, and the test that checks them |

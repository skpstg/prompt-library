# prompt-library

Prompts for Claude Code: always-on instructions and skills.

| Folder | Contains | Used by |
|---|---|---|
| `instructions/` | AGENTS.md content | Claude Code |
| `plugins/<pack>/skills/` | Skills (`SKILL.md`), including slash commands | Claude Code |
| `install.sh` | Installs or updates the `core` skills in another repo, or for your user | Any agent |
| `templates/` | Starting files for new prompts | Contributors |

## Use it

**Instructions** — the maintain-context skill writes `instructions/base/general.md` into your repo's `AGENTS.md` as
the shared rules block, between versioned markers, and refreshes it only when your skills are newer. Writing the block changes nothing outside the markers;
there the skill adds only what its guide lists, such as the pointer to `ai-workspace/context/`, and moves or removes
your text only with your approval. If the repo also has a `CLAUDE.md`, put `@AGENTS.md` on its
first line so Claude Code reads both. The block takes about 1,450 of the 2,000-token budget maintain-context keeps
for `AGENTS.md`, so in a long `AGENTS.md` it proposes moving repo detail into `ai-workspace/context/`.

**Skills for every repo on your machine** — from a checkout of this repository at the version you want:

```bash
bash install.sh --user
```

It copies the five `core` skills into `${CLAUDE_CONFIG_DIR:-~/.claude}/skills/` and adds to `permissions.allow` in
`settings.json` beside it the rule `Read(//<that skills folder>/**)`, so a skill can read its own files from any repo
(when the folder is reached through a symlink, one rule for the linked path and one for the real path).
It creates `settings.json` when missing; it merges into an existing one with `jq`, keeping every entry (`jq` rewrites
the file's formatting); without `jq` it prints the rule to add by hand. It refuses to replace a newer skill unless
`--allow-downgrade` is given. Before it replaces a skill that differs from the version it installs (your edits, or
an older version), it copies it to `skills-backup/<time>/` beside the skills folder and says so; `skills-backup/` can be deleted once
you have checked it. A skill installed
for your user wins over a committed copy with the same name. Other agents: copy the five folders into your agent's
user skills folder; the read rule is for Claude Code only. Cloud sessions do not read your user skills folder: commit
the skills into the repo instead.

**Skills in a repo** — install the `core` skills into your repo, where you commit them.
The release is the `core` pack, for internal use; `ai-dlc` is not part of the release.
You need bash and git, and a checkout of this repository at the version you want. From that checkout:

```bash
bash install.sh <your-repo>
```

It copies the five `core` skills into `<your-repo>/.agents/skills/`, links `.claude/skills` to that folder so Claude
Code reads it, and writes `prompt-library.version` there (pack, version, source commit). It commits nothing: review
`git diff`, then commit. The same command updates: it refuses when the installed skill folders have uncommitted
changes or the repo holds a newer version, replaces the five folders, and prints the version it moved from and to and
every changed file. `<your-repo>` is the top folder of a git repository that does not ignore the installed folders
or any file in them (`.gitignore`, a rule such as `*.md` included): git must be able to show and undo an update, so
the script refuses, naming the rule, and changes nothing.

- A repo that already has a real `.claude/skills/` folder keeps it: the skills are installed or updated in place.
  `bash install.sh <your-repo> --move` moves every skill in that folder to `.agents/skills/` and creates the link.
- `--dir <folder>` installs into another folder inside the repo and makes no link.
- CI and CD: the script prints the lines to add to the ignore files it finds (`.prettierignore`, `.eslintignore`,
  `.markdownlintignore`, `.stylelintignore`, `.dockerignore`) and the pipeline files that need a path filter.
  `--add-ignores` appends those lines for you; commit the installed skills first, because a second run refuses while
  they are uncommitted. A line counts as present when it is the folder or one of its parents. It never edits a
  pipeline file.

**Claude Code plugin** — a convenience for your own machine, instead of a committed copy. You need
Claude Code, read access to this repository and working git credentials.

```bash
claude plugin marketplace add skpstg/prompt-library
claude plugin install core@prompt-library
```

Update:

```bash
claude plugin marketplace update prompt-library
claude plugin update core@prompt-library
```

### What is released, and its limits

- The five `core` skills are `tested`: a pilot used the `core` pack with 5 developers, on
  pull requests in a real repository. No separate reviewer was named: the pilot developers' use and feedback is the
  review. The changes made after the pilot, from its feedback, were
  checked by tests and QA, not by renewed team use.
  `install.sh` and the `.agents/skills` layout were not part of the pilot. `ai-dlc` is `draft`.
- The `.claude/skills` link to `.agents/skills` is not documented by Claude Code. It was checked on Claude Code
  2.1.330 on macOS and is not verified on Windows. Where it does not work, install into a real folder from the start:
  `--dir .claude/skills`.
- `install.sh --user` and its read rule were checked with headless Claude Code runs on macOS, not in an interactive
  session or on Windows.
- Pipeline files and linters configured in code are not edited: exclude the installed folders there by hand.
- The version changes once per release, so a plugin installed between releases
  can hold newer content under an old version number, and a plugin update arrives only when the version changes.
- No licence: internal use only.
- A version is not released until it is tagged `v<version>`: see [CONTRIBUTING.md](CONTRIBUTING.md) "Releases".

## Where the skills write

Everything goes under `ai-workspace/` in your repo, so it never mixes with docs other tools generate. The skills find
the repo with `git rev-parse --show-toplevel` and write `AGENTS.md` and `ai-workspace/` there, even when the session
starts in a package or subfolder; outside a git repo they stop and ask.

```
ai-workspace/
├── context/                  docs about the codebase, for people and agents
├── local/                    local-only files such as the agent's test account; gitignored
└── changes/
    └── PROJ-123-export-csv/  one folder per change: <ticket>-<slug>, or <slug>; never a date
        ├── plan.md
        └── addendum-1.md     a later change, made after the plan was done
```

## Packs

| Pack | What it gives you |
|---|---|
| `core` | One change lifecycle in five skills: `/core:plan-change` → `implement-change` → `verify-change` → `review-change` → `maintain-context`. `plan-change` proposes a quick or full size, then plans a change test first (user stories, Given/When/Then scenarios, regression tests); you decide what to build, what done means and which approach. `implement-change` builds the approved plan test first under checkable code rules, asks about any choice the plan and the code's conventions do not settle, runs every check the repo has, and leaves committing to you. `verify-change` tests a change through its real consumer, local only: a web app like a user in a real browser (agent-browser), an HTTP API with real requests (curl); it reports a CLI, library, job or other change as blocked, not verified, with a manual checklist, until you run the checklist and paste the output (user-run), and reports results and a severity table in the chat. When a step that runs code cannot run on your machine, these three skills say what is missing and ask: run it in an environment the repo's context names, you run it and paste the output, or stop; what nobody ran is never reported as verified. `review-change` checks the code against the plan and the same code rules; only objective failures block. `maintain-context` creates and updates `ai-workspace/context/` and `AGENTS.md` from verified facts; run it before any commit. Each skill works alone and reports in the chat; you run the next one. `implement-change` records any later change in `addendum-<N>.md`. |
| `ai-dlc` | [AI-DLC](https://github.com/rakesh-rajwar/AI-DLC) spec-driven workflow on top of [OpenSpec](https://github.com/Fission-AI/OpenSpec). Run `openspec init --tools claude`, then `/ai-dlc:ai-dlc-baseline` once per repo. |

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md).

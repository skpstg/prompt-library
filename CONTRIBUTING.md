# Contributing

## Where things go

| You are adding | Put it in | Start from |
|---|---|---|
| Always-on rules for a repo (AGENTS.md content) | `instructions/base/` or `instructions/stacks/` | `instructions/base/general.md` |
| Skill — task know-how, a slash command, a generator or a playbook | `plugins/<pack>/skills/<name>/SKILL.md` | `templates/skill/SKILL.md` |

`instructions/base/general.md` stays under 1,450 tokens (`tests/general-md.sh`), which leaves at least 550 tokens of the
2,000-token AGENTS.md budget for the repo's own facts.

Packs are grouped by audience. `core` is for everyone. To add a pack (e.g. `frontend`), create
`plugins/<pack>/.claude-plugin/plugin.json` and add an entry to `.claude-plugin/marketplace.json`.
The entry `name` and the `plugin.json` `name` must match.

Write slash commands as skills with `disable-model-invocation: true`, not as `.claude/commands/` or
`.prompt.md` files: the library ships skills only.

Skills are self-contained: a skill folder holds every file it needs, links only to files inside
itself, and works when copied alone into a repo's skills folder. A skill works with no other skill
installed; name other skills in plain text as the next step, never as a requirement. A file two
skills both need is an identical copy in each (today `code-rules.md` and `completion-evidence.md`);
no other file is copied. Rules every skill follows go in `instructions/base/general.md`, which
becomes a repo's `AGENTS.md`. The one exception is the shared Rules block (the four bullets from
"Never assume" to "Keep responses minimal"): each skill keeps an identical copy so it works alone. Ship no workflows or hooks: they work in one
harness only. `tests/library-layout.sh` checks all of this.

## Quality bar

- Used on a real repository before it is marked `status: tested`. Say where in the PR.
- Reviewed by someone in the role it targets.
- No contradictory rules. Read the prompt as the model would: if two rules can both apply, which wins?
- `last_verified` is updated whenever someone re-checks the prompt against current tools.

## Before opening a PR

GitHub Actions runs the non-paid checks on pull requests and pushes to `main`, using Ubuntu 24.04,
Node 22.23.2, Python 3.14.7, Claude Code 2.1.314 and OpenSpec 1.14.1. Bash and Git are also required.
With those Node and Python versions available, install the pinned CLIs and run the same checks locally:

```bash
npm install --global @anthropic-ai/claude-code@2.1.314 @fission-ai/openspec@1.14.1
DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh
```

The shared command validates the marketplace and every pack, then runs every script in `tests/`.
Validation must end with `✔ Validation passed`; each test must print `PASS`. The command stops at
the first failure.

# Contributing

## Where things go

| You are adding | Put it in | Start from |
|---|---|---|
| Always-on rules for a repo (AGENTS.md content) | `instructions/base/` or `instructions/stacks/` | `instructions/base/general.md` |
| Skill — task know-how, a slash command, a generator or a playbook | `plugins/<pack>/skills/<name>/SKILL.md` | `templates/skill/SKILL.md` |
| Workflow — a background run of skills (Claude Code only); keep the steps in a skill and have the workflow run it | `plugins/<pack>/workflows/<name>.js` | `plugins/core/workflows/deliver-change-bg.js` |
| Hook (Claude Code only) | `plugins/<pack>/hooks/hooks.json` | `plugins/core/hooks/hooks.json` |

Packs are grouped by audience. `core` is for everyone. To add a pack (e.g. `frontend`), create
`plugins/<pack>/.claude-plugin/plugin.json` and add an entry to `.claude-plugin/marketplace.json`.
The entry `name` and the `plugin.json` `name` must match.

Write slash commands as skills with `disable-model-invocation: true`, not as `.claude/commands/` or
`.prompt.md` files: skills work in Claude Code and every Copilot surface, prompt files do not.

A skill folder holds only that skill's files. A file several skills need lives once in
`plugins/<pack>/skills/_shared/` (no `SKILL.md`, so it is not a skill), and skills link to it as
`../_shared/<file>`. Never copy it into a skill. Name other skills in plain text, not as links,
and when a skill calls another one, say what to do when it is not installed. deliver-change is
the exception: it runs other skills, and says which must be installed. `tests/library-layout.sh`
checks all of this.

## Quality bar

- Used on a real repository before it is marked `status: tested`. Say where in the PR.
- Reviewed by someone in the role it targets.
- No contradictory rules. Read the prompt as the model would: if two rules can both apply, which wins?
- `last_verified` is updated whenever someone re-checks the prompt against current tools.

## Before opening a PR

```bash
claude plugin validate .
```

It must end with `✔ Validation passed`. Then run every script in `tests/`; each must print `PASS`.

If the PR changes a skill, also run its pack's behavioural evals. Every case must pass:

```bash
claude plugin eval plugins/<pack> --scaffold --trust-plugin --allow-tools Bash Write Edit
```

Each case runs 3 times with the plugin and 3 times without it, so a full run costs a few dollars
on your account; add `--case '<skill>-*'` while iterating. A new skill needs at least one case under
`plugins/<pack>/evals/<skill>/<case>/`: a `prompt.md`, a `case.yaml` whose `scaffold_script` builds
the fixture repo (shared repos are in `evals/_fixtures/repos.sh`), and `graders/`. The sandbox blocks
`/usr/bin/git` on macOS, so each prompt says to use the Command Line Tools git instead.
`tests/evals-layout.sh` checks all of this.

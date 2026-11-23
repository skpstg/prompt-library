# prompt-library

Prompts for Claude Code: always-on instructions and skills.

| Folder | Contains | Used by |
|---|---|---|
| `instructions/` | AGENTS.md content | Claude Code |
| `plugins/<pack>/skills/` | Skills (`SKILL.md`), including slash commands | Claude Code |
| `templates/` | Starting files for new prompts | Contributors |

## Use it

**Instructions** — copy into your repo's `AGENTS.md`. If the repo also has a `CLAUDE.md`, put
`@AGENTS.md` on its first line so Claude Code reads both.

**Claude Code** — install a pack:

```bash
claude plugin marketplace add skpstg/prompt-library
claude plugin install core@prompt-library
```

## Where the skills write

Everything goes under `ai-workspace/` in your repo, so it never mixes with docs other tools generate:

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

# prompt-library

Prompts for Claude Code and GitHub Copilot: always-on instructions and skills.

| Folder | Contains | Used by |
|---|---|---|
| `instructions/` | AGENTS.md content | Both tools |
| `plugins/<pack>/skills/` | Skills (`SKILL.md`), including slash commands | Both tools |
| `plugins/<pack>/workflows/` | Background workflows (`.js`), run as `/<pack>:<name>` | Claude Code |
| `plugins/<pack>/hooks/` | Hooks (`hooks.json`) | Claude Code |
| `templates/` | Starting files for new prompts | Contributors |

## Use it

**Instructions** — copy into your repo's `AGENTS.md`. If the repo also has a `CLAUDE.md`, put
`@AGENTS.md` on its first line so Claude Code reads both.

**Claude Code** — install a pack:

```bash
claude plugin marketplace add skpstg/prompt-library
claude plugin install core@prompt-library
```

**GitHub Copilot** — copy a skill folder into your repo's `.claude/skills/` (or `.github/skills/`).
Copying into `.claude/` makes it work for Claude Code users of that repo too.
Copy the skill folder plus `_shared/` from the same pack, side by side: `_shared/` holds the rules
several skills use. `deliver-change` also needs `implement-change`, `verify-change` and
`review-change`.

## Where the skills write

Everything goes under `ai-workspace/` in your repo, so it never mixes with docs other tools generate:

```
ai-workspace/
├── context/                  docs about the codebase, for people and agents
└── changes/
    └── PROJ-123-export-csv/  one folder per change: <ticket>-<slug>, or <slug>; never a date
        ├── plan.md
        ├── test-plan.md
        ├── round-1/          verification.md, screenshots/, review.md
        └── delivery-log.md
```

## Packs

| Pack | What it gives you |
|---|---|
| `core` | Skills for every engineer. `/core:map-codebase` writes onboarding docs under `ai-workspace/context/`; `update-codebase-docs` keeps them accurate. `/core:plan-change` plans a fix or feature test first (user stories, Given/When/Then scenarios, regression tests) with the user deciding what to build, what done means and which approach to take, writes it to the change folder's `plan.md` and records new facts in `ai-workspace/context/`. `implement-change` implements an approved plan test first under checkable code rules, asks about any choice the plan and the code's conventions do not settle and records the answer in the plan, runs every check the repo has, and leaves committing to the user. `verify-change` tests a web app change like a user: it writes a test plan from the plan's scenarios plus regression scenarios for every user flow the changed code reaches, gets it approved, then runs each scenario in a real browser through a code-blind tester subagent and records each round's results in the change folder. `review-change` reviews a change's code in the chat: an independent reviewer subagent checks it against the plan and the same code rules implement-change follows, and reports tagged findings and a verdict, saved per round in the change folder. Unlike Claude Code's built-in `/code-review`, it checks against your plan and code rules. `/core:deliver-change` takes an approved plan to done: it gets the browser test plan approved first, then loops implement-change, verify-change and review-change, sending failed scenarios and Blockers back to the implementer for at most 3 rounds before handing to you, and records a delivery log in the change folder. `/core:deliver-change-bg` runs the same loop as a background workflow that stops whenever it needs your decision. A hook reminds Claude to record facts subagents find into `ai-workspace/context/`. Copilot users copy the folder of each skill they want from `skills/`, plus `skills/_shared/`; `skills/deliver-change/` also needs `skills/implement-change/`, `skills/verify-change/` and `skills/review-change/` |
| `ai-dlc` | [AI-DLC](https://github.com/rakesh-rajwar/AI-DLC) spec-driven workflow on top of [OpenSpec](https://github.com/Fission-AI/OpenSpec). Run `openspec init --tools claude,github-copilot`, then `/ai-dlc:ai-dlc-baseline` once per repo. Copilot users copy `skills/ai-dlc-baseline/` |

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md).

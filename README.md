# prompt-library

Prompts for Claude Code and GitHub Copilot: always-on instructions, skills and subagents.

| Folder | Contains | Used by |
|---|---|---|
| `instructions/` | AGENTS.md content | Both tools |
| `plugins/<pack>/skills/` | Skills (`SKILL.md`), including slash commands | Both tools |
| `plugins/<pack>/agents/` | Subagents (Claude format) | Claude Code; Copilot in VS Code |
| `templates/` | Starting files for new prompts | Contributors |

## Use it

**Instructions** — copy into your repo's `AGENTS.md`. If the repo also has a `CLAUDE.md`, put
`@AGENTS.md` on its first line so Claude Code reads both.

**Claude Code** — install a pack:

```bash
claude plugin marketplace add skpstg/prompt-library
claude plugin install core@prompt-library
```

**GitHub Copilot** — copy a skill folder into your repo's `.claude/skills/` (or `.github/skills/`),
and a subagent file into `.claude/agents/`. Copying into `.claude/` makes it work for Claude Code
users of that repo too.

## Packs

| Pack | What it gives you |
|---|---|
| `core` | Skills and subagents for every engineer. `/core:map-codebase` writes onboarding docs under `docs/`; `update-codebase-docs` keeps them accurate. `/core:plan-change` plans a fix or feature test first (user stories, Given/When/Then scenarios, regression tests) with the user making every decision, writes it to `plans/<slug>.md` and records new facts in `docs/`. `implement-change` implements an approved plan test first under checkable code rules, asks before any decision the plan does not settle and records it in the plan, runs every check the repo has, and leaves committing to the user. `verify-change` tests a web app change like a user: it writes a test plan from the plan's scenarios plus regression scenarios for every user flow the changed code reaches, gets it approved, then runs each scenario in a real browser through the code-blind `verify-change-tester` subagent and records the results in `plans/<slug>-verification.md`. `review-change` reviews a change's code in the chat: the independent `review-change-reviewer` subagent checks it against the plan and the same code rules implement-change follows, and reports tagged findings and a verdict. Unlike Claude Code's built-in `/code-review`, it checks against your plan and code rules. Copilot users copy `skills/map-codebase/` and `skills/update-codebase-docs/`, plus `skills/plan-change/` for planning, `skills/implement-change/` for implementing, `skills/verify-change/` with `agents/verify-change-tester.md` for verifying, and `skills/review-change/` with `skills/implement-change/` and `agents/review-change-reviewer.md` for reviewing |
| `ai-dlc` | [AI-DLC](https://github.com/rakesh-rajwar/AI-DLC) spec-driven workflow on top of [OpenSpec](https://github.com/Fission-AI/OpenSpec). Run `openspec init --tools claude,github-copilot`, then `/ai-dlc:ai-dlc-baseline` once per repo. Copilot users copy both `skills/ai-dlc-baseline/` and `agents/ai-dlc-baseline-reviewer.md` |

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md).

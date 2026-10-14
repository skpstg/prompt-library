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
| `core` | Skills and subagents for every engineer |
| `ai-dlc` | [AI-DLC](https://github.com/rakesh-rajwar/AI-DLC) spec-driven workflow on top of [OpenSpec](https://github.com/Fission-AI/OpenSpec). Run `openspec init --tools claude,github-copilot`, then `/ai-dlc:ai-dlc-baseline` once per repo. Copilot users copy both `skills/ai-dlc-baseline/` and `agents/ai-dlc-baseline-reviewer.md` |

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md).

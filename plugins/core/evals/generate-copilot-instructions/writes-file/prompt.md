---
max_turns: 60
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]
append_system_prompt: 'If `git` fails in this environment, run it as /Library/Developer/CommandLineTools/usr/bin/git instead.'
---

/core:generate-copilot-instructions

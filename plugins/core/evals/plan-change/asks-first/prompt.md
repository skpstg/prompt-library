---
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]
append_system_prompt: 'If `git` fails in this environment, run it as /Library/Developer/CommandLineTools/usr/bin/git instead.'
---

Plan a change: the report should show the number of items next to the total.

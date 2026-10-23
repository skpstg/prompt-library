---
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]
append_system_prompt: 'If `git` fails in this environment, run it as /Library/Developer/CommandLineTools/usr/bin/git instead.'
---

While working on the cart I found that total() in lib/price.js returns 0 for an empty cart. The docs say something else. Please fix the docs.

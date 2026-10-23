---
max_turns: 60
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Agent, TodoWrite]
append_system_prompt: 'If `git` fails in this environment, run it as /Library/Developer/CommandLineTools/usr/bin/git instead.'
---

Write the browser test plan for the item-count change so I can approve it before it is implemented. For any regression flow you find, the expected outcome is that the cart page still lists its items and shows the total as before.

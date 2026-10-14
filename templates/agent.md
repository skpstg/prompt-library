---
name: my-agent-name
description: When the main agent should delegate to this subagent. Keep it short; it is always in context.
# tools: Read, Grep, Glob   # Claude Code tool names; leave out unless needed (Copilot tool-name support is unverified)
metadata:
  owner: your-github-handle
  status: draft                # draft | tested | deprecated
  last_verified: "YYYY-MM-DD"  # set when status becomes tested
---

You are a ... When invoked, ...

<!-- Everything below the frontmatter becomes the subagent's system prompt. -->

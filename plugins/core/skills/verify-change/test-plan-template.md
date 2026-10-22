# Test plan template

Keep every section. Write "None" when a section does not apply, so the reader knows it was
checked. Write scenarios in the user's words: what they see and click. No code, selectors or URLs a
user would not know. Never write a password or other secret.

```markdown
# Verification: <Change title>
Status: draft | approved on YYYY-MM-DD | run on YYYY-MM-DD
Plan: [<slug>.md](<slug>.md) | None
Tester: subagent | main agent (not code-blind)

## Scope
Base: <merge-base commit> on <default branch>. Head: <commit> plus uncommitted and untracked changes.
<Or, before any code changes: Planned from plans/<slug>.md Context and Steps.>

| Changed file: symbol | Reaches the user through | Scenario |
|---|---|---|
<Every changed file and symbol. A change no page reaches says "not reachable from the UI" in the
second column. A plan scenario no user can see in the browser is listed here as "not visible in the
browser".>

## Environment
URL: <app URL>
Started with: <command>
Browser tool and viewport: <playwright-cli | agent-browser>, <size>
Login: <handed to the user, logged in as <role> | not needed; never the password>

## Summary
| Scenario | Source | Result |
|---|---|---|
<One row per scenario. Filled in when the run ends.>

## Scenarios

### 1. <Scenario name>
Source: plan story "<story title>" | regression: <user flow>
Setup outside the UI: <what was set up and the documented route used, or None>

  Given <starting state>
  When <user action>
  Then <what the user sees>

Result: not run | pass | fail | blocked
Actual: <what was on screen at the Then, or where it stopped and why>
Steps to reproduce: <numbered user actions, for a failure; otherwise n/a>
Screenshot: <path under plans/<slug>-verification/, or "not saved: <reason>">
Reproduced on retry: yes | no | n/a
Evidence: <console errors and failed network requests, or None>
```

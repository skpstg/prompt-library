# Report template

Both parts are written in the chat. Nothing is saved to a file. Keep every section. Write "None"
when a section does not apply, so the reader knows it was checked. Write scenarios in the user's
words: what they see and click. No code, selectors or URLs a user would not know. Never write a
password or other secret.

## Scenarios

Written before the run:

```markdown
# Scenarios: <Change title>
Plan: plan.md | None

## Scope
Consumer: browser: <traced page/flow evidence>
Verified: <uncommitted changes | commit <id> | branch <name>>, base <commit>
<Or, before any code changes: Planned from plan.md Context and Steps.>

| Changed file: symbol | Reaches the user through | Scenario |
|---|---|---|
<Every changed file and symbol. A change no page reaches says "not reachable from the UI" in the
second column. A plan scenario no user can see in the browser is listed here as "not visible in the
browser".>

### 1. <Scenario name>
Source: plan story "<story title>" | regression: protect row "<behaviour>"
Setup outside the UI: <what to set up and the documented route, or None>

  Given <starting state>
  When <user action>
  Then <what the user sees>
```

## Results

Written when the run ends:

```markdown
# Verification: <Change title>
Outcome: passed | blocked | failed

## Environment
URL: <local app URL>
Started with: <command>
Browser: agent-browser, <viewport>
Login: <user logged in as <role> | agent account | not needed; never the password>

## Summary
| Scenario | Source | Result |
|---|---|---|
<One row per scenario. Passed requires every scenario to have run and passed. Zero scenarios, a
missing result or a blocked scenario cannot mean passed.>

## Bugs found
| Severity | Scenario | Steps to reproduce | Expected | Actual |
|---|---|---|---|---|
<One row per failed scenario: Critical or Major. "None" if nothing failed.>

## Scenario results

### 1. <Scenario name>
Result: pass | fail | blocked
Actual: <what was on screen at the Then, or where it stopped and why>
Steps to reproduce: <numbered user actions, for a failure; otherwise n/a>
Reproduced on retry: yes | no | n/a
Evidence: <console errors and failed network requests, or None>

## Observations
| Minor | Where | What you saw |
|---|---|---|
<Loading, empty and error states, console errors, mobile viewport and off-script findings. They
never fail the run. "None" if there are none.>
```

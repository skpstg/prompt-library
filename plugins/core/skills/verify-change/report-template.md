# Report template

Both parts are written in the chat. Nothing is saved to a file. Keep every section. Write "None"
when a section does not apply, so the reader knows it was checked. Write browser scenarios in the user's
words: what they see and click. No code, selectors or URLs a user would not know. Write API
scenarios as the client's requests and what it gets back. Never write a password, token or other
secret: show it as `<redacted>`.

## Scenarios

Written before the run:

```markdown
# Scenarios: <Change title>
Plan: plan.md | None

## Scope
Verified: <uncommitted changes | commit <id> | branch <name>>, base <commit>
<Or, before any code changes: Planned from plan.md Context and Steps.>

| Changed file: symbol | Consumer | Evidence | Scenario |
|---|---|---|---|
<Every changed file and symbol. Consumer: browser | HTTP API | CLI, library, job or another kind
(scenario "not verified") | none (scenario "not-applicable", with the user's approval). Evidence: the
caller chain, page or route. A plan scenario no consumer can observe is listed here as "not visible
to a consumer".>
Classification confirmed by the user: yes, <when or in which message>

### 1. <Scenario name>
Mode: browser | API
Source: plan story "<story title>" | regression: protect row "<behaviour>"
Setup outside the UI: <what to set up and the documented route, or None>

  Given <starting state>
  When <user action, or the request the client sends>
  Then <what the user sees, or the status code, headers, body and effects the client observes>
```

## Results

Written when the run ends:

```markdown
# Verification: <Change title>
Outcome: passed | blocked | failed

## Environment
URL: <local app URL>
Started with: <command>
Browser: agent-browser, <viewport> | not needed
API client: curl <version> | not needed
Login: <user logged in as <role> | agent account | not needed; never the password>

## Summary
| Scenario | Source | Result |
|---|---|---|
<One row per scenario. Passed requires every scenario to have run and passed. A missing result, a
blocked scenario or a row under Not verified without a user-run pass cannot mean passed.
Zero scenarios can mean passed only when Not verified has at least one row and
every row is `pass (user-run)`.>

## Not verified
| Changed file: symbol | Consumer | Manual checklist: what to run and what to see | Result |
|---|---|---|---|
<Each change whose consumer neither mode supports. Result: blocked | pass (user-run) | fail (user-run),
with the exact commands the user ran and the lines of the pasted output that show it, secrets as
`<redacted>`. Only the user's pasted output makes a pass; each blocked or failed row decides the
outcome. "None" if every change was verified by a scenario.>

## Bugs found
| Severity | Scenario | Steps to reproduce | Expected | Actual |
|---|---|---|---|---|
<One row per failed scenario: Critical or Major. "None" if nothing failed.>

## Scenario results

### 1. <Scenario name>
Result: pass | fail | blocked
Ran: here | user-run (API only: the user ran the requests below and pasted the responses)
Actual: <what was on screen, or the response, at the Then, or where it stopped and why>
Request: <API only: each exact request, method, URL, headers and body, secrets as `<redacted>`; else n/a>
Response: <API only: each observed status code, headers and body; else n/a>
Steps to reproduce: <for a failure: numbered user actions, or the requests, for an API scenario; otherwise n/a>
Reproduced on retry: yes | no | n/a
Evidence: <console errors and failed network requests, or None>

## Observations
| Minor | Where | What you saw |
|---|---|---|
<Loading, empty and error states, console errors, mobile viewport and off-script findings. They
never fail the run. "None" if there are none.>
```

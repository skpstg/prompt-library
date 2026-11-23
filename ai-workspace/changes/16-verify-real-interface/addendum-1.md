# Addendum 1: Keep secrets off the command line; API wording in the report and severity
Status: done on 2026-11-23
Base commit: cc66680
Reason: review feedback

## What to change
Review S728 (score 8.5/10, verdict clean) on cc66680:
- should-fix, `verify-change/SKILL.md` (API run step and Login): "Neither says how to keep the token or password out
  of the command line. The agent's own tool call then shows the secret in the transcript and the process list, even
  though the report redacts it. Fix: say to read the header or body from a file in the working folder, e.g.
  `curl -H @<working folder>/auth-header` and `--data @<working folder>/login.json`, so the secret never appears in a command."
- nit, `report-template.md`: `Classification confirmed by the user: yes` is a fixed value, so a model fills it in
  without asking. Fix: `yes, <when or in which message>`.
- nit, `report-template.md`: `Steps to reproduce` describes a browser failure only. Fix: add "or the requests, for an API scenario".
- nit, `SKILL.md` Severity: Critical "the user cannot finish the flow" is worded for the browser. Fix: "the user or client".

The review's second should-fix (a repo with only CLI, library, job or skill consumers can only reach `blocked`
until #29) is with the user; nothing changes for it here.

## Tests
All in `tests/verify-change-skill.sh`.
- N14. Given the skill, when an API scenario needs a token or a login body, then it reads them from files in the
  working folder (`-H @`, `--data @`) and never puts a secret in a command. Fails today because the skill does not say `-H @`.
- N15. Given the report template, then the confirmation line asks when or in which message the user confirmed.
  Fails today because the line is the fixed `yes`.
- N16. Given the report template, then Steps to reproduce also covers an API scenario's requests. Fails today
  because it names user actions only.
- N17. Given the skill's Severity table, then Critical says "the user or client". Fails today because it says "the user".

## Existing tests to update
None.

## Steps
- [x] `tests/verify-change-skill.sh`: add N14-N17 and see each fail.
- [x] `verify-change/SKILL.md`: run step 5.2 and Login read secrets from working-folder files; Severity Critical (N14, N17).
- [x] `verify-change/report-template.md`: confirmation line and Steps to reproduce (N15, N16).

## Decisions
None.

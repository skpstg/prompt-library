## AI-DLC workflow

`ai-dlc/` (architecture, domain model, business rules, conventions, test coverage, learnings) and
`openspec/specs/` are ground truth for this repo. Keep them in sync with the code.

- Every behavior change goes through OpenSpec: propose it (`/opsx:propose` in Claude Code,
  `/opsx-propose` in Copilot), wait for the user to approve the proposal, then apply and archive.
- Changes with no behavior change skip OpenSpec: typos, comments, docs, formatting, renames, and
  dependency bumps with no API change.
- If unsure whether a change alters behavior, ask.

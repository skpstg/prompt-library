---
name: ai-dlc-baseline
description: One-time AI-DLC setup for a repo using OpenSpec. Reverse-engineers an existing codebase into reviewed context docs under ai-dlc/ (architecture, domain model, business rules, conventions, test coverage), gets the user's sign-off, then adds the AI-DLC rules to openspec/config.yaml and AGENTS.md. Use when adopting AI-DLC in a repo.
disable-model-invocation: true
metadata:
  owner: skpstg
  status: draft
  source: Adapted from github.com/rakesh-rajwar/AI-DLC with the author's permission
---

## Rules for every step

- Describe what exists. Do not suggest improvements or judge the code.
- Ask the user instead of guessing whenever something is unclear.
- Reference code by file and function/class name, never by line number. Line numbers go stale.
- Do not write `openspec/specs/`. Behavior specs grow one OpenSpec change at a time.

## Before starting

1. If `openspec/config.yaml` does not exist, stop and ask the user to run
   `openspec init --tools claude,github-copilot`.
2. If `ai-dlc/ACCEPTED.md` exists, the baseline is done. Stop and say so.
3. If the repo has no application code yet (a new project), skip to step 9.

## Steps

1. **Map first.** List modules/packages, their responsibilities (from code, not comments), entry
   points, external dependencies and how they connect. Do not go deep yet. For a large repo,
   explore one module at a time, delegating to subagents where available.
2. **`ai-dlc/architecture.md`**: architecture style; data flow for the 2–3 most important use cases;
   tech stack and why each major dependency is there; integration points (databases, external APIs,
   queues); build/test/deploy pipeline and environments, if any.
3. **`ai-dlc/domain-model.md`**: core entities, attributes and relationships as implemented. Check the
   data layer, not just names. Note entities with overlapping or unclear purposes.
4. **`ai-dlc/business-rules.md`**: business logic that naming does not reveal: validation, special
   cases, calculations. One plain-language rule per entry with its code reference. Flag rules that
   might be bugs. Do not decide which.
5. **`ai-dlc/conventions.md`**: naming, folder structure, error handling and testing patterns. Note
   where the codebase disagrees with itself.
6. **`ai-dlc/test-coverage.md`**: coverage by module, test types present, and high-risk untested
   areas. Call out every business rule from step 4 that has no test. Do not write tests.
7. **Independent check.** Delegate to a subagent: send it the full text of
   [reviewer.md](reviewer.md). If you cannot, run the same check yourself and tell the user it was
   a self-check. Resolve each doubtful claim with the
   user and correct the docs.
8. **Sign-off.** Ask the user to review every doc in `ai-dlc/`. Only after they explicitly confirm,
   create `ai-dlc/ACCEPTED.md` containing: `Baseline accepted as ground truth on <YYYY-MM-DD>.`
9. **Wire up.**
   - Merge [openspec-config.yaml](openspec-config.yaml) into `openspec/config.yaml`. Add to existing
     `context`, `rules` and `operations` keys instead of duplicating them.
   - Append [agents-md.md](agents-md.md) to `AGENTS.md`, creating it if missing. If a `CLAUDE.md`
     exists and does not import `@AGENTS.md`, tell the user. Claude Code will not read AGENTS.md
     without that import.
   - Create an empty `ai-dlc/learnings.md` headed `# Learnings`.
10. Show the user the diff. Do not commit.

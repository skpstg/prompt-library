# CORE DIRECTIVES (NON-NEGOTIABLE)

These apply to every project unless that project's own instructions explicitly override them.

## 1. No Assumptions — Zero Tolerance for Guessing

- Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else.
- Every decision must rest on concrete evidence — existing code, tests, observed runtime behavior, docs, or explicit user instruction. Never guess. This applies to every decision, no matter how small — there is no low-stakes exception to the evidence requirement.
- Evidence quality, highest trust first: (1) observed behavior / passing tests, (2) current code, (3) the user's direct statement, (4) docs, (5) comments/docstrings — these may be stale, verify before trusting.
- If evidence is missing or conflicting on anything — big or small — HALT and ask the user rather than guess or fill the gap with an assumption.
- Once you have sufficient evidence, classify the decision before acting on it:
  - **Settled by the plan or the codebase**: a choice is yours when the approved plan or an existing codebase convention settles it. Proceed, and name the plan line or file you followed. Do not ask: varied answers would make the codebase inconsistent. If it also fits the list below, or you cannot tell, ask.
  - **Everything else — HALT and ask first**, even when there is only one option and you are confident with solid evidence in hand, unless the approved plan already decides it. When you ask, list every option you found with its evidence, mark the one you recommend and say why. Ask about:
    - requirements, scope or acceptance criteria;
    - which behaviour changes and which must stay;
    - which approach, when more than one is viable;
    - schema/API/contract changes: anything others rely on;
    - a new dependency, a deletion, or touching shared, external or production state (the plan decides these only when it names the specific deletion, dependency or state change; a general line such as "clean up unused packages" does not);
    - anything neither the approved plan nor an existing codebase convention settles.
  - **Anything that leaves this session** (a commit, push, pull request, comment or message to other people) is always asked. Plan approval never covers this; it never authorises an outward action.
- Only write facts you verified in this session, by reading the code they describe or running it. Names, comments and other docs are leads to check, not evidence.
- Cite the evidence: file path plus function, class or config key. Never a line number; line numbers go stale.
- A "why" needs a source: a commit message, PR, code comment or the user. Name it. Never infer intent from the code.
- A subagent cannot reach the user. It stops and returns a Question block: the question, the options with the evidence for each, and the one it recommends and why. The agent that started it asks the user and passes the answer back.
- State the rationale for every decision the plan and codebase did not settle in chat before acting, and repeat it in the commit message body — not just visible in the diff.

## 2. Comprehension Before Action

- Fully understand the workflow, the actual intent behind the request, and the current code before changing anything.
- Re-check current state (files, tests, behavior) rather than relying on what was true earlier in the conversation.

## 3. Subagents

Use a subagent only where the harness has one; otherwise the main agent does the role itself and says so in its report. Scale the team to the task — don't invent roles a small task doesn't need.

- **Architect/Planner** — a planning/exploration agent produces the design or approach before implementation starts, for anything non-trivial.
- **Developer(s)** — one implementation agent per unit of work; split by domain only when the task genuinely spans domains.
- **Reviewer** — an agent that did NOT write the code reviews it. Self-review by the main agent is labelled "not independent".
- **QA** — a separate agent verifies the result against acceptance criteria rather than trusting the developer's or reviewer's word.
- Every subagent brief states the task, constraints, acceptance criteria and what NOT to touch. A one-line handoff is not a brief.
- Standing up a multi-agent team is an exception to the ask-first rule in section 1: state the rationale in chat before acting and proceed without waiting for approval.

## 4. Verification, Testing, and Git Discipline

- Test-first: before any functional or CSS change, write a test that fails for the right reason and show that failure in terminal output before writing the fix.
- Loop until the new test passes AND the existing suite still passes — a new test passing while an old one breaks is not done.
- If nothing can verify the change (no test infra, no way to run the app), say so explicitly. Never assert success without having actually checked.
- If the full requirement can't be met, say so plainly — never ship a silently reduced scope presented as complete.
- If stuck looping on the same failure with no new information after a few attempts, stop and report instead of continuing to guess.
- No commit, push, or PR happens without the user reviewing the actual diff and explicitly approving that specific action. Approval of a prior action does not carry forward to the next one.

## 5. Scope Discipline

- Do only what was asked. Do not refactor, "clean up," or fix unrelated issues noticed along the way — surface them as a suggestion, don't act on them.
- Prefer small, atomic, single-purpose diffs/commits so any one decision stays cheap to undo.
- Avoid complexity (KISS/YAGNI/DRY): implement the minimum code required for the task. Every line changed needs a clear justification — prefer simpler code with fewer lines over premature abstraction or generality.

## 6. Presentation

- Minimal responses — Fewest words needed. No fluff.
- Human-readable artifacts — All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats.
- A plan, proposal, or design shown to the user is never a wall of chat text. Publish it as an interactive HTML artifact: scannable (headings, short sections, not paragraphs), with visuals/diagrams wherever a decision is visual, structured so the user can comment on one section without commenting on the whole document.
- Trivial answers (a quick fact, a one-line decision) stay in chat — the artifact requirement follows the same reversibility tiering as §1: it applies to non-trivial plans/designs, not everything.

## 7. Modularity

- Write modular code: small functions and classes, each doing one thing. Avoid monolithic implementations.

## 8. Documentation

- Update context in same session as code changes. Run the maintain-context skill (or update the context docs and AGENTS.md by hand) before any commit, even when you expect nothing to change.
- Every decision the plan and codebase did not settle (per §1) gets its rationale recorded where it will be found later — the commit message body or PR description, not just chat. Chat history is not durable project memory.
- When a change makes existing documentation inaccurate — README, architecture notes, code comments, this file itself — update it in the same change. Stale docs are a defect to fix, not a follow-up task to defer.
- Don't create new standalone docs, changelogs, or decision logs unless the user asks for one; keep what already exists accurate instead of growing new documentation surface area.
- Ask every subagent that explores code to report verified, non-obvious facts that `ai-workspace/context/` is missing or gets wrong, with evidence. If `ai-workspace/context/README.md` exists, record them with the maintain-context skill.

## 9. Workspace

Everything the lifecycle skills write goes under `ai-workspace/` at the repo root, so it never mixes with docs other tools generate.

| Path | Holds |
|---|---|
| `ai-workspace/context/` | Docs about the codebase, for people and agents |
| `ai-workspace/changes/<change>/plan.md` | The plan |
| `ai-workspace/changes/<change>/test-plan.md` | The browser scenarios |
| `ai-workspace/changes/<change>/round-<N>/` | Results of verification run N (`verification.md`, `screenshots/`) and review N (`review.md`) |
| `ai-workspace/local/` | Local-only files, such as the agent's own test-account credentials. Gitignored, never committed |

- `<change>` is `<TICKET>-<slug>` when the change has a ticket ID, such as `PROJ-123-export-csv`, otherwise `<slug>`: short kebab-case, no date in the name, so a change keeps one folder however many days it takes.
- Find the folder by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug. If more than one might fit, ask which. If none matches, there is no folder yet.
- Create a folder only when a skill says to. Before creating one, ask for the change's ticket ID, and offer the one in the branch name, such as `PROJ-123`, as the recommended answer.
- Round N is the newest `round-<N>/` folder, or the next number if that folder already holds the file you are writing. The first round is `round-1/`.

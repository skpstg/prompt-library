---
name: maintain-context
description: Make a repo's context correct. Creates or updates ai-workspace/context/ (overview and codemap, module notes, key flows, reuse catalogue, change maps, glossary, decisions, environments) from facts verified in the code, and creates or updates AGENTS.md (short, with the shared rules) so every agent session starts with it. After a change it starts from the change folder's plan and reports, fixes statements that drifted, and closes out the change folder. Also sets up CLAUDE.md and path-blocking settings. Run it before any commit. Use when asked to document or onboard a codebase, refresh its context, or after any change.
metadata:
  owner: skpstg
  version: 1.0.0
  status: tested
  last_verified: "2026-11-23"
---

## When to use

- After a change, before any commit.
- You learned a non-obvious fact about the codebase, or found a statement in the docs that the code
  contradicts.
- The repo has no `ai-workspace/context/` or no `AGENTS.md`.
- The user asks to document or onboard a codebase.

## When NOT to use

- To record plans, intentions or anything you have not verified in the code.

## Rules

- Never assume. If you are unsure of a fact, a term or what the user wants, stop and ask. Only write facts you verified in this session, citing file path plus function, class or config key, never a line number. If the user cannot confirm a fact, leave it out.
- Ask with your ask-the-user tool (`AskUserQuestion` in Claude Code) and wait for the answer; list every option you found, mark the one you recommend and say why. A subagent cannot ask: it returns a Question block (the question, the options with their evidence, its recommendation) and stops.
- Ask first, decide little: decide only what the approved plan or an existing codebase convention settles; ask about everything else, even when there is only one option. That covers requirements, scope and what "done" means, which behaviour changes, which approach, anything others rely on (an API, a schema, a config key), a new dependency or a deletion, shared or production state, and anything that leaves this session (a commit, push, pull request or message). Plan approval never covers that last one. Name the plan line or file you followed.
- Keep responses minimal and every file you write human-readable (AGENTS.md has the full rules).
- Repo root: `AGENTS.md` and `ai-workspace/` live at the git root, found with `git rev-parse --show-toplevel`, even when the session starts in a package or subfolder. Outside a git repo, stop and ask. If you may not write at the root, say so and suggest starting the session at the repo root.
- Change folder: `ai-workspace/changes/<TICKET>-<slug>/`, or `<slug>` when there is no ticket, never a date. Find it by listing `ai-workspace/changes/`. Match the ticket ID first, then the slug; ask which if several fit. This skill never creates it.
- Write only under `ai-workspace/context/`, in the [structure](structure.md); the change folder's plan status; `AGENTS.md`; `CLAUDE.md`; and the path-blocking settings in step 5, as [agents-md.md](agents-md.md) says. Create a file when you have a verified fact for it and no existing file is its home.
- Do not commit.

### What is worth writing, and how

- Write it only if someone new to the repo would get it wrong, or lose real time, without it. Leave out what a file listing, a package manifest or reading one file already tells them. Describe what exists; do not recommend changes or judge the code.
- One fact, one home: elsewhere, link to it. Change the existing sentence instead of adding a new one. If a statement is wrong, fix or delete it; a shorter doc is a good outcome.
- Point to code by path and symbol. Never a line number. Do not copy code into docs. Keep the format of the file you are editing.

## Steps

1. **Find the state.** Check whether `ai-workspace/context/README.md` and `AGENTS.md` exist, and
   find the change folder for the work at hand, as the Rules say. If the context does
   not exist, survey the repo: list the top-level modules, entry points, build and test commands,
   external systems and which modules import which. Read the imports; do not infer from names.
   If it exists, this is a refresh.
2. **Gather leads.** Start from the change folder: `plan.md` (Context and Decisions) and each
   `addendum-<N>.md` show what the change touched and what was learned. Read the README,
   contributing guides and `AGENTS.md` too. All of these are leads, not facts.
3. **Verify every fact against the code.** Check each existing statement; fix or delete the ones
   that are wrong and keep the rest. For each module you document, find:
   - what it owns and what nearby code it does not own
   - its public interface and invariants
   - reusable helpers, and any duplicates of them elsewhere
   - rules or features implemented in more than one place. Search the whole repo for their
     identifiers, constants and config keys so no place is missed, and note which tests cover them
   - domain terms and the different names the code uses for them
   - the reasons behind surprising choices, from commit messages, PRs or comments

   A module may go to a subagent where the harness has one; nothing here needs it.
4. **Write.** Create or edit files in the structure, as the fact needs: a new file or an existing one.
   Change the existing sentence instead of adding a new one.
5. **AGENTS.md and harness files.** Follow [agents-md.md](agents-md.md): create `AGENTS.md` when it
   is missing, write or refresh the shared rules block, add to it or edit its facts only when an every-session
   fact changed (a command, a rule, a pointer) and never add history, keep it within the token budget (slim it as
   agents-md.md "Size" says when it is over), make sure `CLAUDE.md` imports it with `@AGENTS.md` if
   the repo has one, and, once the user approves the list, write the path-blocking settings for Claude Code and OpenCode.
   Other harnesses: list the setting to apply by hand in your report.
6. **Check.** Confirm every path and symbol you cited exists. Run every search command you wrote and
   confirm it finds every place listed. Check every link between context docs resolves and the
   README index lists every doc. Confirm `AGENTS.md` is within the token budget in agents-md.md
   (report the estimate) and holds no history.
7. **Close out the change folder.** Ask the user whether the change is done. Only on a yes, confirm the
   folder holds its plan and addenda, as far as they apply, and set the plan's status to
   `done on <YYYY-MM-DD>`. List anything missing.
8. **Report:** the files created and changed, with one line of evidence per change; the risks you
   saw, such as a rule with no test or duplicated helpers (do not fix them); and the settings to
   apply by hand for other harnesses. If nothing needed updating, say so and what you checked.
   Show the diff. Do not commit.

## When to run it

Run it when the change is done, or when you learned something non-obvious about the codebase; the agent decides when. Always run it before any commit, even when you expect nothing to change: then report that nothing needed updating and what you checked. It is an instruction, not a hook, so it works in every harness.

Next: the user commits

## Known failure modes

- Writing a fact from the plan or a report without checking the code.
- Recording what the code should do instead of what it does.
- Letting `AGENTS.md` grow past the token budget, or turning it into a changelog, instead of moving
  detail into the context docs.

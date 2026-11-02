# AGENTS.md and harness files

`AGENTS.md` is loaded into every agent session. Claude Code's documentation says to target under
200 lines (longer files reduce adherence), to write instructions concrete enough to verify, to group
them under headings, and warns that contradictory instructions get picked arbitrarily.

## What goes in

- The project in one line.
- The required rules below.
- The exact commands to build, test, lint and type-check.
- A pointer to `ai-workspace/context/README.md` for everything else.
- Gotchas a new person would get wrong, and where things live, as paths.

Leave out what a file listing or a manifest already shows, long reference material, per-feature
notes and credentials. Write each instruction concrete enough to verify: "Run `npm test` before
committing", not "Test your changes".

## Required rules

Add each one that is missing, matching by meaning so nothing is duplicated.

- Minimal responses — Fewest words needed. No fluff.
- Update context in same session as code changes.
- Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else.
- Human-readable artifacts — All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats.

If an existing rule says "never decide without asking" or contradicts the third rule, show the user
both and ask which to keep.

## Size

Keep it under 200 lines. Move detail into `ai-workspace/context/` docs and link to them when it is
longer, and delete statements the code now contradicts.

## Harness files

`AGENTS.md` is the one source. Per each harness's own documentation (checked 2026-11-02):

- Claude Code reads `CLAUDE.md`, and reads `AGENTS.md` directly only when no `CLAUDE.md` exists. If
  the repo has a `CLAUDE.md`, make sure it contains `@AGENTS.md`, which expands in place. If it has
  none, create nothing.
- GitHub Copilot, Copilot CLI, pi, OpenCode, Codex and Antigravity read `AGENTS.md` directly. Create
  no pointer file for them.

## Path blocking

No harness has a hard-blocking `.xxxignore` file. The documented mechanisms are settings. The aim is
to keep secrets and context bloat out of the agent's reach.

Build the deny list from evidence:

- Secrets: each `.env` file the repo has except `.env.example`, found with
  `find . -name '.env*' -not -path '*/node_modules/*'` and listed by exact path (a deny entry beats
  allow and cannot exclude `.env.example`, so no `.env*` pattern), and key and certificate files (`*.pem`, `*.key`, `*.p12`).
- Context bloat: only dependency, build-output, cache, coverage and log paths that the repo's own
  `.gitignore` already lists, such as `node_modules/`, `dist/`, `coverage/` or `*.log`. Do not add a
  path the repo does not have or does not ignore.
- Never lockfiles (dependency changes need them) and never `ai-workspace/local/` (the agent's
  credentials live there).

Show the user the deny list, with the reason for each entry, and ask with your ask-the-user tool
whether to write it, remove entries or skip. Write nothing before they approve. Merge into existing
settings and never remove an entry.

- Claude Code: `permissions.deny` in `.claude/settings.json`, as `Read(./path/**)` entries. This
  blocks the built-in tools and recognised shell file commands such as `cat`; it does not stop
  `grep -r .` or a script.
- OpenCode: `permission` in `opencode.json`. Read the current syntax on
  https://opencode.ai/docs/permissions/ before writing; do not guess it.
- Other harnesses: list in your report, do not write. Copilot: content exclusion in the repo's
  GitHub settings. Copilot CLI and pi: no per-path setting found. Codex: filesystem deny in its
  `config.toml`; project location unconfirmed. Antigravity: `deny` in its settings; location
  unconfirmed.

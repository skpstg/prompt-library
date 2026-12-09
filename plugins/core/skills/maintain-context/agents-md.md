# AGENTS.md and harness files

`AGENTS.md` is loaded into every agent session, so its size is paid in every session, and longer
files and contradictory instructions are followed less reliably. Write instructions concrete enough
to verify and group them under headings.

## What goes in

- The project in one line.
- The shared rules block below.
- The exact commands to build, test, lint and type-check.
- A pointer to `ai-workspace/context/README.md` for everything else.
- Gotchas a new person would get wrong, and where things live, as paths.

Leave out what a file listing or a manifest already shows, long reference material, per-feature
notes and credentials. Write each instruction concrete enough to verify: "Run `npm test` before
committing", not "Test your changes".

Never put history in it: dates, per-change notes, version or install narratives, branch names of
past work, decision records or evidence. Per-change notes go in the change folder, decision records
in `ai-workspace/context/decisions/`, other detail in a context doc listed in the index; link to
them, never `@`-import them.

## Shared rules block

The shared rules are [general.md](general.md), a copy of this library's always-on instructions. Write them into
`AGENTS.md` between these two markers, after the project line, where `<version>` is the skill's
`metadata.version`:

```markdown
<!-- prompt-library core <version>: start -->
<the text of general.md>
<!-- prompt-library core: end -->
```

The marker carries a version to compare, not history. Writing or refreshing the block changes nothing outside the
markers; never move a repo rule inside them. When `AGENTS.md` already has a block, compare its version with the skill's:

- If the skill's version is newer, replace the block with the text of general.md.
- If the block's version is newer, leave it and tell the user to update their skills.
- If the versions match but the text differs, show the user the diff and ask: someone edited inside the markers.

If `AGENTS.md` holds general.md's rules without the markers (a hand copy), show the user and replace it with the
block only after the user approves.

If a rule outside the markers repeats a rule in the block word for word (an earlier version of this skill added
some), list them to the user and remove them only after the user approves.

If a rule outside the markers says "never decide without asking" or contradicts the block's "Never assume" rule,
show the user both and ask which to keep.

## Size

Keep it under 2,000 tokens, estimated as characters / 4.
Delete statements the code now contradicts.

When it is over the budget or holds history, list each block to move with its target, show the
user, and move only what they approve. Move detail into `ai-workspace/context/` docs and leave a
one-line pointer in its place. Never move a required rule (the shared rules block, which counts toward the
budget) or a rule the repo wrote itself; if the rules alone exceed the budget, report the estimate and say
so. Delete history that has no home only when the user approves.

## Harness files

`AGENTS.md` is the one source. Per each harness's own documentation (checked 2026-11-02):

- Claude Code reads `CLAUDE.md`, and reads `AGENTS.md` directly only when no `CLAUDE.md` exists. If
  the repo has a `CLAUDE.md`, make sure it contains `@AGENTS.md`, which expands in place. If it has
  none, create nothing. A `CLAUDE.local.md` (personal, usually not committed) also stops Claude Code reading
  `AGENTS.md` directly: if one exists and no `CLAUDE.md` imports `@AGENTS.md`, warn the user; do not edit it.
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

# Contributing

## Where things go

| You are adding | Put it in | Start from |
|---|---|---|
| Always-on rules for a repo (AGENTS.md content) | `instructions/base/` or `instructions/stacks/` | `instructions/base/general.md` |
| Skill — task know-how, a slash command, a generator or a playbook | `plugins/<pack>/skills/<name>/SKILL.md` | `templates/skill/SKILL.md` |

`instructions/base/general.md` stays under 1,450 tokens (`tests/general-md.sh`), which leaves at least 550 tokens of the
2,000-token AGENTS.md budget for the repo's own facts. `plugins/core/skills/maintain-context/general.md` is a byte
copy of it, so maintain-context writes the shared rules block from its own folder: change both together
(`tests/shared-rules.sh`).

Packs are grouped by audience. `core` is for everyone. To add a pack (e.g. `frontend`), create
`plugins/<pack>/.claude-plugin/plugin.json` and add an entry to `.claude-plugin/marketplace.json`.
The entry `name` and the `plugin.json` `name` must match.

`install.sh` at the repo root copies the `core` skills into another repo, where they are committed, or with `--user`
into the user's Claude Code skills folder; its cases are in `tests/install-skills.sh`.

Write slash commands as skills with `disable-model-invocation: true`, not as `.claude/commands/` or
`.prompt.md` files: the library ships skills only.

Skills are self-contained: a skill folder holds every file it needs, links only to files inside
itself, and works when copied alone into a repo's skills folder. A skill works with no other skill
installed; name other skills in plain text as the next step, never as a requirement. A file two
skills both need is an identical copy in each (today `code-rules.md` and `completion-evidence.md`);
no other file is copied. Rules every skill follows go in `instructions/base/general.md`, which
becomes a repo's `AGENTS.md`. The one exception is the shared Rules block (the four bullets from
"Never assume" to "Keep responses minimal"): each skill keeps an identical copy so it works alone. Ship no workflows or hooks: they work in one
harness only. `tests/library-layout.sh` checks all of this.

## Quality bar

- Used on a real repository before it is marked `status: tested`. Say where in the PR.
- Reviewed by someone in the role it targets.
- No contradictory rules. Read the prompt as the model would: if two rules can both apply, which wins?
- `last_verified` is updated whenever someone re-checks the prompt against current tools.

## Releases

A release is the tag `v<version>` on the evaluated commit on `main`: the merge commit of the pull request that
prepared it. There is one version for the repository while only `core` is released; `ai-dlc` is not part of a release.

**When the version changes.** The `core` version changes once per release, in the pull request that prepares it,
not in every pull request. A copy installed earlier, with `install.sh` or as a Claude Code plugin,
receives nothing until the version changes.

**What the numbers mean.** Skills and the files they write are committed in other repos, so:

- **MAJOR**: a repo already using the skills must change something: the `ai-workspace/` layout or a file format that
  existing change folders or context docs must follow, a skill removed or renamed, a rule reversed.
- **MINOR**: a skill behaves differently or gains something, and everything already committed stays valid.
- **PATCH**: wording or a bug fix, with no change in what a skill does.

`1.0.0` is the first release the team relies on.

**Where the version lives.** `plugins/core/.claude-plugin/plugin.json` (`version`), `metadata.version` in each core
`SKILL.md`, and the pin in `tests/library-layout.sh`. `tests/release-metadata.sh` fails when they differ or when the
marketplace and a pack disagree. `install.sh` writes the version and the source commit to `prompt-library.version` in
the target repo's skills folder.

**Status.** A release marks a skill `status: tested`
only with use on a real repository, named in the pull request (see "Quality bar"), and sets `last_verified` to the
date of that pull request.

**Steps.**

1. `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes.
2. Run the install and update check: `install.sh` into a scratch git repo, fresh and over the previous release, and
   the Claude Code plugin install and update in a separate configuration (`CLAUDE_CONFIG_DIR`), never your own, and
   `bash install.sh --user` fresh and over the previous release in a throwaway `CLAUDE_CONFIG_DIR`.
3. Bump the version in the places above, in the release pull request.
4. Merge the pull request.
5. The maintainer gives an explicit go.
6. `git tag -a v<version> -m "core <version>" <merge commit>` and `git push origin v<version>`.
7. `gh release create v<version> --verify-tag --title "v<version>" --notes-file <notes>`, with
   release notes the maintainer approved.
8. In the next pull request, update this repo's own copy from the tagged commit: `bash install.sh .`, then commit.

Tagging and releasing need the maintainer's explicit go; merging the pull request does not give it.

## Before opening a PR

GitHub Actions runs the non-paid checks on pull requests and pushes to `main`, using Ubuntu 24.04,
Node 22.23.2, Python 3.14.7, Claude Code 2.1.314 and OpenSpec 1.14.1. Bash and Git are also required.
With those Node and Python versions available, install the pinned CLIs and run the same checks locally:

```bash
npm install --global @anthropic-ai/claude-code@2.1.314 @fission-ai/openspec@1.14.1
DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh
```

The shared command validates the marketplace and every pack, then runs every script in `tests/`.
Validation must end with `✔ Validation passed`; each test must print `PASS`. The command stops at
the first failure.

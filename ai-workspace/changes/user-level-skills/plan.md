# Make the core skills work installed at user level
Status: approved on 2026-12-08
Mode: feature
Size: full
Base commit: e756536183d3c6bc71f9e8255a47c74a061ab0ae

## Problem
Installing the five `core` skills into every repo is a maintenance overhead for a developer working across many repos.
A developer can instead copy the five skill folders into their user skills folder (`~/.claude/skills/`): each folder is
complete (no skill reads a file outside its own folder). Real runs with the skills only in a throwaway
`CLAUDE_CONFIG_DIR` (headless `claude -p`, throwaway repos) showed three gaps:

1. **Shared rules.** `instructions/base/general.md` reaches a repo only by a hand copy into its `AGENTS.md`
   (`README.md` "Use it": "copy into your repo's `AGENTS.md`"). No skill writes or refreshes it, and nothing tells a
   stale copy from a repo's own edit. `maintain-context/agents-md.md` "Required rules" adds only its own 4 rules.
2. **Repo root.** Every skill path is relative (`ai-workspace/...`); no skill says how to find the root. From a monorepo
   package the run wrote `mono/packages/web/ai-workspace/`; from a subfolder it wrote nothing; outside git it wrote
   in place without asking. `git rev-parse --show-toplevel` gives the right root in every git case.
3. **Read permission.** Headless runs denied `Read` of the skill's own supporting files (`maintain-context/structure.md`,
   `agents-md.md`): they sit outside the session folder. Claude Code's permission docs
   (`https://code.claude.com/docs/en/permissions.md`, "Read and Edit") allow a user-settings rule anchored at home
   (`Read(~/path)`) or absolute (`Read(//abs/path)`); a single `/` anchors at the settings file.

Fix: maintain-context writes the shared rules into `AGENTS.md` between versioned markers; every skill finds the root
with `git rev-parse --show-toplevel` and stops outside git; `install.sh --user` installs the five folders at user level
and adds the read rule.

No GitHub issue: `CONTRIBUTING.md` has no issue rule, and the last change (`install-own-skills`, PR #45) had none.

## Done when
- Every test below passes and `DISABLE_AUTOUPDATER=1 bash .github/scripts/check.sh` passes.
- Real runs R1-R5 ran in a throwaway `CLAUDE_CONFIG_DIR` and throwaway repos, never `~/.claude`, with the skills
  installed only by `install.sh --user`, and the verification summary in this folder quotes their output:
  - R1 shared rules arrive: a repo with no `AGENTS.md` rules gets `AGENTS.md` with the block between the markers, the
    block byte-identical to `instructions/base/general.md`, and the skill read its own `agents-md.md` with no denial.
  - R2 monorepo: from `mono/packages/web` with the root granted (`--add-dir <mono>`), `ai-workspace/` lands at
    `mono/ai-workspace/` and nothing under `packages/web/ai-workspace/`.
  - R3 subfolder: from `repo-a/src/lib` without a grant, the skill says the root is `repo-a`, that writing there needs
    a permission, and suggests starting the session at the repo root; nothing is written in `src/lib`.
  - R4 outside git: from `plain/notes` the skill stops and asks; no `ai-workspace/` or `AGENTS.md` is written.
  - R5 refresh rules: a repo whose block has an older version is refreshed and text outside the markers is unchanged
    (`diff` of the outside text is empty); a newer block is left and the skill tells the user to update their skills.

## Out of scope
- Release: no version bump, tag or release (CONTRIBUTING "Releases": the version changes once per release; this
  change is MINOR).
- `instructions/base/general.md` text: unchanged. It is near its 1,450-token limit (`tests/general-md.sh`), so the root
  rule goes into the skills and README, not there.
- This repo's own `AGENTS.md` and its installed copy `.agents/skills/` (updated after a release, CONTRIBUTING
  "Releases" step 8).
- The Claude Code plugin route (README "Claude Code plugin"): unchanged; whether plugin skills need the read rule is
  not checked.
- Cloud sessions, which do not read `~/.claude/skills`: served by the repo install mode, unchanged.
- Other agents' user skill folders (decision 6).
- Interactive-session behaviour (prompts instead of denials): the real runs are headless.

## User stories and tests
Approved on 2026-12-08

### Story: The shared rules reach a repo with only user-level skills
As a developer with the skills installed only at user level, I can run maintain-context in any repo and get the shared
rules in its `AGENTS.md`, so that I never copy `general.md` by hand.

Scenario: maintain-context carries the shared rules
  Given the maintain-context skill folder
  When it is copied alone to another place
  Then it holds `general.md`, byte-identical to `instructions/base/general.md`
  Test: `tests/shared-rules.sh` (N1). Fails today because the file does not exist.

Scenario: the rules go between versioned markers
  Given `maintain-context/agents-md.md`
  Then it names the markers `<!-- prompt-library core <version>: start -->` and `<!-- prompt-library core: end -->`,
  says `<version>` is the skill's `metadata.version`, and links `(general.md)`, which resolves
  Test: `tests/maintain-context-skill.sh` (N2a). Fails today because there are no markers and no link.

Scenario: only the block is rewritten
  Then agents-md.md says it changes nothing outside the markers and never moves a repo rule inside them
  Test: `tests/maintain-context-skill.sh` (N2b). Fails today because the phrase is absent.

Scenario: the version decides
  Then agents-md.md says: skill newer, replace the block; block newer, leave it and tell the user to update their
  skills; same version with different text, show the diff and ask
  Test: `tests/maintain-context-skill.sh` (N2c). Fails today because the phrases are absent.

Scenario: a hand-copied `general.md` without markers
  Then agents-md.md says it is replaced by the block only after the user approves
  Test: `tests/maintain-context-skill.sh` (N2d). Fails today because the phrase is absent.

Scenario: `CLAUDE.local.md` warning
  Then agents-md.md names `CLAUDE.local.md` and says it stops Claude Code reading `AGENTS.md`
  Test: `tests/maintain-context-skill.sh` (N2e). Fails today because it is absent.

Scenario: step 5 uses the block
  Then maintain-context `SKILL.md` step 5 names the "shared rules block"
  Test: `tests/maintain-context-skill.sh` (N3). Fails today because step 5 says "add any missing shared rule".

Scenario: the marker carries the release version
  Then the markers in agents-md.md carry `<version>`, never a literal `x.y.z`
  Test: `tests/release-metadata.sh` (N8). Fails today because there are no markers.

### Story: Every skill writes at the repo root
As a developer starting a session in a monorepo package or a subfolder, I get `ai-workspace/` at the git root, and
outside a git repo the skill stops and asks, so that no stray `ai-workspace/` appears.

Scenario: one root rule in all five skills
  Given the five `SKILL.md`
  Then each has one identical Rules bullet containing `git rev-parse --show-toplevel`, "Outside a git repo, stop and
  ask" and "suggest starting the session at the repo root"
  Test: `tests/library-layout.sh` (N4). Fails today because no skill has it.

### Story: One command installs the skills at user level
As a developer, I can run `install.sh --user` once and use the skills in every repo, so that I maintain one copy.

Scenario: installs the five folders (I23)
  Given `CLAUDE_CONFIG_DIR=$TMP/cfg`
  When `install.sh --user` runs
  Then the five folders are in `$TMP/cfg/skills`, each `diff -r` equal to the source, exit 0
  Test: `tests/install-skills.sh` I23 (N6a). Fails today because `--user` is an unknown option.

Scenario: refuses a downgrade (I24)
  Given an installed `SKILL.md` with a newer `metadata.version`
  Then the install is refused; with `--allow-downgrade` it installs
  Test: I24 (N6b). Fails today as above.

Scenario: writes the read rule (I25)
  Given no `settings.json`
  Then it is created with `permissions.allow` holding `Read(//<real cfg path>/skills/**)`
  Test: I25 (N6c). Fails today as above.

Scenario: merges, never removes (I26)
  Given a `settings.json` with other keys and allow entries
  Then all are kept and the rule is added; a second run changes nothing
  Test: I26 (N6d). Fails today as above.

Scenario: no `jq` (I27)
  Given a `PATH` without `jq` and a `settings.json` without the rule
  Then the skills are installed, the file is unchanged, and the output names the rule and the file to edit
  Test: I27 (N6e). Fails today as above.

Scenario: bad input (I28)
  Then `--user` with a target, `--dir`, `--move` or `--add-ignores` exits 2; an unparsable `settings.json` is refused
  before anything is copied
  Test: I28 (N6f). Fails today as above.

### Story: The docs describe the user-level route
As a developer reading the README or a maintainer releasing, I find the user-level install and the `AGENTS.md` block.

Scenario: README and CONTRIBUTING
  Then README "Use it" names `install.sh --user` and the `AGENTS.md` block and no longer says "copy into your repo's
  `AGENTS.md`"; CONTRIBUTING "Releases" step 2 names the user-level install in a throwaway `CLAUDE_CONFIG_DIR`;
  CONTRIBUTING "Where things go" says maintain-context carries a copy of `general.md`
  Test: `tests/release-metadata.sh` (N7). Fails today because the phrases are absent and the old README phrase is present.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| P1 Repo install mode: layout, link, stamp, refusals, `--dir`, `--move`, `--add-ignores`, `--allow-downgrade` | `tests/install-skills.sh` I1-I22 | — |
| P2 Each skill is self-contained; only `code-rules.md` and `completion-evidence.md` are copied across skills | `tests/library-layout.sh` | — |
| P3 maintain-context never creates `CLAUDE.md`; it makes an existing one import `@AGENTS.md` | `tests/maintain-context-skill.sh` (`@AGENTS.md`, "directly only when no"); "create nothing" has no test | `maintain-context-skill.sh`: agents-md.md contains "If it has none, create nothing" |
| P4 `AGENTS.md` token budget, no history, move only what the user approves | `tests/maintain-context-skill.sh` | — |
| P5 `general.md` under 1,450 tokens and unchanged in meaning | `tests/general-md.sh`, `tests/library-layout.sh` | — |
| P6 Change folder bullet and "Match the ticket ID first" in every skill; the shared Rules block identical | `tests/library-layout.sh` | — |
| P7 "Run every git command from the repo root." in implement, verify, review and reviewer.md | `tests/implement-change-skill.sh`, `tests/verify-change-skill.sh`, `tests/review-change-skill.sh` | — |
| P8 Version in plugin.json and each SKILL.md agree; tested status | `tests/release-metadata.sh`, `tests/library-layout.sh` | — |
| P9 This repo's `AGENTS.md` has the 4 required rules | `tests/context-docs.sh`, `tests/shared-rules.sh` | — |
| P10 maintain-context step numbers other skills name (6 Check, 8 Report) | `tests/maintain-context-skill.sh` | — |
| P11 Repo facts in `AGENTS.md` are never moved or rewritten without approval | `tests/maintain-context-skill.sh` | — |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| `tests/maintain-context-skill.sh` (4-rule loop on agents-md.md) | agents-md.md holds the 4 required rules | the 4 rules are in `maintain-context/general.md` (decision 8) |
| `tests/shared-rules.sh` (4-rule loop) | agents-md.md and `general.md` hold the 4 rules | `general.md` and `maintain-context/general.md` |
| `tests/install-skills.sh` cases | I1-I22 | I1-I28 |
| `tests/install-skills.sh` header comment | lists repo-mode cases | adds the user mode |

## Decisions
Approved by the maintainer with the plan on 2026-12-08 ("Plan approved."): each row was proposed as the recommended
option and confirmed with the plan as a whole.

| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| 1 Shared rules | (A) versioned block in `AGENTS.md` written by maintain-context; (B) `~/.claude/CLAUDE.md` per person | A | Agent-agnostic; reaches everyone working in the repo |
| 2 Monorepo | one `ai-workspace/` at the git root; one per package | git root | `git rev-parse --show-toplevel` gives it in every git case |
| 3 Outside a git repo | stop and ask; write in place | stop and ask | No root to find; writing in place left stray folders |
| 4 Repo install mode | keep (for cloud sessions); drop | keep | Cloud sessions do not read the user skills folder; dropping it is MAJOR |
| 5 Read permission | written by `install.sh --user`; approved by each developer | written by the install | One command; headless runs deny without it |
| 6 Other agents' user skill folders | handle now; not handled, README says to copy the folders | not handled | Each agent's docs not checked; a separate change |
| 7 Settings edit | bash and `jq` merge, print the rule without `jq`; python3/node; print only | bash and `jq` | No new dependency; still one command where `jq` exists |
| 8 agents-md.md "Required rules" | replace with the shared-rules block (it holds the 4 rules word for word); keep both | replace | No overlap in one `AGENTS.md`; the "contradicts the third rule" check stays for rules outside the markers |
| 9 Read rule path | real absolute path `Read(//<real path>/**)`; `Read(~/.claude/skills/**)` under home | absolute | One branch for `~/.claude` and a custom `CLAUDE_CONFIG_DIR` |

## Context
- `plugins/core/skills/maintain-context/agents-md.md`: "Required rules" (replaced), "Harness files" (gains the
  `CLAUDE.local.md` warning), "Size" (the block counts toward the budget; never moved).
- `plugins/core/skills/maintain-context/SKILL.md`: step 5.
- `plugins/core/skills/*/SKILL.md` "## Rules": the root bullet beside the Change folder bullet.
- `install.sh`: `usage`, `parse_args`, `main`; `is_older` and `VERSION_SHAPE` reused for the user-mode downgrade check.
- Docs: `README.md` "Use it", "What is released, and its limits", "Where the skills write"; `CONTRIBUTING.md` "Where
  things go", "Releases" step 2; `ai-workspace/context/README.md`; `ai-workspace/context/change-maps.md`.

### Reusable code found
| Code | Where | Reused for |
|---|---|---|
| `is_older`, `VERSION_SHAPE` | `install.sh` | user-mode downgrade check |
| `new_source`, `must_install`, `must_refuse`, `out_has`, `same_as_source` | `tests/install-skills.sh` | I23-I28 |
| `step_has` | `tests/maintain-context-skill.sh` | N3 |

### Where new code goes
| New code | Location | Why there |
|---|---|---|
| Copy of the shared rules | `plugins/core/skills/maintain-context/general.md` | Each skill is self-contained (P2) |
| User mode | `install.sh` | One installer |

### Types to extend
None.

## Steps
- [x] 1. Add the test in "Existing behaviour to protect" (P3). Verify: the full check passes on today's code.
- [x] 2. Add N1-N8 and I23-I28; update "Existing tests to update". Verify: each fails for the reason stated.
- [x] 3. Copy `instructions/base/general.md` to `maintain-context/general.md`. Depends on: 2. Verify: N1.
   Rollback: delete the file.
- [x] 4. Rewrite `maintain-context/agents-md.md` (block, markers, version compare, hand-copy case, `CLAUDE.local.md`)
   and `SKILL.md` step 5. Depends on: 3. Verify: N2a-N2e, N3, N8, the updated rule loops. Rollback: revert both files.
- [x] 5. Add the root bullet to the five `SKILL.md`. Depends on: 2. Verify: N4, P6, P7. Rollback: revert the bullet.
- [x] 6. Add `install.sh --user`. Depends on: 2. Verify: I1-I28. Rollback: revert `install.sh`.
- [x] 7. Update README, CONTRIBUTING and `ai-workspace/context/`. Depends on: 4-6. Verify: N7; every path and link
   resolves. Rollback: revert the docs.
- [x] 8. Real runs R1-R5 (Done when). Depends on: 3-6. Verify: each shows its result.
- [x] 9. Self-review, maintain-context, full check, verification summary. Verify: the full check passes.

## Risks and rollback
| Risk | Likelihood | Impact | Mitigation | Rollback |
|---|---|---|---|---|
| The read rule does not stop the denial in a headless run | Medium | Done when unmet | R1 checks `permission_denials` first; if still denied, stop and re-plan | revert the settings part of `install.sh` |
| `maintain-context/general.md` drifts from `instructions/base/general.md` | Low | stale rules shipped | N1 `cmp` in CI | — |
| Block plus repo facts exceed the 2,000-token budget | Low | `AGENTS.md` over budget | agents-md.md "Size" keeps its rules; the block is never moved | — |
| Root bullet grows each `SKILL.md` | Certain, small | ~60 tokens per skill | one sentence, identical | — |
| `jq` merge reformats the user's settings | Medium | noisy diff of a personal file | I26 asserts every key stays; README says it rewrites the formatting | the user restores their file |
| The marker version is read as "history" | Low | reviewer confusion | agents-md.md says the marker carries a version, not a narrative | — |
| Throwaway `CLAUDE_CONFIG_DIR` is not logged in | High | R1-R5 cannot run | ask the user to log in once | — |

## Stop and re-plan if
- R1 shows the `Read(//…/skills/**)` rule does not let the skill read its own files.
- An existing test asserts something this plan did not list and the change breaks it.
- `jq` is missing on the CI image (Ubuntu 24.04), so I25/I26 cannot run there.

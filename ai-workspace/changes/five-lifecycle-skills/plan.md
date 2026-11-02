# Five lifecycle skills: best of core and apex-reps
Status: approved on 2026-11-02
Revised on 2026-11-02: skills are self-contained and independent: _shared/ and lifecycle.md are removed; rules every skill follows live in AGENTS.md (general.md); code-rules.md and completion-evidence.md are identical copies in the skills that use them; the 2-round loop applies only when implement, verify and review are all available and run as a loop; implement-change records a plan when none exists. No behavioural evals ship.
Type: feature

## Problem
core ships 8 skills, all `status: draft`; nothing in the repo records use on a real codebase. The
apex-reps skills (plan-feature, implement-task, review-code, verify-qa, maintain-context) were used on
a real codebase (changes #4, #5, #5b) but are tied to Nuxt/Pinia/Supabase, copy their schemas and utils
into several skills, and break library rules (no metadata, rules that approve past a Blocker).
The user wants five skills that keep the best of both.

## Done when
- `plugins/core/skills/` holds exactly: plan-change, implement-change, verify-change, review-change,
  maintain-context. map-codebase, update-codebase-docs, deliver-change, the
  deliver-change-bg workflow, the hook and their tests are gone. No behavioural evals ship (paid; removed 2026-11-02). Core has no `workflows/`
  or `hooks/` folder, so everything works in any harness that loads skills.
- Every test in "User stories and tests" passes and `bash .github/scripts/check.sh` ends with
  `✔ Validation passed` and `PASS` for every test.

## Out of scope
- The ai-dlc pack and the apex-reps repo.
- Stack-specific content (Nuxt, Pinia, Supabase recipes), handoff.json, GitHub issue creation.
- Codex and Antigravity ignore settings (project location unconfirmed), Copilot/pi/Copilot CLI ignore
  rules (no documented mechanism).
- Committing, pushing, opening a PR.

## User stories and tests
Approved on 2026-11-02 (user approved in conversation after deciding each point)

Each scenario is one test, a bash script in `tests/` that asserts the wording or file layout, as the
repo does today. "Fails today" is the reason it fails before the change.

### Story: one lifecycle, five skills
As an engineer installing core, I get plan, implement, verify, review and maintain-context in that
order, so that one workflow runs without extra setup.

Scenario: exactly five skills
  Given the core pack
  When tests/library-layout.sh runs
  Then the skill folders are exactly the five names, deliver-change, map-codebase and
  update-codebase-docs do not exist, and plugins/core has no workflows/ or hooks/ folder
  Test: tests/library-layout.sh. Fails today because 8 skill folders, a workflow and a hook exist.

Scenario: order, loop and docs-before-commit
  Given each of the five skills
  When tests/lifecycle-flow.sh runs
  Then each skill names the next one (plan, implement, verify, review, maintain-context); verify and
  review failures go back to implement for at most 2 rounds, then to the user; maintain-context says
  to run before any commit
  Test: tests/lifecycle-flow.sh (new). Fails today because the file does not exist and the loop limit is 3.

### Story: shared rules
As a maintainer, every skill and the always-on instructions carry the same rules.

Scenario: concise and human-readable
  Given instructions/base/general.md, the repo's AGENTS.md and the five skills
  When tests/shared-rules.sh runs
  Then general.md and AGENTS.md carry "Minimal responses" and "Human-readable artifacts", every skill
  carries them inline, and no report format asks for a hash or a script
  Test: tests/shared-rules.sh (new). Fails today because neither rule exists and completion-evidence.md
  requires SHA-256 fingerprints.

Scenario: decisions
  Given general.md section 1 and the five skills
  When tests/shared-rules.sh runs
  Then they say: the approved plan and existing codebase conventions settle a choice without asking;
  everything else is asked; every option found is listed with the recommended one marked
  Test: tests/shared-rules.sh. Fails today because the convention rule also requires "undoing it is a
  small local edit" and options are "viable" only.

Scenario: subagents optional
  Given general.md section 3 and the five skills
  When tests/shared-rules.sh runs
  Then each says to use a subagent only where the harness has one, otherwise the main agent does the
  role and says so in its report
  Test: tests/shared-rules.sh. Fails today because section 3 requires subagents and verify-change
  requires a code-blind tester.

### Story: plan-change
As an engineer, my plan covers the kind of change, what exists to reuse, task order and risk.

Scenario: new plan content
  Given plan-change and its template
  When tests/plan-change-skill.sh runs
  Then there are modes (feature, bugfix, refactor, config, docs), investigation tables (reusable code,
  placement, types), per-step dependencies and rollback, a risk table (likelihood, impact,
  mitigation, rollback), and every existing behaviour (asking even with one option, recording facts,
  change maps, Stop and re-plan if) is still there
  Test: tests/plan-change-skill.sh. Fails today because modes, tables and per-step rollback are absent.

### Story: implement-change
As an engineer, I end implementation in a solid state with the fewest loops.

Scenario: implement flow
  Given implement-change
  When tests/implement-change-skill.sh runs
  Then it ticks each plan step when done; runs the step's own tests per step but the protect-existing
  and every repo check only after the last step; does a bounded self-review pass; writes unit and
  integration tests only (browser checks belong to verify); a failure in the final run is fixed
  inside implement and does not use a feedback round; has no tiered gates
  Test: tests/implement-change-skill.sh. Fails today because the protect tests re-run after every step.

### Story: review-change
As an engineer, a review ends when objective criteria are met.

Scenario: review rules and end criteria
  Given review-change and its code-rules.md
  When tests/review-change-skill.sh runs
  Then the code rules add security, accessibility, resource cleanup, states and types, reuse; each rule
  has a good/bad example; the report has a pass/fail row per rule and a do/don't list; only an objective
  failure can be a Blocker; the re-review checks previous Blockers and anything the fixes touched; after
  2 rounds it hands to the user; non-blocking items are listed in the report, no GitHub issues
  Test: tests/review-change-skill.sh. Fails today because those rules, examples and the table are absent.

### Story: verify-change
As an engineer, the change is checked like a user in a local browser.

Scenario: verify flow
  Given verify-change
  When tests/verify-change-skill.sh runs
  Then it uses agent-browser, not playwright-cli; refuses any non-local URL; has no tester.md and no
  test-plan approval gate; regression Thens come from the plan's "Existing behaviour to protect" rows
  and a flow with no row is asked; reports failures in a severity table (Critical, Major, Minor);
  notes loading/empty/error states, console errors and a mobile viewport per scenario; ends with a
  time-boxed off-script pass reported as observations only
  Test: tests/verify-change-skill.sh. Fails today because it uses playwright-cli and a tester agent.

Scenario: login
  Given verify-change
  When tests/verify-change-skill.sh runs
  Then the user logs in until the agent has its own local account; that account's credentials may be
  stored only in a gitignored ai-workspace/local/ path, after `git check-ignore` confirms it
  Test: tests/verify-change-skill.sh. Fails today because the skill forbids recording any secret.

### Story: maintain-context
As an engineer, one skill makes the repo's context and AGENTS.md correct.

Scenario: one docs skill
  Given maintain-context
  When tests/maintain-context-skill.sh runs
  Then it creates or edits files under ai-workspace/context/ as needed; starts from the change
  folder's reports when run after a change; checks every link and the README index; closes out the
  change folder (plan status Done); asks nothing about which flows to cover; needs no subagent
  Test: tests/maintain-context-skill.sh (replaces tests/codebase-docs-skills.sh). Fails today because
  update-codebase-docs never creates files and map-codebase asks which flows first.

Scenario: AGENTS.md and harness files
  Given maintain-context
  When tests/maintain-context-skill.sh runs
  Then it creates AGENTS.md if missing and adds the four rules (minimal responses, update context in the
  same session, the reworded "never assume" rule, human-readable artifacts) if absent; keeps it under
  200 lines, moving detail into context docs; if a CLAUDE.md exists, ensures it imports @AGENTS.md;
  shows the user the deny list and, once approved, adds it to .claude/settings.json and opencode.json;
  the list is secrets (.env files, key and certificate files) plus the dependency, build-output, cache,
  coverage and log paths the repo's own .gitignore already lists; never lockfiles or
  ai-workspace/local/; for other harnesses lists what to set by hand
  Test: tests/maintain-context-skill.sh. Fails today because nothing manages AGENTS.md.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| Marketplace and both packs validate | `claude plugin validate` in check.sh | None needed |
| ai-dlc pack unchanged | tests/ai-dlc-*.sh | None needed |
| Skills link only to files inside their own folder; no `docs/` or `plans/` paths | tests/library-layout.sh | None needed |
| Output stays under `ai-workspace/` with change folders and `round-<N>/` | tests/library-layout.sh | None needed |
| CI runs the non-paid checks | tests/ci-checks.sh | None needed |

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| tests/library-layout.sh | 8 skills, deliver-change exemptions, workflow and hook wording | Five skills; no deliver-change exemptions; no workflows or hooks |
| tests/plan-change-skill.sh | Names map-codebase, update-codebase-docs | Names maintain-context; new content above |
| tests/implement-change-skill.sh | Current per-step regression and completion-evidence wording | Flow above; no hashes |
| tests/review-change-skill.sh | Current verdict and fingerprint wording | Rules, table, end criteria above |
| tests/verify-change-skill.sh | playwright-cli, tester.md, approval gate | agent-browser, no tester, no gate |
| tests/codebase-docs-skills.sh | Two docs skills | Deleted; replaced by tests/maintain-context-skill.sh |
| tests/deliver-change-skill.sh, tests/deliver-change-bg-workflow.sh | deliver-change | Deleted |

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Hand-off | plan.md only; plan.md + handoff.json; handoff.json only | plan.md only | User. apex's own AGENTS.md says no machine-optimized formats |
| When work is not clean | Fail closed; fail closed + GitHub issues; apex bounded approve | Fail closed, 2 rounds, then user. Non-blocking items in the report, no GitHub issues | User |
| Stack content | Optional reference; generic only; keep | Generic only | User |
| Skills | Keep others; fold map into docs; drop deliver | Fold map-codebase into maintain-context; drop deliver-change and its workflow | User |
| Order | | plan, implement, verify, review, maintain-context. Failures go back to implement, for 2 rounds. maintain-context runs when the agent judges, and always before a commit. Instructions only, no hook | User |
| Loop-back | Back to implement; always through plan | Back to implement. Plan revisited only if the fix needs something the plan does not cover, with user approval | User |
| Plan additions | | Modes, investigation tables, task dependencies and rollback, risk table. Keep every core behaviour | User |
| Self-decide | Plan approval is consent; ask all; keep carve-out | Plan approval is consent. A choice settled by existing codebase conventions is made without asking. Everything else is asked | User |
| Option lists | | When asking, list every option found with the recommended one marked | User |
| Freshness | Hashes; plain words; none | Plain words: the commit covered and whether files changed since | User |
| Implement additions | | Tick steps; self-review pass; unit/integration tests only; no tiered gates; no per-step regression re-run; every check after the last step | User |
| Review rules | | Add security, accessibility, resource cleanup, states and types; pass/fail table, examples, do/don't | User |
| Review design | | Subagent where supported, else main agent says so. End criteria designed by the agent | User delegated |
| Verify | | agent-browser; add severity table, per-scenario extras, off-script pass; drop approval step and tester agent; keep regression scenarios; local dev only | User |
| Regression Then | Ask per scenario; skip uncovered | From the plan's protect rows | User |
| Login | Vault; user once per run; env vars | User logs in until the agent has an account; then credentials in gitignored ai-workspace/local/ | User |
| maintain-context | | One skill creates or updates context; adds change-folder reading, link/index check, close-out, AGENTS.md management; drops edit-only rule, ask-flows, subagents | User |
| AGENTS.md | Under 200; under 100; no cap | Under 200 lines (Claude Code docs); four rules; "never assume" reworded | User |
| Harness files | AGENTS.md + CLAUDE.md only; add Copilot; all | AGENTS.md, plus CLAUDE.md importing @AGENTS.md. Other harnesses read AGENTS.md directly | User |
| Ignore rules | Claude + OpenCode; report only; all | Write .claude/settings.json and opencode.json; report the rest | User |
| Ignore paths | Secrets only; secrets plus context bloat | Secrets, plus dependency, build-output, cache, coverage and log paths the repo's .gitignore lists. Never lockfiles or ai-workspace/local/. The user approves the list before it is written | User; list built from .gitignore by the agent |
| Self-contained skills | Synced copies; identical copies, no source; inline; shared rules in AGENTS.md | Rules every skill follows live in AGENTS.md (general.md), with each skill keeping its essentials inline. Files a couple of skills need are identical copies checked by a test: code-rules.md (implement, review), completion-evidence.md (implement, verify, review). `_shared/` and lifecycle.md are deleted. Skills link only inside their own folder | User |
| Independence | Works alone, plan optional; folder-independent only; fully independent | Each skill works alone. implement-change without a plan.md asks the user for the change, expected behaviour and what must stay, and records it in plan.md. Other skills are named in plain text as the next step only | User |
| Loop | Always 2 rounds; only as a loop | The 2-round limit applies only when implement-change, verify-change and review-change are all available and run as a loop; otherwise a skill reports to the user and stops | User |
| Evals | Keep optional; remove | Removed completely: folders, layout test, docs, local result folders. The old skill-evals plan is kept as history | User |
| Hook | Keep the PostToolUse hook; drop it | Drop it. Hooks are not supported by every harness; the instruction already lives in general.md section 8 | User |
| Blocker rule | Objective only; plus readability; reviewer's judgement | Objective only. A Blocker is a plan scenario with no passing test, a logic bug with a concrete failing input, or a code rule failing its mechanical check. Everything else is a Suggestion or Nit and never blocks. The re-review checks earlier Blockers and code the fixes touched, raising nothing new on untouched code. APPROVE when no Blocker or open Question is left | User |
| Reuse, DRY, SOLID | Reuse rule; plus DRY; all Suggestions | Reuse is a code rule: search before adding a function; a new function duplicating a found one is a Blocker. DRY beyond that and SOLID beyond one-job-per-function are Suggestions | User |
| Implement ending | Fix inside implement; counts as a round; stop and ask | Steps, then self-review, then every repo check, then report. A failed final run is fixed inside implement and uses no round. Stuck after a few attempts: stop and report | User |
| Regression flow with no protect row | Ask; list as not verified; derive from code | Ask the user, and record the answer as a protect row in the plan | User |
| Status | draft; tested; per skill | draft until the merged skills run on a real change. The PR cites apex-reps changes #4, #5, #5b as evidence for the ideas taken | User |
| Credentials file | Check-ignore and refuse; add to .gitignore silently; none | Add the path to .gitignore if the user approves, confirm with `git check-ignore`, and only then write. Never for a non-local URL | User |
| Concise + human-readable | | Add both rules to general.md, the repo's AGENTS.md and each skill's inline rules | User |
| general.md section 3 | Use when supported; leave; remove | Use when supported | User |
| Names | maintain-context; update-codebase-docs; apex names | plan-change, implement-change, verify-change, review-change, maintain-context | User |


## Context
- `plugins/core/skills/*/SKILL.md`: the skills to change.
- `plugins/core/skills/verify-change/{tester.md,test-plan-template.md}`: tester removed; template
  loses approval fields.
- `plugins/core/skills/review-change/reviewer.md`: becomes the fallback script when no subagent exists.
- `plugins/core/skills/map-codebase/structure.md`: moves to maintain-context.
- `plugins/core/workflows/deliver-change-bg.js`, `plugins/core/hooks/hooks.json`: both deleted. The
  hook's job (record facts a subagent finds) stays as the instruction in `general.md` section 8,
  renamed to maintain-context.
- `plugins/*/evals/`, `tests/evals-layout.sh`: removed (user decision 2026-11-02: no paid evals).
- `instructions/base/general.md`, `AGENTS.md`: always-on rules.
- `README.md`, `CONTRIBUTING.md`, `.claude-plugin/marketplace.json`, `plugins/core/.claude-plugin/plugin.json`:
  descriptions and the skill list.
- Evidence for AGENTS.md size and `@AGENTS.md`: Claude Code memory docs. For agent-browser commands:
  its README. For other harnesses: the research report in this session.

## Steps
1. Run check.sh on the current branch. Verify: it passes (it did on 2026-11-02).
2. Create a branch. Add the new tests and update the existing ones. Verify: each fails for the reason
   above.
3. Shared rules: general.md, repo AGENTS.md, and each skill's inline rules. Verify: tests/shared-rules.sh passes.
4. plan-change. Verify: tests/plan-change-skill.sh passes.
5. implement-change. Verify: tests/implement-change-skill.sh passes.
6. review-change and code rules. Verify: tests/review-change-skill.sh passes.
7. verify-change, delete tester.md. Verify: tests/verify-change-skill.sh passes.
8. maintain-context from the three docs skills, delete them. Verify: tests/maintain-context-skill.sh.
9. Delete deliver-change, its workflow, the hook, their evals and tests. Update README, CONTRIBUTING
   (workflow and hook rows), both manifests' descriptions and general.md section 8.
   Verify: tests/library-layout.sh and tests/lifecycle-flow.sh pass.
10. Remove all behavioural evals (folders, layout test, docs). Verify: tests/library-layout.sh passes.
11. Run check.sh. Verify: `✔ Validation passed` and `PASS` for every test.

## Risks and rollback
- Users of deliver-change and the old skill names lose them: the README states the change.
- Prompt wording tests prove wording, not behaviour; no behavioural evals exist.
- Concision rule could shorten the skills so far that a rule is lost: tests keep each required rule.
- Rollback: the work is on a branch; discard it. Nothing is committed without the user's approval.

## Stop and re-plan if
- A harness's docs change what `@AGENTS.md` or deny settings do.
- A test cannot express a scenario by wording alone.
- Removing deliver-change breaks something outside the files listed in Context.

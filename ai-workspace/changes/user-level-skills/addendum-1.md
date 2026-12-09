# Addendum 1: Review and verification follow-ups
Status: done on 2026-12-08
Base commit: 1098553
Reason: review feedback and qa feedback

## What to change
From the code review (score 8.5/10, clean) and the verification (clean) of commit 1098553:

1. Review, should-fix: a repo already maintained by 1.0.0 has the four required rules in its `AGENTS.md` ("Add each
   one that is missing"). The skill now adds the block and, because it changes nothing outside the markers, keeps the
   four rules beside it: the rules appear twice and use the token budget. `agents-md.md` covers only a full hand copy.
2. Review, should-fix: `ai-workspace/context/README.md`, the Instructions row still says "Text users copy into their
   repo's `AGENTS.md`".
3. Review, nit: README "Use it" does not say the block takes about 1,450 of the 2,000-token budget.
4. Verification F-1: a second `install.sh --user` replaces a user-level skill the user edited, without a word.
5. Verification F-2: with a symlinked config or skills folder the rule names the real path while Claude Code reads
   the linked path; nobody ran whether the read is still allowed.
6. Verification F-3 (and review nit): the new `settings.json` is written with `printf`, so a path holding `"` or `\`
   gives invalid JSON.
7. Verification F-4: `bash install.sh --help` says "unknown option" and exits 2.

F-1 behaviour (engineering's choice, the simplest that loses nothing): an installed skill holds no record of what was
installed, so an edit cannot be told from an older version. Before replacing a skill folder that differs from the
source, `--user` copies it to `<config>/skills-backup/<UTC time>/<name>`, outside the skills folder so it is never
loaded, and prints that path.

## Tests
| # | Given / When / Then | Test | Fails today because |
|---|---|---|---|
| 1 | Given agents-md.md, then it says rules outside the markers that repeat a block rule word for word are listed to the user and removed only after approval | `tests/maintain-context-skill.sh` phrases | the phrase is absent |
| 2 | Given the context index, then the Instructions row says maintain-context writes the block | `tests/context-docs.sh` | the row says users copy it |
| 3 | Given README "Use it", then it names the block's share of the 2,000-token budget | `tests/release-metadata.sh` | no such sentence |
| 4 | Given a user-level skill edited after install, when `--user` runs again, then the edited folder is in `skills-backup/` and the output names it | `tests/install-skills.sh` I30 | the edit is removed with no copy |
| 5 | Given a symlinked config folder or skills folder, when a skill reads its own files headless, then no `Read` is denied | real run (`runs2/`) | not run |
| 6 | Given a config path holding `"` and `\`, when `--user` creates `settings.json`, then it is valid JSON allowing the rule | `tests/install-skills.sh` I31 | `printf` writes the raw path |
| 7 | When `install.sh --help` runs, then it prints the usage and exits 0 | `tests/install-skills.sh` I29 | "unknown option", exit 2 |
| 5b | Given a skills folder reached through a symlink, when `--user` runs, then `settings.json` allows both the real and the linked path | `tests/install-skills.sh` I32 | only the real path is written (L2 run: 2 `Read` denials) |
| 8 | Given a repo whose `AGENTS.md` has the four rules 1.0.0 added, when maintain-context runs, then the block is added, the duplicates are listed and nothing outside the markers changed | real run R6 (`runs2/`) | not run |

## Existing tests to update
`tests/install-skills.sh` `CASES`: I1-I28 becomes I1-I32. Its temp folder becomes a real path (`pwd -P`): on macOS `/var` links to `/private/var`, so after the F-2 fix every case would get a second rule and I26's count of entries would no longer hold; the assertion itself is unchanged.

## Steps
- [x] `tests/`: the tests above, each seen failing
- [x] `install.sh`: `--help`, `backup_changed_skills`, `json_string` for the new `settings.json`
- [x] `maintain-context/agents-md.md`, `ai-workspace/context/README.md`, `README.md`: the three text fixes
- [x] Real runs F-2 and R6, results in `verification.md`
- [x] `install.sh` `main_user`: a rule for the linked path too when it differs from the real one (F-2, I32)

## Decisions
- F-1: back up, not refuse (see above); no user decision needed, the brief leaves the behaviour to engineering.

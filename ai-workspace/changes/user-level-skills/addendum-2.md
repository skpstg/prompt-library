# Addendum 2: Control characters in the config path, and review and verification follow-ups
Status: done on 2026-12-08
Base commit: 79eefc0
Reason: review feedback and qa feedback

## What to change
From the code review (score 8.5/10, one blocker) and the verification (one blocker) of commit 79eefc0:

1. Blocker (both): `json_string` escapes `"` and `\` only. A config path holding a tab, newline or other control
   character makes `install.sh --user` write an invalid `settings.json` and exit 0; the next run refuses that file.
   Addendum 1 said such a path is refused. It now is: `--user` refuses a config path, or a skills folder linking to a
   path, that holds a control character, before anything is copied. `json_string` has one caller (`add_read_rule`),
   which then never gets a control character.
2. Verification F-5: the backup folder is named to the second, so two runs in the same second nest the second
   backup inside the first. Each run now gets its own folder.
3. Verification F-6: without `jq` and with a symlinked skills folder, the new `settings.json` holds only the
   real-path rule and the linked-path rule is printed for a hand edit. The file is now created with both rules.
4. Verification F-7: agents-md.md "Change nothing outside the markers" reads as absolute, yet the skill also adds
   the context pointer outside the markers, as "What goes in" says. The sentence now covers writing the block, and
   README "Use it" says the same.
5. Review nit: without `jq`, a rerun looks for the rule unescaped, so for a path holding `"` or `\` it asks for a hand
   edit of a rule that is already there. It now looks for the escaped form.
6. Review nit: every upgrade copies the older skills to `skills-backup/`; README "Use it" now says it can be deleted.

## Tests
| # | Given / When / Then | Test | Fails today because |
|---|---|---|---|
| 1 | Given a config path holding a tab, a newline, or an escape character, when `--user` runs, then it exits 1 naming a control character and writes nothing | `tests/install-skills.sh` I33, I34, I35 | it installs and writes invalid JSON |
| 1b | Given a skills folder linking to a path holding a tab, when `--user` runs, then it is refused before copying | I36 | it copies the skills there |
| 2 | Given two edited reruns in the same second, then two backups exist side by side and the output names the second | I37 | the second is nested in the first |
| 3 | Given no `jq` and a symlinked skills folder, when `--user` creates `settings.json`, then it allows both paths | I38 | only the real path |
| 5 | Given no `jq` and a config path holding `"`, when `--user` runs twice, then the second run says it already allows the rule | I39 | it asks for a hand edit |
| 4 | agents-md.md says writing or refreshing the block changes nothing outside the markers; README "Use it" says the same | `tests/maintain-context-skill.sh`, `tests/release-metadata.sh` | the phrases are absent |
| 6 | README "Use it" says `skills-backup/` can be deleted once checked | `tests/release-metadata.sh` | absent |

## Existing tests to update
`tests/install-skills.sh` `CASES`: I1-I32 becomes I1-I39; I27's no-`jq` PATH folder becomes the helper `no_jq_bin`.
`tests/maintain-context-skill.sh`: the phrase "Change nothing outside the markers" becomes the scoped sentence.

## Steps
- [x] `tests/`: the tests above, each seen failing
- [x] `install.sh`: refuse control characters, one backup folder per run, both rules in a new `settings.json`, the escaped rule without `jq`
- [x] `maintain-context/agents-md.md`, `README.md`: the text fixes

# Verification: slim general.md (#38)
Date: 2026-11-23 · Base 1dd4f0b

| Scenario | Result | How |
|---|---|---|
| general.md under 1,400 tokens | pass: 5,584 characters ≈ 1,396 tokens (was 9,141 ≈ 2,285) | `tests/general-md.sh` |
| Every rule R01–R55 kept | pass | `tests/general-md.sh` phrases, `tests/shared-rules.sh`, `tests/library-layout.sh`; force compared rule by rule |
| Reasons W1–W6 kept | pass | read row by row |
| No stale "reversibility tiering" | pass | `tests/general-md.sh` |
| CONTRIBUTING names the budget | pass | `tests/library-layout.sh` |
| A repo's AGENTS.md fits 2,000 | pass: new general.md + a real repo's facts (2,244 characters) ≈ 1,960 tokens (old: ≈ 2,849) | measured in a scratch repo |
| Two rules apply: which wins? | pass: settled vs ask list, multi-agent exception, outward actions, artifact vs skill, docs vs skill each resolved by the text | read as the model would |
| Full suite | pass: `✔ Validation passed`, every test PASS | `bash .github/scripts/check.sh` |

## Addendum 1 (2026-11-23, base 19a6c01): limit 1,450, dropped clauses restored

| Scenario | Result | How |
|---|---|---|
| general.md under 1,450 tokens | pass: 5,786 bytes ≈ 1,446 tokens | `tests/general-md.sh` |
| Eight restored clauses present, QA role pinned by its own phrase | pass; each phrase failed before the fix | `tests/general-md.sh` |
| Full suite | pass: `✔ Validation passed`, every test PASS | `bash .github/scripts/check.sh` |
| A repo's AGENTS.md fits 2,000 | **fail by 11 tokens**: new general.md + the same real repo's facts (2,244 bytes) = 8,045 bytes ≈ 2,011 tokens; fits only with facts up to about 550 tokens | measured in a scratch repo |

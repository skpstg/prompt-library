#!/usr/bin/env bash
# Checks the release metadata: marketplace and packs agree, each core skill shows the pack version and
# its status, and CONTRIBUTING.md and README.md state the release policy, install and update, scope and limits (#8).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MARKET="$ROOT/.claude-plugin/marketplace.json"
SKILLS="$ROOT/plugins/core/skills"
README="$ROOT/README.md"
CONTRIBUTING="$ROOT/CONTRIBUTING.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
# The value of a top-level string key in a plugin.json.
manifest_value() { sed -n "s/^  \"$2\": \"\(.*\)\",\{0,1\}$/\1/p" "$1"; }
# The Releases section of CONTRIBUTING.md, up to the next "## " heading.
releases() { awk '/^## Releases$/ {on=1; next} /^## / {on=0} on' "$CONTRIBUTING"; }
policy_has() { releases | grep -qF -- "$1" || fail "CONTRIBUTING.md \"## Releases\" does not contain: $1"; }

# Marketplace and packs agree: one entry per pack folder, same name, source and description; the version is
# set in plugin.json only and has three numbers.
ENTRIES="$(sed -n 's/^      "name": "\(.*\)",$/\1/p' "$MARKET" | sort | tr '\n' ' ')"
FOLDERS="$(cd "$ROOT/plugins" && ls -d */ | tr -d / | sort | tr '\n' ' ')"
[ "$ENTRIES" = "$FOLDERS" ] || fail "marketplace entries ($ENTRIES) and plugins/ folders ($FOLDERS) differ"
! grep -qF '"version"' "$MARKET" || fail "marketplace.json sets a version; it belongs in plugin.json only"
for pack in $FOLDERS; do
  manifest="$ROOT/plugins/$pack/.claude-plugin/plugin.json"
  [ -f "$manifest" ] || fail "plugins/$pack has no .claude-plugin/plugin.json"
  [ "$(manifest_value "$manifest" name)" = "$pack" ] || fail "$manifest name is not $pack"
  has "$MARKET" "\"source\": \"./plugins/$pack\""
  has "$MARKET" "\"description\": \"$(manifest_value "$manifest" description)\""
  manifest_value "$manifest" version | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$' \
    || fail "$manifest version is not <number>.<number>.<number>"
done

# Each core skill keeps its frontmatter, shows the pack version and is marked tested with a date.
CORE_VERSION="$(manifest_value "$ROOT/plugins/core/.claude-plugin/plugin.json" version)"
for dir in "$SKILLS"/*/; do
  file="${dir}SKILL.md"
  front="$(awk '/^---$/ {n++; next} n==1' "$file")"
  front_has() { printf '%s\n' "$front" | grep -qE -- "$1" || fail "$file frontmatter lacks: $2"; }
  front_has "^name: $(basename "$dir")$" "name: $(basename "$dir")"
  front_has '^description: .+' "description:"
  front_has '^  owner: .+' "owner:"
  front_has "^  version: $CORE_VERSION$" "version: $CORE_VERSION (the plugin.json version)"
  front_has '^  status: tested$' "status: tested"
  front_has '^  last_verified: "[0-9]{4}-[0-9]{2}-[0-9]{2}"$' 'last_verified: "YYYY-MM-DD"'
done

# The release policy.
grep -qx '## Releases' "$CONTRIBUTING" || fail "CONTRIBUTING.md has no \"## Releases\" section"
# When a version is bumped.
policy_has "once per release, in the pull request that prepares it"
policy_has "receives nothing until the version changes"
# What the numbers mean.
policy_has "**MAJOR**"
policy_has "a repo already using the skills must change something"
policy_has "**MINOR**"
policy_has "everything already committed stays valid"
policy_has "**PATCH**"
policy_has "no change in what a skill does"
policy_has '`1.0.0` is the first release the team relies on'
# How a release maps to a commit.
policy_has 'the tag `v<version>` on the evaluated commit on `main`'
policy_has 'one version for the repository while only `core` is released'
# Where the version lives.
policy_has "plugins/core/.claude-plugin/plugin.json"
policy_has "metadata.version"
policy_has "tests/release-metadata.sh"
policy_has "tests/library-layout.sh"
# The release steps, in order, and who decides.
last=0
for step in "bash .github/scripts/check.sh" "install and update check" "Bump the version" "Merge the pull request" \
            "explicit go" "git tag -a v<version>" "gh release create v<version>" "bash install.sh ."; do
  line="$(releases | grep -nF -- "$step" | head -1 | cut -d: -f1)"
  [ -n "$line" ] || fail "CONTRIBUTING.md \"## Releases\" does not contain the step: $step"
  [ "$line" -ge "$last" ] || fail "CONTRIBUTING.md \"## Releases\" has the step out of order: $step"
  last="$line"
done
policy_has "Tagging and releasing need the maintainer's explicit go"
policy_has "release notes the maintainer approved"
policy_has 'only with use on a real repository, named in the pull request'

# README: install and update commands.
has "$README" "claude plugin marketplace add skpstg/prompt-library"
has "$README" "claude plugin install core@prompt-library"
has "$README" "bash install.sh <your-repo>"
has "$README" "The same command updates"
has "$README" "commit the installed skills first"
has "$README" "claude plugin marketplace update prompt-library"
has "$README" "claude plugin update core@prompt-library"
# Prerequisites.
has "$README" "bash and git"
has "$README" "a checkout of this repository at the version you want"
has "$README" "Claude Code, read access to this repository and working git credentials"
# Release scope.
has "$README" 'The release is the `core` pack, for internal use'
has "$README" '`ai-dlc` is not part of the release'
# What the pilot covered and what it did not.
has "$README" 'The five `core` skills are `tested`'
has "$README" "5 developers"
has "$README" "pull requests in a real repository"
has "$README" "checked by tests and QA, not by renewed team use"
has "$README" '`install.sh` and the `.agents/skills` layout were not part of the pilot'
has "$README" '`ai-dlc` is `draft`'
# Limitations.
has "$README" "not documented by Claude Code"
has "$README" "not verified on Windows"
has "$README" "linters configured in code"
has "$README" "can hold newer content under an old version number"
has "$README" "No licence"
has "$README" "not released until it is tagged"
# The user-level route: one install command, and the shared rules arrive in AGENTS.md through maintain-context.
use_it() { awk '/^## Use it$/ {on=1; next} /^## / {on=0} on' "$README"; }
use_it | grep -qF "bash install.sh --user" || fail "README.md \"## Use it\" does not name: bash install.sh --user"
use_it | grep -qF "shared rules block" || fail "README.md \"## Use it\" does not name the shared rules block"
use_it | tr '\n' ' ' | grep -qF "about 1,450 of the 2,000-token budget" \
  || fail "README.md \"## Use it\" does not say the block's share of the AGENTS.md token budget"
use_it | tr '\n' ' ' | grep -qF "Writing the block changes nothing outside the markers" \
  || fail "README.md \"## Use it\" does not say writing the block changes nothing outside the markers"
use_it | tr '\n' ' ' | grep -qF "\`skills-backup/\` can be deleted once you have checked it" \
  || fail "README.md \"## Use it\" does not say skills-backup/ can be deleted"
! grep -qF "copy into your repo's \`AGENTS.md\`" "$README" || fail "README.md still says to copy general.md by hand"
policy_has "bash install.sh --user"
policy_has "a throwaway \`CLAUDE_CONFIG_DIR\`"
has "$CONTRIBUTING" "\`plugins/core/skills/maintain-context/general.md\`"
# The block markers carry the release version as a placeholder, never a literal number.
AGENTS_GUIDE="$SKILLS/maintain-context/agents-md.md"
has "$AGENTS_GUIDE" "<!-- prompt-library core <version>: start -->"
! grep -qE 'prompt-library core [0-9]+\.[0-9]+\.[0-9]+: start' "$AGENTS_GUIDE" || fail "agents-md.md markers carry a literal version"
for text in "adoption-ready" "production-ready" "stable release"; do
  ! grep -qiF -- "$text" "$README" || fail "README.md overstates the release: $text"
done
echo PASS

#!/usr/bin/env bash
# Runs install.sh for real against scratch git repos under a temp folder (#8): fresh install, update,
# refusals, an existing .claude/skills folder, --move, --dir and the pipeline notes. Bash and git only.
# Run one case by naming it: bash tests/install-skills.sh I3
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILL_NAMES="implement-change maintain-context plan-change review-change verify-change"
STAMP="prompt-library.version"
OLD_VERSION="0.0.1"
NEWER_VERSION="99.0.0"

fail() { echo "FAIL: $1"; exit 1; }

[ -f "$ROOT/install.sh" ] || fail "install.sh does not exist"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

commit_all() { git -C "$1" add -A && git -C "$1" commit -qm "$2"; }

# A committed copy of this checkout's installer and core pack, with the given version, at $TMP/<name>.
new_source() {
  mkdir -p "$TMP/$1/plugins"
  cp "$ROOT/install.sh" "$TMP/$1/install.sh"
  cp -R "$ROOT/plugins/core" "$TMP/$1/plugins/core"
  if [ -n "${2:-}" ]; then
    sed -i.bak "s/\"version\": \".*\"/\"version\": \"$2\"/" "$TMP/$1/plugins/core/.claude-plugin/plugin.json"
    rm "$TMP/$1/plugins/core/.claude-plugin/plugin.json.bak"
  fi
  git -C "$TMP/$1" init -q
  commit_all "$TMP/$1" "source $1"
}

# A scratch target repo with one commit, at $TMP/<name>.
new_repo() {
  mkdir -p "$TMP/$1"
  git -C "$TMP/$1" init -q
  echo "# rules" > "$TMP/$1/AGENTS.md"
  commit_all "$TMP/$1" "first commit"
}

# Runs a source's installer; output goes to $TMP/out, the exit code is returned.
install_from() {
  local source="$1"; shift
  bash "$TMP/$source/install.sh" "$@" > "$TMP/out" 2>&1
}
must_install() { install_from "$@" || { cat "$TMP/out"; fail "install.sh $* failed"; }; }
must_refuse() { ! install_from "$@" || { cat "$TMP/out"; fail "install.sh $* must exit non-zero"; }; }
out_has() { grep -qF -- "$1" "$TMP/out" || { cat "$TMP/out"; fail "output does not contain: $1"; }; }

source_version() { sed -n 's/^  "version": "\(.*\)",$/\1/p' "$TMP/$1/plugins/core/.claude-plugin/plugin.json"; }

same_as_source() {
  local source="$1" folder="$2" skill
  for skill in $SKILL_NAMES; do
    diff -r "$TMP/$source/plugins/core/skills/$skill" "$folder/$skill" > /dev/null \
      || fail "$folder/$skill differs from the source"
  done
}

stamp_says() {
  local file="$1/$STAMP" source="$2"
  [ -f "$file" ] || fail "$file is missing"
  grep -qx "pack: core" "$file" || fail "$file does not name the pack"
  grep -qx "version: $(source_version "$source")" "$file" || fail "$file does not name the source version"
  grep -qx "commit: $(git -C "$TMP/$source" rev-parse HEAD)" "$file" || fail "$file does not name the source commit"
}

is_link_to_agents() {
  [ -L "$1/.claude/skills" ] || fail "$1/.claude/skills is not a symlink"
  [ "$(readlink "$1/.claude/skills")" = "../.agents/skills" ] || fail "$1/.claude/skills does not point to ../.agents/skills"
}

# Nothing is committed or staged, AGENTS.md is as it was, and only paths matching the pattern changed.
only_changed() {
  local repo="$1" allowed="$2" other
  [ "$(git -C "$repo" rev-list --count HEAD)" = "$3" ] || fail "$repo: install.sh committed something"
  git -C "$repo" diff --cached --quiet || fail "$repo: install.sh staged something"
  git -C "$repo" diff --quiet -- AGENTS.md || fail "$repo: AGENTS.md changed"
  other="$(git -C "$repo" status --porcelain --untracked-files=all | cut -c4- | grep -vE "^($allowed)" || true)"
  [ -z "$other" ] || fail "$repo: install.sh changed something else: $other"
}
unchanged() { [ -z "$(git -C "$1" status --porcelain)" ] || fail "$1: something changed: $(git -C "$1" status --porcelain)"; }

# A committed repo shaped like one with hand-made copies: the five skills of the old source and one other
# skill, all real folders in .claude/skills, no stamp.
new_claude_skills_repo() {
  new_repo "$1"
  mkdir -p "$TMP/$1/.claude/skills/other"
  echo "other skill" > "$TMP/$1/.claude/skills/other/SKILL.md"
  [ "${2:-}" = "other-only" ] || cp -R "$TMP/old/plugins/core/skills/"* "$TMP/$1/.claude/skills/"
  commit_all "$TMP/$1" "skills by hand"
}

new_pipeline_repo() {
  new_repo "$1"
  mkdir -p "$TMP/$1/.github/workflows"
  echo "dist" > "$TMP/$1/.prettierignore"
  printf 'node_modules' > "$TMP/$1/.dockerignore"
  echo "on: push" > "$TMP/$1/.github/workflows/ci.yml"
  commit_all "$TMP/$1" "pipeline"
}

I1() { # fresh install
  new_repo i1
  must_install current "$TMP/i1"
  same_as_source current "$TMP/i1/.agents/skills"
  is_link_to_agents "$TMP/i1"
  only_changed "$TMP/i1" '\.agents/skills/|\.claude/skills$' 1
}

I2() { # version stamp
  new_repo i2
  must_install current "$TMP/i2"
  stamp_says "$TMP/i2/.agents/skills" current
}

I3() { # update replaces the five folders and reports
  new_repo i3
  must_install old "$TMP/i3"
  commit_all "$TMP/i3" "skills $OLD_VERSION"
  must_install current "$TMP/i3"
  same_as_source current "$TMP/i3/.agents/skills"
  [ ! -e "$TMP/i3/.agents/skills/plan-change/removed-upstream.md" ] || fail "a file removed upstream is still there"
  out_has "core $OLD_VERSION -> $(source_version current)"
  out_has ".agents/skills/plan-change/removed-upstream.md"
  out_has ".agents/skills/plan-change/SKILL.md"
  stamp_says "$TMP/i3/.agents/skills" current
  only_changed "$TMP/i3" '\.agents/skills/' 2
  commit_all "$TMP/i3" "skills updated"
  must_install current "$TMP/i3"
  out_has "Nothing to change"
  unchanged "$TMP/i3"
}

I4() { # local edits are never overwritten silently
  new_repo i4
  must_install old "$TMP/i4"
  commit_all "$TMP/i4" "skills"
  echo "my local edit" >> "$TMP/i4/.agents/skills/plan-change/SKILL.md"
  must_refuse current "$TMP/i4"
  out_has "uncommitted changes"
  out_has ".agents/skills/plan-change/SKILL.md"
  [ "$(tail -1 "$TMP/i4/.agents/skills/plan-change/SKILL.md")" = "my local edit" ] || fail "the local edit was overwritten"
  [ "$(git -C "$TMP/i4" status --porcelain)" = " M .agents/skills/plan-change/SKILL.md" ] || fail "a refused run changed something"
}

I5() { # no downgrade unless told
  new_repo i5
  must_install newer "$TMP/i5"
  commit_all "$TMP/i5" "skills $NEWER_VERSION"
  must_refuse current "$TMP/i5"
  out_has "downgrade"
  out_has "--allow-downgrade"
  unchanged "$TMP/i5"
  must_install current "$TMP/i5" --allow-downgrade
  stamp_says "$TMP/i5/.agents/skills" current
}

I6() { # a missing or non-git target is refused
  must_refuse current "$TMP/missing"
  out_has "does not exist"
  [ ! -e "$TMP/missing" ] || fail "a refused run created the target"
  mkdir "$TMP/i6"
  must_refuse current "$TMP/i6"
  out_has "not a git repository"
  [ -z "$(ls -A "$TMP/i6")" ] || fail "a refused run wrote into a folder that is not a git repository"
  must_refuse current
  out_has "Usage:"
}

I7() { # an existing real .claude/skills holding the five is updated in place
  new_claude_skills_repo i7
  must_install current "$TMP/i7"
  same_as_source current "$TMP/i7/.claude/skills"
  stamp_says "$TMP/i7/.claude/skills" current
  [ -d "$TMP/i7/.claude/skills" ] && [ ! -L "$TMP/i7/.claude/skills" ] || fail ".claude/skills is no longer a real folder"
  [ ! -e "$TMP/i7/.agents" ] || fail ".agents was created beside a real .claude/skills"
  out_has ".claude/skills is a real folder"
  out_has "core unknown version -> $(source_version current)"
  out_has "bash install.sh $TMP/i7 --move"
  only_changed "$TMP/i7" '\.claude/skills/(implement-change|maintain-context|plan-change|review-change|verify-change|prompt-library\.version)' 2
}

I8() { # an existing real .claude/skills with only another skill gets the five in place
  new_claude_skills_repo i8 other-only
  echo "my edit of another skill" >> "$TMP/i8/.claude/skills/other/SKILL.md"
  must_install current "$TMP/i8"
  same_as_source current "$TMP/i8/.claude/skills"
  [ ! -e "$TMP/i8/.agents" ] || fail ".agents was created beside a real .claude/skills"
  out_has "core not installed -> $(source_version current)"
  [ "$(tail -1 "$TMP/i8/.claude/skills/other/SKILL.md")" = "my edit of another skill" ] || fail "another skill was changed"
  ! grep -qF "other/SKILL.md" "$TMP/out" || fail "the output lists a file install.sh did not change"
  only_changed "$TMP/i8" '\.claude/skills/(implement-change|maintain-context|plan-change|review-change|verify-change|prompt-library\.version|other/SKILL\.md)' 2
}

I9() { # --move migrates every skill and makes the link
  new_claude_skills_repo i9
  must_install old "$TMP/i9"
  commit_all "$TMP/i9" "stamped in place"
  must_install current "$TMP/i9" --move
  same_as_source current "$TMP/i9/.agents/skills"
  [ "$(cat "$TMP/i9/.agents/skills/other/SKILL.md")" = "other skill" ] || fail "--move did not move the other skill"
  stamp_says "$TMP/i9/.agents/skills" current
  is_link_to_agents "$TMP/i9"
  out_has "core $OLD_VERSION -> $(source_version current)"
  only_changed "$TMP/i9" '\.agents/skills/|\.claude/skills' 3
  new_repo i9b
  must_refuse current "$TMP/i9b" --move
  out_has "nothing to move"
  unchanged "$TMP/i9b"
}

I10() { # never two live copies
  new_claude_skills_repo i10
  mkdir -p "$TMP/i10/.agents/skills"
  cp -R "$TMP/i10/.claude/skills/plan-change" "$TMP/i10/.agents/skills/plan-change"
  commit_all "$TMP/i10" "second copy"
  must_refuse current "$TMP/i10"
  out_has "both"
  out_has "plan-change"
  unchanged "$TMP/i10"
  must_refuse current "$TMP/i10" --move
  unchanged "$TMP/i10"
}

I11() { # --dir for other layouts
  new_repo i11
  must_install current "$TMP/i11" --dir tools/skills
  same_as_source current "$TMP/i11/tools/skills"
  stamp_says "$TMP/i11/tools/skills" current
  [ ! -e "$TMP/i11/.agents" ] || fail "--dir created .agents"
  [ ! -e "$TMP/i11/.claude" ] && [ ! -L "$TMP/i11/.claude/skills" ] || fail "--dir created .claude"
  only_changed "$TMP/i11" 'tools/skills/' 1
  must_refuse current "$TMP/i11" --dir
  out_has "Usage:"
  must_refuse current "$TMP/i11" --dir ../outside
  out_has "inside the target"
  must_refuse current "$TMP/i11" --dir /tmp/outside
  out_has "inside the target"
  [ ! -e "$TMP/outside" ] || fail "--dir wrote outside the target"
}

I12() { # pipelines: the lines and files are printed, nothing is edited
  new_pipeline_repo i12
  must_install current "$TMP/i12"
  out_has "Add to .prettierignore: .agents/skills"
  out_has "Add to .prettierignore: .claude/skills"
  out_has "Add to .dockerignore: .agents/skills"
  out_has ".github/workflows/ci.yml"
  out_has "configured in code"
  out_has "--add-ignores"
  [ -z "$(git -C "$TMP/i12" status --porcelain -- .prettierignore .dockerignore .github)" ] || fail "a file was edited without --add-ignores"
  only_changed "$TMP/i12" '\.agents/skills/|\.claude/skills$' 2
}

I13() { # --add-ignores appends to existing line-based ignore files only
  new_pipeline_repo i13
  must_install current "$TMP/i13" --add-ignores
  [ "$(cat "$TMP/i13/.prettierignore")" = "$(printf 'dist\n.agents/skills\n.claude/skills')" ] || fail ".prettierignore is not as expected"
  [ "$(cat "$TMP/i13/.dockerignore")" = "$(printf 'node_modules\n.agents/skills\n.claude/skills')" ] || fail ".dockerignore is not as expected"
  out_has "Added to .prettierignore: .agents/skills"
  out_has "Added to .dockerignore: .claude/skills"
  out_has ".github/workflows/ci.yml"
  [ ! -e "$TMP/i13/.eslintignore" ] || fail "--add-ignores created a file"
  git -C "$TMP/i13" diff --quiet -- .github || fail "--add-ignores touched a pipeline file"
  only_changed "$TMP/i13" '\.agents/skills/|\.claude/skills$|\.prettierignore$|\.dockerignore$' 2
  commit_all "$TMP/i13" "skills"
  must_install current "$TMP/i13" --add-ignores
  unchanged "$TMP/i13"
}

I14() { # the installer touches nothing else and never commits
  new_repo i14
  echo "keep" > "$TMP/i14/untracked.txt"
  must_install current "$TMP/i14"
  [ "$(cat "$TMP/i14/untracked.txt")" = "keep" ] || fail "an unrelated file changed"
  only_changed "$TMP/i14" '\.agents/skills/|\.claude/skills$|untracked\.txt$' 1
  [ -z "$(git -C "$TMP/current" status --porcelain)" ] || fail "install.sh changed its own checkout"
}

new_source current
new_source old "$OLD_VERSION"
echo "removed upstream" > "$TMP/old/plugins/core/skills/plan-change/removed-upstream.md"
echo "old text" >> "$TMP/old/plugins/core/skills/plan-change/SKILL.md"
commit_all "$TMP/old" "older content"
new_source newer "$NEWER_VERSION"

CASES="${*:-I1 I2 I3 I4 I5 I6 I7 I8 I9 I10 I11 I12 I13 I14}"
for case in $CASES; do
  "$case"
done
echo PASS

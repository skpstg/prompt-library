#!/usr/bin/env bash
# Runs install.sh for real against scratch git repos under a temp folder (#8): fresh install, update,
# refusals, an existing .claude/skills folder, --move, --dir and the pipeline notes. Bash and git only.
# The user mode (I23-I39) installs into a scratch CLAUDE_CONFIG_DIR, never your own, and needs jq.
# Run one case by naming it: bash tests/install-skills.sh I3
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILL_NAMES="implement-change maintain-context plan-change review-change verify-change"
STAMP="prompt-library.version"
OLD_VERSION="0.0.1"
NEWER_VERSION="99.0.0"

fail() { echo "FAIL: $1"; exit 1; }

[ -f "$ROOT/install.sh" ] || fail "install.sh does not exist"

TMP=$(cd "$(mktemp -d)" && pwd -P)  # a real path: macOS links /var to /private/var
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
  out_has "bash install.sh \"$TMP/i7\" --move"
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

# A committed default install of the old source, at $TMP/<name>.
new_installed_repo() {
  new_repo "$1"
  must_install old "$TMP/$1"
  commit_all "$TMP/$1" "skills $OLD_VERSION"
}
edit_kept() { [ "$(tail -1 "$1")" = "my local edit" ] || fail "the local edit in $1 was overwritten"; }
out_lacks() { ! grep -qF -- "$1" "$TMP/out" || { cat "$TMP/out"; fail "output contains: $1"; }; }

I15() { # an install folder git ignores is refused: git could not show or undo the update
  local ignored
  for ignored in .agents/ .claude/; do
    new_repo "i15$ignored"
    echo "$ignored" > "$TMP/i15$ignored/.gitignore"
    commit_all "$TMP/i15$ignored" "ignore $ignored"
    must_refuse current "$TMP/i15$ignored"
    out_has "ignored by git"
    [ ! -e "$TMP/i15$ignored/.agents" ] && [ ! -L "$TMP/i15$ignored/.claude/skills" ] || fail "a refused run wrote into $ignored"
    unchanged "$TMP/i15$ignored"
  done
  new_installed_repo i15
  echo ".agents/" > "$TMP/i15/.gitignore"
  commit_all "$TMP/i15" "ignore the skills afterwards"
  echo "my local edit" >> "$TMP/i15/.agents/skills/plan-change/SKILL.md"
  echo "my local edit" > "$TMP/i15/.agents/skills/plan-change/notes.md"
  must_refuse current "$TMP/i15"
  out_has "ignored by git"
  edit_kept "$TMP/i15/.agents/skills/plan-change/SKILL.md"
  edit_kept "$TMP/i15/.agents/skills/plan-change/notes.md"
}

I16() { # --dir through a link is checked and written as the real folder
  new_installed_repo i16
  echo "my local edit" >> "$TMP/i16/.agents/skills/plan-change/SKILL.md"
  must_refuse current "$TMP/i16" --dir .claude/skills
  out_has "uncommitted changes"
  out_has ".agents/skills/plan-change/SKILL.md"
  edit_kept "$TMP/i16/.agents/skills/plan-change/SKILL.md"
  git -C "$TMP/i16" checkout -q -- .agents
  must_install current "$TMP/i16" --dir .claude/skills
  same_as_source current "$TMP/i16/.agents/skills"
  out_has ".agents/skills/plan-change/SKILL.md"
  is_link_to_agents "$TMP/i16"
  new_repo i16b
  mkdir "$TMP/outside16"
  ln -s "$TMP/outside16" "$TMP/i16b/ext"
  commit_all "$TMP/i16b" "a link out of the repo"
  must_refuse current "$TMP/i16b" --dir ext/skills
  out_has "inside the target"
  [ -z "$(ls -A "$TMP/outside16")" ] || fail "--dir wrote outside the target through a link"
  new_repo i16c
  must_install current "$TMP/i16c" --dir .claude/skills
  [ -d "$TMP/i16c/.claude/skills" ] && [ ! -L "$TMP/i16c/.claude/skills" ] || fail "--dir .claude/skills did not make a real folder"
  commit_all "$TMP/i16c" "skills in a real folder"
  must_install current "$TMP/i16c"
  out_has "Nothing to change"
  [ ! -e "$TMP/i16c/.agents" ] || fail ".agents was created beside a real .claude/skills"
}

I17() { # an ignore entry covers a folder only when the whole line is the folder or a parent of it
  new_pipeline_repo i17
  printf 'node_modules\n.claude/settings.local.json\n# .agents notes\n' > "$TMP/i17/.prettierignore"
  printf '/.agents/\n.claude\n' > "$TMP/i17/.dockerignore"
  commit_all "$TMP/i17" "ignore files that mention the folders"
  must_install current "$TMP/i17"
  out_has "Add to .prettierignore: .agents/skills"
  out_has "Add to .prettierignore: .claude/skills"
  out_lacks "Add to .dockerignore"
  new_pipeline_repo i17b
  echo "tools-cache" > "$TMP/i17b/.prettierignore"
  echo "tools/" > "$TMP/i17b/.dockerignore"
  commit_all "$TMP/i17b" "ignore files that mention tools"
  must_install current "$TMP/i17b" --dir tools/skills
  out_has "Add to .prettierignore: tools/skills"
  out_lacks "Add to .dockerignore"
}

I18() { # a stamp whose version is not three numbers is refused, not compared
  local version
  for version in 1.0 v2.0.0; do
    new_installed_repo "i18$version"
    sed -i.bak "s/^version: .*/version: $version/" "$TMP/i18$version/.agents/skills/$STAMP"
    rm "$TMP/i18$version/.agents/skills/$STAMP.bak"
    commit_all "$TMP/i18$version" "a hand-edited stamp"
    must_refuse current "$TMP/i18$version"
    out_has ".agents/skills/$STAMP"
    out_has "--allow-downgrade"
    out_lacks "install.sh: line"
    unchanged "$TMP/i18$version"
    must_install current "$TMP/i18$version" --allow-downgrade
    stamp_says "$TMP/i18$version/.agents/skills" current
  done
}

I19() { # the --add-ignores hint works when followed
  new_pipeline_repo i19
  must_install current "$TMP/i19"
  out_has "Commit the installed skills, then run again with --add-ignores"
  commit_all "$TMP/i19" "skills"
  must_install current "$TMP/i19" --add-ignores
  out_has "Added to .prettierignore: .agents/skills"
}

I20() { # small refusals and notes
  new_repo i20
  must_refuse current "$TMP/i20" --dir --move
  out_has "Usage:"
  unchanged "$TMP/i20"
  new_claude_skills_repo "i 20"
  must_install current "$TMP/i 20"
  out_has "bash install.sh \"$TMP/i 20\" --move"
  new_repo i20b
  mkdir "$TMP/i20b/.claude"
  echo "not a folder" > "$TMP/i20b/.claude/skills"
  commit_all "$TMP/i20b" "a plain file where the link goes"
  must_install current "$TMP/i20b"
  out_has ".claude/skills exists and is not a folder or a link"
  [ "$(cat "$TMP/i20b/.claude/skills")" = "not a folder" ] || fail "a plain .claude/skills file was changed"
  new_repo i20c
  mkdir "$TMP/i20c/sub"
  must_refuse current "$TMP/i20c/sub"
  out_has "not the top folder"
  [ -z "$(ls -A "$TMP/i20c/sub")" ] || fail "a refused run wrote into a subfolder of a repository"
}

I21() { # an ignore rule on any file the run writes, replaces or removes is refused, not only one on the folder
  new_repo i21
  echo "*.md" > "$TMP/i21/.gitignore"
  commit_all "$TMP/i21" "ignore markdown"
  must_refuse current "$TMP/i21"
  out_has "ignored by git"
  out_has ".gitignore:1:*.md"
  [ ! -e "$TMP/i21/.agents" ] && [ ! -L "$TMP/i21/.claude/skills" ] || fail "a refused run wrote skills git ignores"
  unchanged "$TMP/i21"
  local rule
  for rule in .agents/skills/plan-change/ notes.md; do
    new_installed_repo "i21$rule"
    echo "$rule" > "$TMP/i21$rule/.gitignore"
    commit_all "$TMP/i21$rule" "ignore $rule afterwards"
    echo "my local edit" > "$TMP/i21$rule/.agents/skills/plan-change/notes.md"
    must_refuse current "$TMP/i21$rule"
    out_has "ignored by git"
    out_has ".gitignore:1:$rule"
    edit_kept "$TMP/i21$rule/.agents/skills/plan-change/notes.md"
    unchanged "$TMP/i21$rule"
  done
  new_repo i21b
  printf 'dist/\n*.log\n' > "$TMP/i21b/.gitignore"
  commit_all "$TMP/i21b" "ignore rules that match nothing installed"
  must_install current "$TMP/i21b"
  same_as_source current "$TMP/i21b/.agents/skills"
  is_link_to_agents "$TMP/i21b"
}

I22() { # the refusal for a link on the way fits a run with --dir; ignore-file lines are read without line-end noise
  new_repo i22
  mkdir "$TMP/i22/.claude"
  ln -s ../nowhere "$TMP/i22/.claude/skills"
  commit_all "$TMP/i22" "a dangling link"
  must_refuse current "$TMP/i22" --dir .claude/skills
  out_has "use --dir with a folder that has no link on the way"
  unchanged "$TMP/i22"
  new_pipeline_repo i22b
  printf '.agents\r\n.claude  \n' > "$TMP/i22b/.prettierignore"
  commit_all "$TMP/i22b" "an ignore file with CRLF and trailing spaces"
  must_install current "$TMP/i22b"
  out_lacks "Add to .prettierignore"
}

# User mode: a scratch Claude Code configuration folder per case, at $TMP/<name>.
use_config() { export CLAUDE_CONFIG_DIR="$TMP/$1"; }
read_rule() { echo "Read(/$(cd "$CLAUDE_CONFIG_DIR/skills" && pwd -P)/**)"; }
settings_allows() {
  jq -e --arg rule "$1" '.permissions.allow | index($rule) != null' "$CLAUDE_CONFIG_DIR/settings.json" > /dev/null \
    || { cat "$CLAUDE_CONFIG_DIR/settings.json"; fail "settings.json does not allow: $1"; }
}
must_exit_2() {
  local code=0
  install_from "$@" || code=$?
  [ "$code" -eq 2 ] || { cat "$TMP/out"; fail "install.sh $* must exit 2, exited $code"; }
}

I23() { # --user installs the five folders into the user's skills folder, beside other skills
  use_config cfg23
  mkdir -p "$TMP/cfg23/skills/other"
  echo "other skill" > "$TMP/cfg23/skills/other/SKILL.md"
  must_install current --user
  same_as_source current "$TMP/cfg23/skills"
  [ "$(cat "$TMP/cfg23/skills/other/SKILL.md")" = "other skill" ] || fail "--user changed another skill"
  [ "$(ls "$TMP/cfg23/skills" | tr '\n' ' ')" = "implement-change maintain-context other plan-change review-change verify-change " ] \
    || fail "--user wrote something else into the skills folder: $(ls "$TMP/cfg23/skills")"
  out_has "$TMP/cfg23/skills"
}

I24() { # --user refuses a downgrade unless told
  use_config cfg24
  must_install current --user
  sed -i.bak "s/^  version: .*/  version: $NEWER_VERSION/" "$TMP/cfg24/skills/plan-change/SKILL.md"
  rm "$TMP/cfg24/skills/plan-change/SKILL.md.bak"
  must_refuse current --user
  out_has "downgrade"
  out_has "--allow-downgrade"
  grep -qx "  version: $NEWER_VERSION" "$TMP/cfg24/skills/plan-change/SKILL.md" || fail "a refused run replaced the newer skill"
  must_install current --user --allow-downgrade
  same_as_source current "$TMP/cfg24/skills"
}

I25() { # --user creates settings.json with the rule that lets a skill read its own files
  use_config cfg25
  must_install current --user
  [ -f "$TMP/cfg25/settings.json" ] || fail "--user did not create settings.json"
  settings_allows "$(read_rule)"
  out_has "$(read_rule)"
}

I26() { # --user adds the rule to an existing settings.json, keeps every other entry, and does it once
  use_config cfg26
  mkdir -p "$TMP/cfg26"
  echo '{"model":"m","env":{"A":"1"},"permissions":{"allow":["Bash(ls:*)"],"deny":["Read(./.env)"]}}' > "$TMP/cfg26/settings.json"
  must_install current --user
  settings_allows "$(read_rule)"
  settings_allows "Bash(ls:*)"
  jq -e '.model == "m" and .env.A == "1" and .permissions.deny == ["Read(./.env)"] and (.permissions.allow | length) == 2' \
    "$TMP/cfg26/settings.json" > /dev/null || { cat "$TMP/cfg26/settings.json"; fail "--user changed another settings entry"; }
  cp "$TMP/cfg26/settings.json" "$TMP/cfg26-before.json"
  must_install current --user
  cmp -s "$TMP/cfg26/settings.json" "$TMP/cfg26-before.json" || fail "a second --user run changed settings.json"
}

# A PATH folder holding every command on PATH except jq, at $TMP/no-jq-bin.
no_jq_bin() {
  local bin="$TMP/no-jq-bin" dir cmd dirs
  if [ ! -d "$bin" ]; then
    mkdir -p "$bin"
    IFS=: read -r -a dirs <<< "$PATH"
    for dir in "${dirs[@]}"; do
      for cmd in "$dir"/*; do
        [ -x "$cmd" ] && [ "$(basename "$cmd")" != jq ] && [ ! -e "$bin/$(basename "$cmd")" ] || continue
        ln -s "$cmd" "$bin/$(basename "$cmd")"
      done
    done
  fi
  echo "$bin"
}

I27() { # without jq, --user installs the skills, leaves settings.json alone and says what to add
  local bin
  bin="$(no_jq_bin)"
  use_config cfg27
  mkdir -p "$TMP/cfg27"
  echo '{"model":"m"}' > "$TMP/cfg27/settings.json"
  cp "$TMP/cfg27/settings.json" "$TMP/cfg27-before.json"
  PATH="$bin" must_install current --user
  same_as_source current "$TMP/cfg27/skills"
  cmp -s "$TMP/cfg27/settings.json" "$TMP/cfg27-before.json" || fail "--user without jq changed settings.json"
  out_has "$(read_rule)"
  out_has "$TMP/cfg27/settings.json"
}

I28() { # --user takes no target or repo option, and refuses a settings.json it cannot read before copying
  use_config cfg28
  must_exit_2 current --user "$TMP/somewhere"
  must_exit_2 current --user --dir tools/skills
  must_exit_2 current --user --move
  must_exit_2 current --user --add-ignores
  [ ! -e "$TMP/cfg28" ] || fail "a refused --user run wrote something"
  mkdir -p "$TMP/cfg28"
  echo '{not json' > "$TMP/cfg28/settings.json"
  must_refuse current --user
  out_has "$TMP/cfg28/settings.json"
  [ ! -e "$TMP/cfg28/skills" ] || fail "--user copied skills before refusing an unreadable settings.json"
  [ "$(cat "$TMP/cfg28/settings.json")" = '{not json' ] || fail "--user changed an unreadable settings.json"
}

I29() { # --help prints the usage and exits 0
  must_install current --help
  out_has "Usage: bash install.sh"
  out_has "--user"
}

I30() { # --user copies a user-level skill that differs from the source aside before replacing it, and says where
  use_config cfg30
  must_install current --user
  out_lacks "skills-backup"
  echo "my edit" >> "$TMP/cfg30/skills/plan-change/SKILL.md"
  must_install current --user
  same_as_source current "$TMP/cfg30/skills"
  local backup
  backup="$(find "$TMP/cfg30/skills-backup" -mindepth 2 -maxdepth 2 -type d -name plan-change 2>/dev/null || true)"
  [ -n "$backup" ] || fail "--user replaced an edited skill without copying it to skills-backup/"
  tail -n 1 "$backup/SKILL.md" | grep -qx "my edit" || fail "the backup does not hold the edit"
  [ "$(find "$TMP/cfg30/skills-backup" -mindepth 2 -maxdepth 2 -type d | wc -l | tr -d ' ')" = 1 ] \
    || fail "--user backed up a skill that matched the source"
  out_has "$backup"
}

I31() { # --user writes valid JSON in a new settings.json when the config path holds a quote or a backslash
  use_config 'cfg31 "a\b'
  must_install current --user
  settings_allows "$(read_rule)"
}

I32() { # --user allows both the linked and the real path when the skills folder is a symlink (Claude Code checks the linked one)
  use_config cfg32
  mkdir -p "$TMP/cfg32" "$TMP/dotfiles32/skills"
  ln -s "$TMP/dotfiles32/skills" "$TMP/cfg32/skills"
  must_install current --user
  same_as_source current "$TMP/dotfiles32/skills"
  settings_allows "$(read_rule)"
  settings_allows "Read(/$TMP/cfg32/skills/**)"
}

# A config path holding a control character would be written into settings.json as invalid JSON: refused, nothing written.
refuses_control_path() {
  use_config "$1"
  must_refuse current --user
  out_has "control character"
  [ ! -e "$CLAUDE_CONFIG_DIR" ] || fail "--user wrote into a config path holding a control character"
}

I33() { # --user refuses a config path holding a tab
  refuses_control_path $'cfg33\ttab'
}

I34() { # --user refuses a config path holding a newline
  refuses_control_path $'cfg34\nline'
}

I35() { # --user refuses a config path holding another control character (escape)
  refuses_control_path $'cfg35\033esc'
}

I36() { # --user refuses a skills folder that links to a path holding a control character, before copying
  use_config cfg36
  mkdir -p "$TMP/cfg36" "$TMP/"$'dotfiles36\ttab/skills'
  ln -s "$TMP/"$'dotfiles36\ttab/skills' "$TMP/cfg36/skills"
  must_refuse current --user
  out_has "control character"
  [ -z "$(ls "$TMP/"$'dotfiles36\ttab/skills')" ] || fail "--user copied skills into a path holding a control character"
  [ ! -e "$TMP/cfg36/settings.json" ] || fail "--user wrote settings.json for a path holding a control character"
}

I37() { # two --user runs over an edited skill in the same second keep two backups, neither inside the other
  local bin="$TMP/fixed-date-bin" backups latest
  mkdir -p "$bin"
  printf '#!/bin/sh\necho 20261208T000000Z\n' > "$bin/date"
  chmod +x "$bin/date"
  use_config cfg37
  must_install current --user
  echo "edit 1" >> "$TMP/cfg37/skills/plan-change/SKILL.md"
  PATH="$bin:$PATH" must_install current --user
  echo "edit 2" >> "$TMP/cfg37/skills/plan-change/SKILL.md"
  PATH="$bin:$PATH" must_install current --user
  backups="$(find "$TMP/cfg37/skills-backup" -type d -name plan-change)"
  [ "$(echo "$backups" | wc -l | tr -d ' ')" = 2 ] || fail "expected two backups of plan-change, found: $backups"
  [ "$(find "$TMP/cfg37/skills-backup" -mindepth 2 -maxdepth 2 -type d -name plan-change | wc -l | tr -d ' ')" = 2 ] \
    || fail "a backup is nested inside another: $backups"
  grep -lx "edit 1" "$TMP"/cfg37/skills-backup/*/plan-change/SKILL.md > /dev/null || fail "no backup holds the first edit"
  latest="$(grep -lx "edit 2" "$TMP"/cfg37/skills-backup/*/plan-change/SKILL.md)" || fail "no backup holds the second edit"
  out_has "$(dirname "$latest")"
}

I38() { # without jq and with a symlinked skills folder, --user creates settings.json with both rules
  local bin
  bin="$(no_jq_bin)"
  use_config cfg38
  mkdir -p "$TMP/cfg38" "$TMP/dotfiles38/skills"
  ln -s "$TMP/dotfiles38/skills" "$TMP/cfg38/skills"
  PATH="$bin" must_install current --user
  settings_allows "$(read_rule)"
  settings_allows "Read(/$TMP/cfg38/skills/**)"
}

I39() { # without jq, a rerun over a config path holding a quote finds the rule it wrote
  local bin
  bin="$(no_jq_bin)"
  use_config 'cfg39 "q'
  PATH="$bin" must_install current --user
  settings_allows "$(read_rule)"
  PATH="$bin" must_install current --user
  out_has "already allows"
  out_lacks "by hand"
}

new_source current
new_source old "$OLD_VERSION"
echo "removed upstream" > "$TMP/old/plugins/core/skills/plan-change/removed-upstream.md"
echo "old text" >> "$TMP/old/plugins/core/skills/plan-change/SKILL.md"
commit_all "$TMP/old" "older content"
new_source newer "$NEWER_VERSION"

CASES="${*:-I1 I2 I3 I4 I5 I6 I7 I8 I9 I10 I11 I12 I13 I14 I15 I16 I17 I18 I19 I20 I21 I22 I23 I24 I25 I26 I27 I28 I29 I30 I31 I32 I33 I34 I35 I36 I37 I38 I39}"
for case in $CASES; do
  "$case"
done
echo PASS

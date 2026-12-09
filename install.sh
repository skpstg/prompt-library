#!/usr/bin/env bash
# Installs or updates the core skills of this checkout in a target git repo, where you then commit them (#8).
# Needs bash and git only. It never commits, never stages and never touches anything but the skills folder,
# its version stamp, the .claude/skills link and (with --add-ignores) existing ignore files.
# With --user it installs them in the user's Claude Code skills folder instead, and adds the settings rule that lets
# a skill read its own files there (jq merges it into an existing settings.json; without jq it prints the rule). A
# user-level skill that differs from the source is copied to skills-backup/ beside the skills folder before it is replaced.
# Policy and layout: CONTRIBUTING.md "Releases" and README.md "Use it".
set -euo pipefail

SOURCE="$(cd "$(dirname "$0")" && pwd)"
PACK="core"
PACK_DIR="plugins/$PACK"
STAMP="prompt-library.version"
AGENTS_SKILLS=".agents/skills"
CLAUDE_SKILLS=".claude/skills"
LINK_TARGET="../$AGENTS_SKILLS"
IGNORE_FILES=".prettierignore .eslintignore .markdownlintignore .stylelintignore .dockerignore"
PIPELINE_FILES="bitbucket-pipelines.yml .gitlab-ci.yml Jenkinsfile"
PIPELINE_FOLDER=".github/workflows"
DIR_RULE="--dir must be a folder inside the target, given relative to it"
VERSION_SHAPE='^[0-9]+\.[0-9]+\.[0-9]+$'
USER_SETTINGS="settings.json"

TARGET=""
CUSTOM_DIR=""
MOVE=false
ADD_IGNORES=false
ALLOW_DOWNGRADE=false
USER_MODE=false

usage() {
  cat <<USAGE
Usage: bash install.sh <target-repo> [--dir <folder>] [--move] [--add-ignores] [--allow-downgrade]
       bash install.sh --user [--allow-downgrade]

Installs or updates the $PACK skills of this checkout in <target-repo>, the top folder of a git repository that
does not ignore the installed folders or files. Review and commit there.
  --dir <folder>      install into <folder> (relative to the target) instead of $AGENTS_SKILLS; makes no link
  --move              move every skill in a real $CLAUDE_SKILLS folder to $AGENTS_SKILLS and link it
  --add-ignores       append the installed folders to the line-based ignore files that exist
  --allow-downgrade   install even when the target holds a newer version
  --user              install in your Claude Code skills folder (\${CLAUDE_CONFIG_DIR:-~/.claude}/skills) for every
                      repo, and allow the skills to read their own files in its $USER_SETTINGS
USAGE
}

refuse() { echo "install.sh: $1" >&2; exit 1; }
refuse_usage() { echo "install.sh: $1" >&2; usage >&2; exit 2; }

parse_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --dir)
        [ $# -ge 2 ] && [ "${2#-}" = "$2" ] || refuse_usage "--dir needs a folder"
        CUSTOM_DIR="${2%/}"; shift ;;
      --move) MOVE=true ;;
      --add-ignores) ADD_IGNORES=true ;;
      --allow-downgrade) ALLOW_DOWNGRADE=true ;;
      --user) USER_MODE=true ;;
      -h|--help) usage; exit 0 ;;
      -*) refuse_usage "unknown option $1" ;;
      *) [ -z "$TARGET" ] || refuse_usage "more than one target given"; TARGET="$1" ;;
    esac
    shift
  done
  if [ "$USER_MODE" = true ]; then
    [ -z "$TARGET" ] && [ -z "$CUSTOM_DIR" ] && [ "$MOVE" = false ] && [ "$ADD_IGNORES" = false ] \
      || refuse_usage "--user takes no target, --dir, --move or --add-ignores"
    return
  fi
  [ -n "$TARGET" ] || refuse_usage "no target repository given"
  [ -z "$CUSTOM_DIR" ] || [ "$MOVE" = false ] || refuse_usage "--dir and --move cannot be used together"
  case "$CUSTOM_DIR" in
    /*|..|../*|*/..|*/../*) refuse_usage "$DIR_RULE" ;;
  esac
}

in_target() { git -C "$TARGET" "$@"; }
is_real_folder() { [ -d "$1" ] && [ ! -L "$1" ]; }
skill_names() { (cd "$SOURCE/$PACK_DIR/skills" && ls -d */ | tr -d /); }
source_version() { sed -n 's/^  "version": "\(.*\)",$/\1/p' "$SOURCE/$PACK_DIR/.claude-plugin/plugin.json"; }
source_commit() { git -C "$SOURCE" rev-parse HEAD; }
stamp_version() { [ ! -f "$TARGET/$1/$STAMP" ] || sed -n 's/^version: //p' "$TARGET/$1/$STAMP"; }
# The five skill folders and the stamp in a folder: all this script writes there.
skill_paths() {
  local name
  echo "$1/$STAMP"
  for name in $(skill_names); do echo "$1/$name"; done
}
# The files in the five skill folders of a skills folder, relative to it.
skill_files() {
  local root="$1" name
  for name in $(skill_names); do
    [ ! -d "$root/$name" ] || (cd "$root" && find "$name" ! -type d)
  done
}
# Puts a folder in front of each path read from stdin.
under() {
  local path
  while IFS= read -r path; do echo "$1/$path"; done
}
# git status of the given paths (read from stdin, one per line) in the target.
status_of_paths() {
  local paths=() path
  while IFS= read -r path; do paths+=("$path"); done
  in_target status --porcelain --untracked-files=all -- "${paths[@]}"
}

# The stamp names a commit, so the skills must be exactly what that commit holds (#8).
check_source() {
  git -C "$SOURCE" rev-parse HEAD >/dev/null 2>&1 \
    || refuse "$SOURCE is not a git checkout: the version stamp needs its commit"
  [ -z "$(git -C "$SOURCE" status --porcelain -- "$PACK_DIR")" ] \
    || refuse "$SOURCE/$PACK_DIR has uncommitted changes: commit or discard them, so the version and commit reported name what is installed"
}

check_target() {
  [ -d "$TARGET" ] || refuse "target $TARGET does not exist"
  in_target rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || refuse "target $TARGET is not a git repository: an update is only safe where git can undo it"
  [ -z "$(in_target rev-parse --show-prefix)" ] \
    || refuse "target $TARGET is not the top folder of its git repository: give $(in_target rev-parse --show-toplevel)"
}

# --dir as git sees it: git lists nothing beyond a link, so the checks must read the real folder (#8).
resolve_custom_dir() {
  [ -n "$CUSTOM_DIR" ] || return 0
  local existing="$TARGET/$CUSTOM_DIR" missing="" root real
  while [ ! -d "$existing" ]; do
    missing="/$(basename "$existing")$missing"
    existing="$(dirname "$existing")"
  done
  root="$(cd "$TARGET" && pwd -P)"
  real="$(cd "$existing" && pwd -P)$missing"
  case "$real" in
    "$root"/*) CUSTOM_DIR="${real#"$root"/}" ;;
    *) refuse_usage "$DIR_RULE" ;;
  esac
}

# Where the skills are now (or will be installed, when nowhere yet).
current_folder() {
  if [ -n "$CUSTOM_DIR" ]; then echo "$CUSTOM_DIR"; return; fi
  if is_real_folder "$TARGET/$CLAUDE_SKILLS"; then echo "$CLAUDE_SKILLS"; return; fi
  echo "$AGENTS_SKILLS"
}

# Where the skills are after this run.
install_folder() {
  if [ "$MOVE" = true ]; then echo "$AGENTS_SKILLS"; else current_folder; fi
}

check_link() {
  [ -L "$TARGET/$CLAUDE_SKILLS" ] || return 0
  [ "$(readlink "$TARGET/$CLAUDE_SKILLS")" = "$LINK_TARGET" ] \
    || refuse "$CLAUDE_SKILLS is a link to $(readlink "$TARGET/$CLAUDE_SKILLS"), not $LINK_TARGET: use --dir <folder>"
}

check_move() {
  [ "$MOVE" = false ] || is_real_folder "$TARGET/$CLAUDE_SKILLS" \
    || refuse "nothing to move: $CLAUDE_SKILLS is not a real folder in $TARGET"
}

# A real .claude/skills and .agents/skills must not both hold a skill: an agent would read one, a person edit the other (#8).
check_one_copy() {
  is_real_folder "$TARGET/$CLAUDE_SKILLS" || return 0
  local name
  for name in $(skill_names) $(ls "$TARGET/$CLAUDE_SKILLS"); do
    [ ! -d "$TARGET/$AGENTS_SKILLS/$name" ] \
      || refuse "both $CLAUDE_SKILLS and $AGENTS_SKILLS would hold a real copy of $name: remove one, or use --dir <folder>"
  done
}

# Every file this run writes, replaces or removes, relative to a skills folder. The five folders are removed
# before they are copied, so what the target holds there counts; --move takes everything in the folder.
touched_files() {
  local current="$1"
  echo "$STAMP"
  skill_files "$SOURCE/$PACK_DIR/skills"
  if [ "$MOVE" = false ]; then skill_files "$TARGET/$current"; return; fi
  (cd "$TARGET/$current" && find . ! -type d) | sed 's|^\./||'
}

# git status lists nothing for an ignored path, so git could neither show nor undo an update there (#8).
# Reads the paths from stdin, one per line.
check_trackable() {
  local found result=0
  found="$(in_target check-ignore --no-index --stdin 2>&1)" || result=$?
  [ "$result" -ne 0 ] \
    || refuse "this run would write paths that are ignored by git in $TARGET, so git can neither show nor undo an update there: stop ignoring them, or use --dir <folder>. The rules (file:line:rule), then the first such path:
$(in_target check-ignore -v --no-index --stdin <<< "$found" | cut -f1 | sort -u)
$(head -n 1 <<< "$found")"
  [ "$result" -eq 1 ] \
    || refuse "git cannot follow a path this run would write in $TARGET ($found), so it can neither show nor undo an update there: use --dir with a folder that has no link on the way"
}

# Every place this run reads or writes must be one git reports on: an ignore rule can cover single files (#8).
check_all_trackable() {
  local current="$1" folder="$2" paths
  paths="$(
    touched_files "$current" | under "$current"
    [ "$folder" = "$current" ] || touched_files "$current" | under "$folder"
    [ "$folder" != "$AGENTS_SKILLS" ] || [ -n "$CUSTOM_DIR" ] || echo "$CLAUDE_SKILLS"
  )"
  check_trackable <<< "$paths"
}

check_no_local_edits() {
  local edits
  edits="$(skill_paths "$1" | status_of_paths)"
  [ -z "$edits" ] || refuse "uncommitted changes in the target skill folders; commit or discard them first:
$edits"
}

is_older() {
  local a b
  IFS=. read -r -a a <<< "$1"
  IFS=. read -r -a b <<< "$2"
  local i
  for i in 0 1 2; do
    [ "${a[$i]}" -eq "${b[$i]}" ] || { [ "${a[$i]}" -lt "${b[$i]}" ]; return; }
  done
  return 1
}

check_no_downgrade() {
  local folder="$1" installed
  installed="$(stamp_version "$folder")"
  [ "$ALLOW_DOWNGRADE" = false ] || return 0
  [ -n "$installed" ] || return 0
  [[ "$installed" =~ $VERSION_SHAPE ]] \
    || refuse "$folder/$STAMP says version $installed, which is not <number>.<number>.<number>, so it cannot be compared: correct it, or use --allow-downgrade to install over it"
  ! is_older "$(source_version)" "$installed" \
    || refuse "the target holds $PACK $installed, newer than $(source_version): this would be a downgrade. Use --allow-downgrade to do it anyway"
}

# What the target holds before this run, in words.
installed_label() {
  local folder="$1" version name
  version="$(stamp_version "$folder")"
  if [ -n "$version" ]; then echo "$version"; return; fi
  for name in $(skill_names); do
    if [ -d "$TARGET/$folder/$name" ]; then echo "unknown version"; return; fi
  done
  echo "not installed"
}

move_skills() {
  local entry
  mkdir -p "$TARGET/$AGENTS_SKILLS"
  for entry in "$TARGET/$CLAUDE_SKILLS"/* "$TARGET/$CLAUDE_SKILLS"/.[!.]*; do
    [ ! -e "$entry" ] || mv "$entry" "$TARGET/$AGENTS_SKILLS/"
  done
  rmdir "$TARGET/$CLAUDE_SKILLS"
  echo "Moved every skill in $CLAUDE_SKILLS to $AGENTS_SKILLS."
}

replace_skills() {
  local folder="$1" name
  mkdir -p "$TARGET/$folder"
  for name in $(skill_names); do
    rm -rf "${TARGET:?}/$folder/$name"
    cp -R "$SOURCE/$PACK_DIR/skills/$name" "$TARGET/$folder/$name"
  done
}

write_stamp() {
  printf 'pack: %s\nversion: %s\ncommit: %s\n' "$PACK" "$(source_version)" "$(source_commit)" > "$TARGET/$1/$STAMP"
}

link_claude_skills() {
  [ ! -L "$TARGET/$CLAUDE_SKILLS" ] || return 0
  if [ -e "$TARGET/$CLAUDE_SKILLS" ]; then
    echo "$CLAUDE_SKILLS exists and is not a folder or a link, so no link was made: Claude Code will not see the skills in $AGENTS_SKILLS."
    return
  fi
  mkdir -p "$TARGET/$(dirname "$CLAUDE_SKILLS")"
  ln -s "$LINK_TARGET" "$TARGET/$CLAUDE_SKILLS"
  echo "Linked $CLAUDE_SKILLS -> $LINK_TARGET, so Claude Code reads the same folder."
}

# Every path this run may have written.
written_paths() {
  skill_paths "$1"
  if [ "$MOVE" = true ]; then echo "$AGENTS_SKILLS"; fi
  if [ "$MOVE" = true ] || [ -L "$TARGET/$CLAUDE_SKILLS" ]; then echo "$CLAUDE_SKILLS"; fi
}

report() {
  local folder="$1" before="$2" changed
  echo "$PACK $before -> $(source_version) (commit $(source_commit)) in $TARGET/$folder"
  changed="$(written_paths "$folder" | status_of_paths)"
  if [ -z "$changed" ]; then echo "Nothing to change."; return; fi
  echo "Changed files (not committed; review with git diff, then commit):"
  echo "$changed"
}

explain_in_place() {
  [ "$1" = "$CLAUDE_SKILLS" ] && [ -z "$CUSTOM_DIR" ] || return 0
  echo "$CLAUDE_SKILLS is a real folder in this repo, so the skills were installed there and nothing was moved."
  echo "To move every skill in it to $AGENTS_SKILLS and link $CLAUDE_SKILLS to it: bash install.sh \"$TARGET\" --move"
}

# The folders a linter, formatter or image build should skip.
installed_paths() {
  echo "$1"
  if [ -L "$TARGET/$CLAUDE_SKILLS" ]; then echo "$CLAUDE_SKILLS"; fi
}

# An ignore file covers a folder when a whole line is the folder or one of its parents (a leading or trailing /
# allowed; a carriage return or spaces at the line end do not count).
is_covered() {
  local entry="$2" lines
  lines="$(sed 's/[[:space:]]*$//' "$1")"
  while true; do
    if grep -qxF -e "$entry" -e "$entry/" -e "/$entry" -e "/$entry/" <<< "$lines"; then return 0; fi
    case "$entry" in */*) entry="${entry%/*}" ;; *) return 1 ;; esac
  done
}

# Says, or with --add-ignores adds, the lines an existing ignore file lacks.
handle_ignore_file() {
  local file="$1" folder="$2" path
  [ -f "$TARGET/$file" ] || return 0
  while IFS= read -r path; do
    if is_covered "$TARGET/$file" "$path"; then continue; fi
    if [ "$ADD_IGNORES" = false ]; then echo "Add to $file: $path"; continue; fi
    [ -z "$(tail -c 1 "$TARGET/$file")" ] || echo >> "$TARGET/$file"
    echo "$path" >> "$TARGET/$file"
    echo "Added to $file: $path"
  done < <(installed_paths "$folder")
}

pipeline_files() {
  local file
  for file in $PIPELINE_FILES; do
    if [ -f "$TARGET/$file" ]; then echo "$file"; fi
  done
  if [ -d "$TARGET/$PIPELINE_FOLDER" ]; then (cd "$TARGET" && find "$PIPELINE_FOLDER" -type f | sort); fi
}

explain_pipelines() {
  local folder="$1" file lines found
  echo
  echo "Keep the installed folders out of this repo's CI and CD checks:"
  lines="$(for file in $IGNORE_FILES; do handle_ignore_file "$file" "$folder"; done)"
  if [ -n "$lines" ]; then echo "$lines"; fi
  if [ -n "$lines" ] && [ "$ADD_IGNORES" = false ]; then echo "(Commit the installed skills, then run again with --add-ignores to append these lines for you.)"; fi
  found="$(pipeline_files)"
  if [ -n "$found" ]; then
    echo "Pipeline files found; add a path filter by hand so a change under $(installed_paths "$folder" | tr '\n' ' ')alone does not run checks or deploys:"
    echo "$found"
  fi
  echo "Linters configured in code (for example eslint.config.js) are not detected: exclude the folders there by hand."
}

# User mode: the Claude Code configuration folder and the metadata.version of an installed SKILL.md.
config_folder() { echo "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; }
skill_version() { sed -n 's/^  version: //p' "$1" | head -n 1; }

# At user level the installed version is each skill's own metadata.version: no stamp sits among the user's skills.
check_user_no_downgrade() {
  local skills="$1" name installed
  [ "$ALLOW_DOWNGRADE" = false ] || return 0
  for name in $(skill_names); do
    [ -f "$skills/$name/SKILL.md" ] || continue
    installed="$(skill_version "$skills/$name/SKILL.md")"
    [[ "$installed" =~ $VERSION_SHAPE ]] \
      || refuse "$skills/$name/SKILL.md says version '$installed', which is not <number>.<number>.<number>, so it cannot be compared: use --allow-downgrade to install over it"
    ! is_older "$(source_version)" "$installed" \
      || refuse "$skills/$name holds $PACK $installed, newer than $(source_version): this would be a downgrade. Use --allow-downgrade to do it anyway"
  done
}

# An installed skill holds no record of what was installed, so an edit cannot be told from an older version: a folder
# that differs from the source is copied aside, outside the skills folder so it is never loaded, before it is replaced.
backup_changed_skills() {
  local config="$1" backup="" name
  for name in $(skill_names); do
    [ -d "$config/skills/$name" ] || continue
    ! diff -r "$SOURCE/$PACK_DIR/skills/$name" "$config/skills/$name" > /dev/null || continue
    [ -n "$backup" ] || backup="$(new_backup_folder "$config")"
    cp -R "$config/skills/$name" "$backup/$name"
    echo "Copied $config/skills/$name to $backup/$name before replacing it, as it differs from this version."
  done
}

# A new folder per run, named by its UTC time: a second run in the same second gets a numbered one beside it.
new_backup_folder() {
  local base folder n=1
  base="$1/skills-backup/$(date -u +%Y%m%dT%H%M%SZ)"
  folder="$base"
  while [ -e "$folder" ]; do n=$((n + 1)); folder="$base-$n"; done
  mkdir -p "$folder"
  echo "$folder"
}

# The real path a folder has, or will have once created: its nearest existing parent resolved, then the rest.
real_path() {
  local path="$1" rest=""
  until [ -d "$path" ]; do rest="/$(basename "$path")$rest"; path="$(dirname "$path")"; done
  echo "$(cd "$path" && pwd -P)$rest"
}

# The read rules go into settings.json, so a path holding a control character is refused before anything is copied.
check_no_control_character() {
  local path
  for path in "$@"; do
    [[ "$path" != *[[:cntrl:]]* ]] \
      || refuse "'$path' holds a control character, such as a tab or a line break: use a config folder whose path has none"
  done
}

# A settings.json the merge cannot read is refused before anything is copied. Without jq it is not read at all.
check_settings() {
  local settings="$1"
  [ -f "$settings" ] && command -v jq > /dev/null || return 0
  jq -e '(.permissions // {} | type == "object") and ((.permissions.allow // []) | type == "array")' "$settings" > /dev/null 2>&1 \
    || refuse "$settings is not a JSON object whose permissions.allow is a list: correct it first"
}

settings_allow() {
  if command -v jq > /dev/null; then
    jq -e --arg rule "$2" '(.permissions.allow // []) | index($rule) != null' "$1" > /dev/null
  else
    grep -qF "$(json_string "$2")" "$1"
  fi
}

# A JSON string of a value, its backslashes and double quotes escaped (control characters are refused earlier).
json_string() {
  local value="${1//\\/\\\\}"
  printf '"%s"' "${value//\"/\\\"}"
}

# A skill reads its own files outside the session folder; Claude Code asks, or denies in a headless run, unless a
# user-settings rule allows the folder. "//" starts an absolute path in a rule.
add_read_rules() {
  local settings="$1" rule allow="" separator=$',\n      '
  shift
  if [ -e "$settings" ]; then
    for rule in "$@"; do add_read_rule "$settings" "$rule"; done
    return
  fi
  for rule in "$@"; do allow="${allow:+$allow$separator}$(json_string "$rule")"; done
  printf '{\n  "permissions": {\n    "allow": [\n      %s\n    ]\n  }\n}\n' "$allow" > "$settings"
  echo "Created $settings allowing $*, so the skills can read their own files."
}

add_read_rule() {
  local settings="$1" rule="$2" merged
  if settings_allow "$settings" "$rule"; then echo "$settings already allows $rule."; return; fi
  if ! command -v jq > /dev/null; then
    echo "jq was not found, so $settings was not changed. Add \"$rule\" to permissions.allow there, so the skills can read their own files."
    return
  fi
  merged="$(jq --arg rule "$rule" '.permissions.allow = ((.permissions.allow // []) + [$rule])' "$settings")"
  printf '%s\n' "$merged" > "$settings"
  echo "Added $rule to permissions.allow in $settings (jq rewrites the file's formatting), so the skills can read their own files."
}

main_user() {
  local config skills linked real
  config="$(config_folder)"
  skills="$config/skills"
  check_source
  check_no_control_character "$config" "$(real_path "$skills")"
  check_settings "$config/$USER_SETTINGS"
  check_user_no_downgrade "$skills"
  backup_changed_skills "$config"
  TARGET="$config"
  replace_skills skills
  echo "$PACK $(source_version) (commit $(source_commit)) installed in $skills: $(skill_names | tr '\n' ' ')"
  # Claude Code checks the path it reads, the linked one when the folder is reached through a symlink, so both.
  linked="$(cd "$skills" && pwd -L)"
  real="$(cd "$skills" && pwd -P)"
  if [ "$linked" = "$real" ]; then
    add_read_rules "$config/$USER_SETTINGS" "Read(/$real/**)"
  else
    add_read_rules "$config/$USER_SETTINGS" "Read(/$real/**)" "Read(/$linked/**)"
  fi
}

main() {
  parse_args "$@"
  if [ "$USER_MODE" = true ]; then main_user; return; fi
  check_source
  check_target
  resolve_custom_dir
  local current folder before
  current="$(current_folder)"
  folder="$(install_folder)"
  [ -n "$CUSTOM_DIR" ] || { check_link; check_move; check_one_copy; }
  check_all_trackable "$current" "$folder"
  check_no_local_edits "$current"
  check_no_downgrade "$current"
  before="$(installed_label "$current")"
  [ "$MOVE" = false ] || move_skills
  replace_skills "$folder"
  write_stamp "$folder"
  [ "$folder" != "$AGENTS_SKILLS" ] || [ -n "$CUSTOM_DIR" ] || link_claude_skills
  report "$folder" "$before"
  explain_in_place "$folder"
  explain_pipelines "$folder"
}

main "$@"

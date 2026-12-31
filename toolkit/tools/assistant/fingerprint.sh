#!/usr/bin/env bash
# fingerprint.sh — read-only repository state snapshot for drift detection.
#
# Usage: tools/assistant/fingerprint.sh [--detail] [api|frontend|infra ...]
#   default: all three repositories
#   --detail: show path names (redacted per kt_path_denied)
#
# Output: per-repository line, then fingerprint: line. Writes nothing.
# Spec: FR-025, FR-036, SC-001, FC-02 | Contract: contracts/fingerprint.md

set -u -f
. "$(cd "$(dirname "$0")/../knowledge" && pwd)/lib.sh"

DETAIL=0
REPOS=()

while (($#)); do
  case "$1" in
    --detail) DETAIL=1; shift ;;
    api|frontend|infra) REPOS+=("$1"); shift ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) kt_die "unknown argument: $1" ;;
  esac
done

[[ ${#REPOS[@]} -gt 0 ]] || REPOS=(api frontend infra)

fp_git() {
  local dir=$1 subcmd=$2; shift 2
  case "$subcmd" in
    symbolic-ref|rev-parse|for-each-ref|ls-files|status) ;;
    *) kt_die "blocked git subcommand (not on fingerprint allowlist): $subcmd" ;;
  esac
  git --no-pager --no-optional-locks -c core.fsmonitor=false -c core.untrackedCache=false -C "$dir" "$subcmd" "$@"
}

fp_branch() {
  local dir=$1 br
  br=$(fp_git "$dir" symbolic-ref -q HEAD 2>/dev/null || true)
  if [[ -n $br ]]; then
    printf '%s' "$br"
  else
    printf 'DETACHED'
  fi
}

fp_head() {
  local dir=$1
  fp_git "$dir" rev-parse --verify -q HEAD 2>/dev/null || printf '0000000000000000000000000000000000000000'
}

fp_refs() {
  local dir=$1
  fp_git "$dir" for-each-ref --format='%(refname) %(objectname)' 2>/dev/null
}

fp_index() {
  local dir=$1
  fp_git "$dir" ls-files --stage 2>/dev/null | sha256sum | awk '{print $1}'
}

fp_worktree() {
  local dir=$1 output modified staged untracked stash
  output=$(fp_git "$dir" status --porcelain=v2 --untracked-files=normal 2>/dev/null || true)
  modified=$(printf '%s' "$output" | grep -c '^1 ' || true)
  staged=$(printf '%s' "$output" | grep -c '^2 ' || true)
  untracked=$(printf '%s' "$output" | grep -c '^\?' || true)
  stash=$(fp_git "$dir" for-each-ref 'refs/stash' --format='%(refname)' 2>/dev/null | wc -l || true)
  printf '%d %d %d %d' "$modified" "$staged" "$untracked" "$stash"
}

# NUL-separated changed paths; a rename yields both the new and the old path.
fp_changed_paths() {
  local dir=$1 entry from
  while IFS= read -r -d '' entry; do
    printf '%s\0' "${entry:3}"
    if [[ ${entry:0:2} == *[RC]* ]]; then
      IFS= read -r -d '' from && printf '%s\0' "$from"
    fi
  done < <(fp_git "$dir" status --porcelain=v1 -z --untracked-files=normal 2>/dev/null)
}

# Digest of the content of changed files. Denied paths are never opened: they
# contribute their name only. Spaces are masked for this check because
# kt_path_denied also rejects them, and such files must still be compared.
fp_content() {
  local dir=$1 p value
  while IFS= read -r -d '' p; do
    if kt_path_denied "${p// /_}"; then
      value=excluded
    elif [[ -L $dir/$p ]]; then
      value="link $(readlink -- "$dir/$p")"
    elif [[ -f $dir/$p ]]; then
      value=$(sha256sum <"$dir/$p" 2>/dev/null) || value=unreadable
    else
      value=not-a-file
    fi
    printf '%s\0%s\0' "$p" "$value"
  done < <(fp_changed_paths "$dir") | sha256sum | awk '{print $1}'
}

fp_combined() {
  local dir=$1
  {
    fp_branch "$dir"; printf '\n'
    fp_head "$dir"; printf '\n'
    fp_refs "$dir"
    fp_index "$dir"
    fp_git "$dir" status --porcelain=v2 --untracked-files=normal 2>/dev/null
    fp_content "$dir"
  } | sha256sum | awk '{print $1}'
}

fp_detail() {
  local dir=$1 repo=$2 p
  while IFS= read -r -d '' p; do
    if [[ -n $p ]]; then
      if kt_path_denied "$p"; then
        printf '%s       <excluded>\n' "$repo"
      else
        printf '%s       %s\n' "$repo" "$p"
      fi
      repo=""
    fi
  done < <(fp_changed_paths "$dir" | sort -zu)
}

declare -A fp_map
FP_ORDER=()

for repo in "${REPOS[@]}"; do
  dir=$(kt_repo_dir "$repo") || kt_die "repository not found or excluded: $repo"
  
  branch=$(fp_branch "$dir")
  head=$(fp_head "$dir")
  refs=$(fp_refs "$dir" | wc -l)
  index=$(fp_index "$dir")
  read -r modified staged untracked stash < <(fp_worktree "$dir")
  combined=$(fp_combined "$dir")
  
  fp_map[$repo]=$combined
  FP_ORDER+=("$repo")
  
  printf '%s       combined=%s branch=%s head=%s refs=%d staged=%d modified=%d untracked=%d stash=%d\n' \
    "$repo" "$combined" "$branch" "$head" "$refs" "$staged" "$modified" "$untracked" "$stash"
  
  if [[ $DETAIL -eq 1 ]]; then
    fp_detail "$dir" "$repo"
  fi
done

printf 'fingerprint:'
for repo in "${FP_ORDER[@]}"; do
  printf ' %s=%s' "$repo" "${fp_map[$repo]}"
done
printf '\n'
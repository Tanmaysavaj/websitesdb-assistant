# lib.sh — shared helpers for the WebsitesDB knowledge tools (sourced, not executed).
#
# Design constraints (see docs/engineering/README.md):
#   * Read-only: only allowlisted, non-mutating git subcommands; no fetch/checkout/stash/reset.
#   * Scope: exactly websitesdb-api, websitesdb-frontend and websitesdb-infra.
#   * Paths: strict per-repository allowlist plus a deny-list; secrets are never read for output.
# Requires bash 4+, git, POSIX awk and GNU coreutils (WSL, Linux or Git Bash).

set -o pipefail
export LC_ALL=C GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0 GIT_PAGER=cat PAGER=cat

KT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KT_ROOT="$(cd "$KT_DIR/../.." && pwd)"
KT_DOCS_DEFAULT="$KT_ROOT/docs/engineering"

kt_die() { echo "error: $*" >&2; exit 64; }

# Repository locations come from config/repos.conf (key=path, "~/" expands to $HOME), so the toolkit
# can live outside the repositories. Without an entry, the legacy layout (toolkit inside infra) applies.
kt_conf_repo() {
  local f="$KT_ROOT/config/repos.conf" v
  [[ -f $f ]] || return 1
  v=$(awk -F= -v k="$1" '$0 !~ /^[[:space:]]*#/ && $1 == k { sub(/^[^=]*=/, ""); print; exit }' "$f")
  [[ -n $v ]] || return 1
  [[ $v == "~/"* ]] && v="$HOME/${v#\~/}"
  printf '%s\n' "$v"
}

# Repository keys map to the three authoritative repositories only.
# KNOWLEDGE_REPO_* overrides take precedence (hermetic self-test); excluded locations are refused.
kt_repo_dir() {
  local dir
  case "$1" in
    api)      dir="${KNOWLEDGE_REPO_API:-$(kt_conf_repo api || echo "$KT_ROOT/websitesdb-api")}" ;;
    frontend) dir="${KNOWLEDGE_REPO_FRONTEND:-$(kt_conf_repo frontend || echo "$KT_ROOT/websitesdb-frontend")}" ;;
    infra)    dir="${KNOWLEDGE_REPO_INFRA:-$(kt_conf_repo infra || echo "$KT_ROOT")}" ;;
    *) return 2 ;;
  esac
  case "/$dir/" in */websitesdb-testing/*|*/volumes/*) return 2 ;; esac
  [[ -d $dir ]] || return 1
  printf '%s\n' "$dir"
}

kt_repo_name() {
  case "$1" in api) echo websitesdb-api ;; frontend) echo websitesdb-frontend ;; infra) echo websitesdb-infra ;; *) echo "?" ;; esac
}

# Read-only git wrapper. Any subcommand not listed here is refused.
kt_git() {
  local dir=$1; shift
  case "$1" in
    rev-parse|rev-list|cat-file|diff|grep|merge-base|show-ref|symbolic-ref|ls-tree) ;;
    *) kt_die "blocked git subcommand (not on read-only allowlist): $1" ;;
  esac
  git --no-pager --no-optional-locks -c core.fsmonitor=false -c core.untrackedCache=false -C "$dir" "$@"
}

KT_RE_REF='^refs/(heads|remotes|tags)/[A-Za-z0-9._/-]+$'
KT_RE_SHA='^[0-9a-f]{40}$'
KT_RE_ID='^[A-Za-z0-9._-]+$'

# Fully qualified refs only; HEAD is accepted only where a caller explicitly allows it.
kt_ref_valid() { [[ $1 =~ $KT_RE_REF && $1 != *..* && $1 != *//* ]]; }
kt_sha_valid() { [[ $1 =~ $KT_RE_SHA ]]; }

# Deny-list: secrets, data, logs, excluded repositories and local tooling folders.
KT_RE_DENY_SEG='(^|/)(volumes|websitesdb-testing|node_modules|\.git|\.vscode|\.idea|secrets?|credentials?|certs?|private|logs?)(/|$)'
KT_RE_DENY_ENV='(^|/)\.env'
KT_RE_DENY_EXT='\.(pem|key|crt|cer|der|p12|pfx|jks|keystore|log|sql|dump|bak|tfstate|env)$'
KT_RE_DENY_KEY='(^|/)id_(rsa|dsa|ecdsa|ed25519)'
kt_path_denied() {
  local p=$1
  [[ -z $p || $p == /* || $p == *..* || $p == *\\* || $p == *' '* ]] && return 0
  [[ $p =~ $KT_RE_DENY_SEG || $p =~ $KT_RE_DENY_ENV || $p =~ $KT_RE_DENY_EXT || $p =~ $KT_RE_DENY_KEY ]] && return 0
  return 1
}

# Allowlist: source files that knowledge documents and maps may reference, per repository.
KT_RE_API_SRC='^[A-Za-z0-9_./-]+\.go$'
KT_RE_API_CFG='^(go\.mod|Dockerfile|bitbucket-pipelines\.yml)$'
KT_RE_FE_SRC='^[]A-Za-z0-9_./@[-]+\.(vue|ts|js|mjs|cjs)$'
KT_RE_FE_CFG='^(package\.json|Dockerfile|bitbucket-pipelines\.yml)$'
KT_RE_INFRA_CFG='^(docker-compose\.yml|Makefile|bitbucket-pipelines\.yml)$'
KT_RE_INFRA_SUB='^(nginx/[A-Za-z0-9_./-]+\.conf|scripts/[A-Za-z0-9_.-]+\.sh|traefik/[A-Za-z0-9_./-]+\.(yml|yaml|toml)|(elasticsearch|kibana)/([A-Za-z0-9_./-]+\.yml|Dockerfile))$'
kt_path_allowed() {
  local repo=$1 p=$2
  kt_path_denied "$p" && return 1
  if [[ $repo == infra && $p =~ (^|/)(websitesdb-api|websitesdb-frontend)(/|$) ]]; then
    return 1
  fi
  case "$repo" in
    api)      [[ $p =~ $KT_RE_API_SRC || $p =~ $KT_RE_API_CFG ]] ;;
    frontend) [[ $p =~ $KT_RE_FE_SRC || $p =~ $KT_RE_FE_CFG ]] ;;
    infra)    [[ $p =~ $KT_RE_INFRA_CFG || $p =~ $KT_RE_INFRA_SUB ]] ;;
    *) return 1 ;;
  esac
}

# Resolve a ref to a full commit SHA (prints nothing and fails if missing).
kt_resolve() { kt_git "$1" rev-parse --verify --quiet "$2^{commit}" 2>/dev/null; }

kt_trim() { local s=$1; s="${s#"${s%%[![:space:]]*}"}"; s="${s%"${s##*[![:space:]]}"}"; printf '%s' "$s"; }

# Front matter → TSV records (see fm.awk).
kt_fm() { awk -f "$KT_DIR/fm.awk" "$1"; }

# Knowledge documents under a docs directory (templates, README and INDEX excluded).
kt_doc_files() {
  find "$1" -type f -name '*.md' ! -path '*/templates/*' ! -name README.md ! -name INDEX.md 2>/dev/null | LC_ALL=C sort
}

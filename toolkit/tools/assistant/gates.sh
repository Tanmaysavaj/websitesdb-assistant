#!/usr/bin/env bash
# gates.sh ? read-only gate record checks (version, status, draft subcommands).
#
# Usage:
#   tools/assistant/gates.sh version <KEY> <artifact>
#   tools/assistant/gates.sh status <KEY>
#   tools/assistant/gates.sh draft <KEY> <Gn> <decision> <artifact>
#
# Contract: specs/001-jira-engineering-assistant/contracts/gate-record.md

set -u -f
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../knowledge" && pwd)/lib.sh"
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

GATES_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

gates_key_check() {
  local key=$1 rc
  if as_key_valid "$key"; then
    return 0
  else
    rc=$?
  fi
  case $rc in
    1) kt_die "invalid ticket key: $key" ;;
    2) kt_die "unconfigured project key: ${key%%-*}" ;;
    *) kt_die "could not validate ticket key" ;;
  esac
}

gates_artifact_path() {
  local key=$1 artifact=$2
  [[ $artifact =~ ^[A-Za-z0-9._/-]+$ ]] || kt_die "invalid artifact path: $artifact"
  case "$artifact" in
    ""|/*|*\\*|..|../*|*/..|*/../*|*//*)
      kt_die "invalid artifact path: $artifact"
      ;;
  esac
  printf '%s/%s/%s\n' "$AS_TICKETS_DIR" "$key" "$artifact"
}

gates_hash_file() {
  local path=$1
  sha256sum < "$path" | awk '{print $1}'
}

cmd_version() {
  [[ $# -eq 2 ]] || kt_die "usage: gates.sh version <KEY> <artifact>"
  local key=$1 path sha
  as_conf_load
  gates_key_check "$key"
  path=$(gates_artifact_path "$key" "$2")
  [[ -f $path && -r $path ]] || exit 4
  sha=$(gates_hash_file "$path") || kt_die "could not hash artifact: $path"
  [[ $sha =~ ^[0-9a-f]{64}$ ]] || kt_die "could not hash artifact: $path"
  printf 'artifact_sha256: %s\n' "$sha"
}

gates_gate_index() {
  case "$1" in
    G1) printf '0' ;;
    G2) printf '1' ;;
    G3) printf '2' ;;
    G4) printf '3' ;;
    G5) printf '4' ;;
    G6) printf '5' ;;
    *) return 1 ;;
  esac
}

gates_parse_records() {
  local key=$1 path=$2
  awk -v ticket="$key" '
    function trim(s) {
      sub(/^[ \t]+/, "", s)
      sub(/[ \t]+$/, "", s)
      return s
    }
    function malformed(message) {
      printf "malformed gate record at line %d: %s\n", start_line, message > "/dev/stderr"
      failed = 1
      exit 6
    }
    function flush_record( i, required, names, n, field) {
      if (!active) return
      if (gate !~ /^G[1-6]$/) malformed("invalid gate")
      if (decision != "approve" && decision != "reject" && decision != "revise" && decision != "failure")
        malformed("invalid decision")
      if (ticket_value == "" || ticket_value != ticket) malformed("ticket does not match command key")
      names = "decision ticket words timestamp artifact artifact_sha256 fingerprint"
      n = split(names, required, " ")
      for (i = 1; i <= n; i++)
        if (!(required[i] in seen) || value[required[i]] == "") malformed("missing " required[i])
      if (decision == "failure" &&
          !("condition" in seen && value["condition"] != "" &&
            "detail" in seen && value["detail"] != ""))
        malformed("failure entry requires condition and detail")
      printf "%d\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", \
        start_line, gate, decision, ticket_value, value["words"], value["timestamp"], \
        value["artifact"], value["artifact_sha256"], value["fingerprint"], \
        value["condition"], value["detail"]
      active = 0
    }
    {
      line = $0
      sub(/\r$/, "", line)
      if (line ~ /^gate:[ \t]*/) {
        flush_record()
        active = 1
        entry_pending = 0
        start_line = NR
        gate = trim(substr(line, index(line, ":") + 1))
        ticket_value = ""
        decision = ""
        for (field in seen) delete seen[field]
        for (field in value) delete value[field]
        seen["gate"] = 1
        value["gate"] = gate
        next
      }
      if (line ~ /^gate([ \t]|$)/) {
        start_line = NR
        malformed("malformed gate field")
      }
      if (line ~ /^##[ \t]+entry[ \t]*$/) {
        flush_record()
        entry_pending = 1
        next
      }
      if (line ~ /^#[#]?[ \t]/) {
        flush_record()
        entry_pending = 0
        next
      }
      if (!active) {
        if (line ~ /^[ \t]*$/) next
        if (entry_pending ||
            line ~ /^(decision|ticket|words|timestamp|artifact|artifact_sha256|fingerprint|condition|detail):/) {
          start_line = NR
          malformed("entry fields must begin with gate")
        }
        next
      }
      if (line ~ /^[ \t]*$/) next
      colon = index(line, ":")
      if (!colon) malformed("expected key: value")
      name = trim(substr(line, 1, colon - 1))
      field = trim(substr(line, colon + 1))
      if (index(field, "\t")) malformed("tab in field value")
      if (name !~ /^(decision|ticket|words|timestamp|artifact|artifact_sha256|fingerprint|condition|detail)$/)
        malformed("unknown field " name)
      if (name in seen) malformed("duplicate field " name)
      seen[name] = 1
      value[name] = field
      if (name == "ticket") ticket_value = field
      if (name == "decision") decision = field
    }
    END {
      if (!failed) flush_record()
    }
  ' "$path"
}

gates_words_match() {
  local decision=$1 gate=$2 key=$3 words=$4 expected
  case "$decision" in
    approve|reject|revise)
      expected="$decision $gate $key"
      [[ $decision == approve && $words == "$expected" ]] && return 0
      local prefix="$expected: "
      [[ $words == "$prefix"* && ${words#"$prefix"} =~ [^[:space:]] ]]
      ;;
    failure) [[ -n $words ]] ;;
    *) return 1 ;;
  esac
}

gates_fingerprint_fields() {
  local fingerprint=$1
  [[ $fingerprint =~ ^api=([0-9a-f]{64})[[:space:]]frontend=([0-9a-f]{64})[[:space:]]infra=([0-9a-f]{64})$ ]]
}

gates_current_fingerprint() {
  local output line
  if ! output=$(bash "$GATES_DIR/fingerprint.sh"); then
    kt_die "fingerprint.sh failed while checking gate drift"
  fi
  line=$(printf '%s\n' "$output" | awk '/^fingerprint:/ { value=$0 } END { print value }')
  [[ $line =~ ^fingerprint:[[:space:]]api=([0-9a-f]{64})[[:space:]]frontend=([0-9a-f]{64})[[:space:]]infra=([0-9a-f]{64})$ ]] ||
    kt_die "fingerprint.sh returned malformed output"
  printf '%s\t%s\t%s\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
}

cmd_status() {
  [[ $# -eq 1 ]] || kt_die "usage: gates.sh status <KEY>"
  local key=$1 path parsed rc
  as_conf_load
  gates_key_check "$key"
  path="$AS_TICKETS_DIR/$key/gates.md"

  local -a gate_names=(G1 G2 G3 G4 G5 G6)
  local -a state=(none none none none none none)
  local -a decision=("" "" "" "" "" "")
  local -a words=("" "" "" "" "" "")
  local -a artifact=("" "" "" "" "" "")
  local -a artifact_sha=("" "" "" "" "" "")
  local -a fingerprint=("" "" "" "" "" "")
  local -a fingerprint_api=("" "" "" "" "" "")
  local -a fingerprint_frontend=("" "" "" "" "" "")
  local -a fingerprint_infra=("" "" "" "" "" "")
  local -a source_line=(0 0 0 0 0 0)
  local -a present=(0 0 0 0 0 0)
  local record_line record_gate record_decision record_ticket record_words record_timestamp
  local record_artifact record_sha record_fingerprint record_condition record_detail idx
  local any_valid=0

  if [[ -e $path && ! -r $path ]]; then
    printf 'malformed gate record at line 0: gates.md is unreadable\n' >&2
    exit 6
  fi
  if [[ -f $path ]]; then
    if parsed=$(gates_parse_records "$key" "$path"); then
      :
    else
      rc=$?
      exit "$rc"
    fi
    if [[ -n $parsed ]]; then
      while IFS=$'\t' read -r record_line record_gate record_decision record_ticket record_words record_timestamp record_artifact record_sha record_fingerprint record_condition record_detail; do
        idx=$(gates_gate_index "$record_gate") || {
          printf 'malformed gate record at line %s: invalid gate\n' "$record_line" >&2
          exit 6
        }
        [[ $record_sha =~ ^[0-9a-f]{64}$ ]] || {
          printf 'malformed gate record at line %s: invalid artifact_sha256\n' "$record_line" >&2
          exit 6
        }
        [[ $record_timestamp =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]+)?([+-][0-9]{2}:[0-9]{2}|Z)$ ]] || {
          printf 'malformed gate record at line %s: invalid timestamp\n' "$record_line" >&2
          exit 6
        }
        case "$record_artifact" in
          ""|/*|*\\*|..|../*|*/..|*/../*|*//*)
            printf 'malformed gate record at line %s: invalid artifact path\n' "$record_line" >&2
            exit 6
            ;;
        esac
        [[ $record_artifact =~ ^[A-Za-z0-9._/-]+$ ]] || {
          printf 'malformed gate record at line %s: invalid artifact path\n' "$record_line" >&2
          exit 6
        }
        gates_fingerprint_fields "$record_fingerprint" || {
          printf 'malformed gate record at line %s: invalid fingerprint\n' "$record_line" >&2
          exit 6
        }
        present[$idx]=1
        source_line[$idx]=$record_line
        decision[$idx]=$record_decision
        words[$idx]=$record_words
        artifact[$idx]=$record_artifact
        artifact_sha[$idx]=$record_sha
        fingerprint[$idx]=$record_fingerprint
        fingerprint_api[$idx]=${BASH_REMATCH[1]}
        fingerprint_frontend[$idx]=${BASH_REMATCH[2]}
        fingerprint_infra[$idx]=${BASH_REMATCH[3]}
      done <<< "$parsed"
    fi
  fi

  local blocked=0 invalid_chain=0 gate_path current_sha
  for ((idx=0; idx<6; idx++)); do
    if [[ $invalid_chain -eq 1 ]]; then
      state[$idx]="invalid(earlier_gate_invalid)"
      continue
    fi
    if [[ $blocked -eq 1 ]]; then
      if [[ ${present[$idx]} -eq 1 ]]; then
        state[$idx]="invalid(earlier_gate_invalid)"
        invalid_chain=1
      fi
      continue
    fi
    [[ ${present[$idx]} -eq 1 ]] || {
      blocked=1
      continue
    }
    if [[ $idx -gt 0 && ${source_line[$idx]} -le ${source_line[$((idx - 1))]} ]]; then
      state[$idx]="invalid(earlier_gate_invalid)"
      blocked=1
      invalid_chain=1
      continue
    fi
    if ! gates_words_match "${decision[$idx]}" "${gate_names[$idx]}" "$key" "${words[$idx]}"; then
      state[$idx]="invalid(words_mismatch)"
      blocked=1
      invalid_chain=1
      continue
    fi
    case "${decision[$idx]}" in
      reject) state[$idx]=rejected; blocked=1 ;;
      revise) state[$idx]=revising; blocked=1 ;;
      failure)
        state[$idx]="invalid(failure)"
        blocked=1
        invalid_chain=1
        ;;
      approve)
        gate_path=$(gates_artifact_path "$key" "${artifact[$idx]}")
        if [[ ! -f $gate_path || ! -r $gate_path ]]; then
          state[$idx]="invalid(artifact_missing)"
          blocked=1
          invalid_chain=1
        else
          current_sha=$(gates_hash_file "$gate_path") || kt_die "could not hash artifact: $gate_path"
          if [[ $current_sha != "${artifact_sha[$idx]}" ]]; then
            state[$idx]="invalid(artifact_changed)"
            blocked=1
            invalid_chain=1
          else
            state[$idx]=valid
            any_valid=1
          fi
        fi
        ;;
    esac
  done

  for ((idx=0; idx<6; idx++)); do
    printf '%s: %s\n' "${gate_names[$idx]}" "${state[$idx]}"
  done

  if [[ $any_valid -eq 0 ]]; then
    printf 'drift: none\n'
    return 0
  fi

  local current_fingerprints current_api current_frontend current_infra
  current_fingerprints=$(gates_current_fingerprint)
  IFS=$'\t' read -r current_api current_frontend current_infra <<< "$current_fingerprints"

  local repo repo_index recorded first_changed latest_valid=-1 latest_line=-1
  local -a repo_names=(api frontend infra)
  local -a current_values=("$current_api" "$current_frontend" "$current_infra")
  local drift_count=0
  for ((idx=0; idx<6; idx++)); do
    if [[ ${state[$idx]} == valid && ${source_line[$idx]} -gt $latest_line ]]; then
      latest_valid=$idx
      latest_line=${source_line[$idx]}
    fi
  done
  for repo_index in 0 1 2; do
    repo=${repo_names[$repo_index]}
    first_changed=$latest_valid
    case "$repo" in
      api) recorded=${fingerprint_api[$latest_valid]} ;;
      frontend) recorded=${fingerprint_frontend[$latest_valid]} ;;
      infra) recorded=${fingerprint_infra[$latest_valid]} ;;
    esac
    [[ $recorded == "${current_values[$repo_index]}" ]] && first_changed=-1
    if [[ $first_changed -ge 0 ]]; then
      local flagged=""
      for ((idx=first_changed; idx<6; idx++)); do
        [[ ${state[$idx]} == valid ]] || continue
        [[ -n $flagged ]] && flagged+=","
        flagged+="${gate_names[$idx]}"
      done
      printf 'drift: %s changed since %s (flagged: %s)\n' "$repo" "${gate_names[$first_changed]}" "$flagged"
      drift_count=$((drift_count + 1))
    fi
  done
  [[ $drift_count -gt 0 ]] || printf 'drift: none\n'
}

cmd_draft() {
  [[ $# -eq 4 ]] || kt_die "usage: gates.sh draft <KEY> <Gn> <decision> <artifact>"
  local key=$1 gate=$2 decision=$3 artifact=$4 path sha timestamp fingerprints
  as_conf_load
  gates_key_check "$key"
  gates_gate_index "$gate" >/dev/null || kt_die "invalid gate: $gate"
  case "$decision" in
    approve|reject|revise|failure) ;;
    *) kt_die "invalid decision: $decision" ;;
  esac
  path=$(gates_artifact_path "$key" "$artifact")
  [[ -f $path && -r $path ]] || kt_die "artifact not found: $path"
  sha=$(gates_hash_file "$path") || kt_die "could not hash artifact: $path"
  [[ $sha =~ ^[0-9a-f]{64}$ ]] || kt_die "could not hash artifact: $path"
  timestamp=$(date +'%Y-%m-%dT%H:%M:%S%:z') || kt_die "could not get timestamp"
  fingerprints=$(gates_current_fingerprint)
  local local_api local_frontend local_infra
  IFS=$'\t' read -r local_api local_frontend local_infra <<< "$fingerprints"

  printf 'gate: %s\n' "$gate"
  printf 'decision: %s\n' "$decision"
  printf 'ticket: %s\n' "$key"
  printf 'words: <paste your exact message>\n'
  printf 'timestamp: %s\n' "$timestamp"
  printf 'artifact: %s\n' "$artifact"
  printf 'artifact_sha256: %s\n' "$sha"
  printf 'fingerprint: api=%s frontend=%s infra=%s\n' "$local_api" "$local_frontend" "$local_infra"
  if [[ $decision == failure ]]; then
    printf 'condition: FC-nn\n'
    printf 'detail: <one line>\n'
  fi
}

subcmd=${1-}
case "$subcmd" in
  version) shift; cmd_version "$@" ;;
  status) shift; cmd_status "$@" ;;
  draft) shift; cmd_draft "$@" ;;
  -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
  "") kt_die "usage: gates.sh version KEY ARTIFACT, gates.sh status KEY, or gates.sh draft KEY GATE DECISION ARTIFACT" ;;
  *) kt_die "unknown subcommand: $subcmd" ;;
esac

#!/usr/bin/env bash
# Mechanical gates for ship, ship-mini, qa, and code-review runs. Every check reads run files and reports one
# MISSING line per failure, so a gate is an exit code instead of a judgement.
#
#   check.sh ac         <run> <file>...   every AC-n in brief.md is referenced
#   check.sh clean      <run> <file>...   frontmatter: done, 0 blocking, 0 open
#   check.sh review     <run> <file>...   a review is done, has no open critical
#                                         issue, declares blocking truly, and
#                                         its Verdict is Approve
#   check.sh reviewed   <run> <file>...   a review is complete: done, blocking
#                                         declared truly, and it has a Verdict
#   check.sh acceptance <run>             every AC has a PASS row
#   check.sh report     <run>             qa-report.md is complete: done, 0 open,
#                                         blocking count true, evidence files exist
#   check.sh qa         <run>             the QA verdict: no check whose latest
#                                         round is FAIL, no BLOCKING bug
#   check.sh scope      <run> <slice> <changed-files-list>
#                                         changed files stay inside the slice's
#                                         Files list in plan.md
#   check.sh shape      <run> <file> <template>
#                                         the file keeps the template's
#                                         frontmatter keys and its ## headings,
#                                         in the template's order
#   check.sh state      <run>             state.json names a known skill, a
#                                         status of running, aborted, or done,
#                                         and a phase of that skill
#   check.sh ready      <run> <phase>     state.json passes `state` and every
#                                         gate before <phase> is green, so the
#                                         phase may start; the run's skill
#                                         (state.json "skill", default ship)
#                                         picks the phase order below
set -uo pipefail

usage() { echo "usage: check.sh <ac|clean|review|reviewed|acceptance|report|qa|scope|shape|state|ready> <run-folder> [args]" >&2; exit 2; }

kind="${1:-}"
run="${2:-}"
[ -n "$kind" ] && [ -n "$run" ] || usage
[ -d "$run" ] || { echo "check.sh: no run folder: $run" >&2; exit 2; }
[ -f "$run/brief.md" ] || { echo "check.sh: no brief.md in $run" >&2; exit 2; }

failed=0
require() { printf 'MISSING %s\n' "$1"; failed=1; }
acceptance_ids() { grep -oE 'AC-[0-9]+' "$run/brief.md" | sort -u; }
report="$run/qa-report.md"

# state_field <key>: a top-level string value of state.json, or nothing.
state_field() { sed -n 's/^[[:space:]]*"'"$1"'":[[:space:]]*"\([^"]*\)".*/\1/p' "$run/state.json" 2>/dev/null | head -1; }
skill=$(state_field skill)
# Each skill's phases, in order. A run starts in preflight and ends in done.
phase_order() {
  case "${skill:-ship}" in
    ship)        echo "intake research spec plan build review qa acceptance delivery" ;;
    ship-mini)   echo "intake spec build review acceptance delivery" ;;
    qa)          echo "intake plan execute report" ;;
    code-review) echo "intake review report" ;;
    *) return 1 ;;
  esac
}

# Rows of qa-report.md's Bugs table whose status cell is BLOCKING.
# shellcheck disable=SC2016 # backticks are literal markdown
blocking_bugs() {
  awk '/^## Bugs/{f=1; next} /^## /{f=0} f' "$report" \
    | grep -cE '\|[[:space:]]*`?BLOCKING`?[[:space:]]*\|[[:space:]]*$'
}

case "$kind" in
  ac)
    shift 2
    [ "$#" -gt 0 ] || usage
    for file in "$@"; do
      if [ ! -f "$run/$file" ]; then require "$file (absent)"; continue; fi
      while read -r id; do
        grep -qE "${id}([^0-9]|\$)" "$run/$file" || require "$id in $file"
      done < <(acceptance_ids)
    done
    ;;
  clean)
    shift 2
    [ "$#" -gt 0 ] || usage
    for file in "$@"; do
      if [ ! -f "$run/$file" ]; then require "$file (absent)"; continue; fi
      grep -qE '^status: *done' "$run/$file" || require "status: done in $file"
      declared=$(awk -F': *' '/^blocking:/{print $2; exit}' "$run/$file")
      # Count BLOCKING bullets in the latest round only: a re-review appends
      # round n+1, and findings fixed since an earlier round stay on record.
      bullets=$(awk '/^## Round /{c=0} /^### BLOCKING/{f=1; next} /^#{2,3} /{f=0} f && /^- /{c++} END{print c+0}' "$run/$file")
      [ "$declared" = "0" ] || require "blocking: 0 in $file (declares $declared)"
      [ "$bullets" = "0" ] || require "no BLOCKING bullet in $file (found $bullets)"
      grep -qE '^open-questions: *0' "$run/$file" || require "open-questions: 0 in $file"
    done
    ;;
  review|reviewed)
    shift 2
    [ "$#" -gt 0 ] || usage
    for file in "$@"; do
      if [ ! -f "$run/$file" ]; then require "$file (absent)"; continue; fi
      grep -qE '^status: *done' "$run/$file" || require "status: done in $file"
      [ "$kind" = review ] && { grep -qE '^open-questions: *0' "$run/$file" || require "open-questions: 0 in $file"; }
      # Open critical issues: rows of the Critical issues table whose last
      # cell (Status) is open. Fixed and rejected rows stay on record.
      open_ids=$(awk -F'|' '
        /^## Critical issues/{f=1; next} /^## /{f=0}
        f && NF > 3 {
          id=$2; st=$(NF-1)
          gsub(/^[ \t`]+|[ \t`]+$/, "", id); gsub(/^[ \t`]+|[ \t`]+$/, "", st)
          if (id ~ /^C[0-9]+$/ && st == "open") print id
        }' "$run/$file")
      open_count=0
      [ -n "$open_ids" ] && open_count=$(printf '%s\n' "$open_ids" | wc -l | tr -d ' ')
      declared=$(awk -F': *' '/^blocking:/{print $2; exit}' "$run/$file")
      [ "$declared" = "$open_count" ] || require "blocking: $open_count in $file (declares $declared)"
      verdict=$(awk '/^## Verdict/{f=1; next} /^## /{f=0} f && NF {print; exit}' "$run/$file")
      if [ "$kind" = reviewed ]; then
        case "$verdict" in
          Approve*|"Request Changes"*|"Needs Discussion"*) ;;
          *) require "a Verdict in $file (Approve, Request Changes, or Needs Discussion)" ;;
        esac
        continue
      fi
      [ "$open_count" = "0" ] || require "no open critical issue in $file (open: $(printf '%s' "$open_ids" | tr '\n' ' '))"
      case "$verdict" in
        Approve*) ;;
        "") require "a Verdict in $file" ;;
        *) require "Verdict: Approve in $file (says: ${verdict%% —*})" ;;
      esac
    done
    ;;
  acceptance)
    [ -f "$run/acceptance.md" ] || require "acceptance.md (absent)"
    if [ -f "$run/acceptance.md" ]; then
      # Judge the Result cell (the row's last cell), never text elsewhere in
      # the row: a criterion that mentions PASS must not pass a FAIL row.
      results=$(awk -F'|' 'NF > 3 {
          ac=$2; res=$(NF-1)
          gsub(/^[ \t`]+|[ \t`]+$/, "", ac); gsub(/^[ \t`]+|[ \t`]+$/, "", res)
          if (ac ~ /^AC-[0-9]+$/ && (res == "PASS" || res == "FAIL")) print ac, res
        }' "$run/acceptance.md")
      while read -r id; do
        grep -qx "$id PASS" <<< "$results" || require "PASS for $id in acceptance.md"
        grep -qx "$id FAIL" <<< "$results" && require "no FAIL for $id in acceptance.md"
      done < <(acceptance_ids)
    fi
    ;;
  report)
    if [ ! -f "$report" ]; then
      require "qa-report.md (absent)"
    else
      grep -qE '^status: *done' "$report" || require "status: done in qa-report.md"
      grep -qE '^open-questions: *0' "$report" || require "open-questions: 0 in qa-report.md"
      declared=$(awk -F': *' '/^blocking:/{print $2; exit}' "$report")
      counted=$(blocking_bugs)
      [ "$declared" = "$counted" ] || require "blocking: $counted in qa-report.md (declares $declared)"
      # shellcheck disable=SC2016 # backticks are literal markdown
      while read -r path; do
        [ -e "$run/$path" ] || require "evidence file $path"
      done < <(grep -oE '`evidence/[^`]+`' "$report" | tr -d '`' | sort -u)
    fi
    ;;
  qa)
    [ -f "$report" ] || require "qa-report.md (absent)"
    if [ -f "$report" ]; then
      # Latest result per (AC, check) across rounds: a re-test round overrides
      # only the checks it re-ran, so an earlier round's FAIL row stops
      # counting once a later round passes the same check.
      fails=$(awk -F'|' '
        /^## Round /{inround=1; next}
        /^## /{inround=0}
        inround && NF > 4 && $2 ~ /AC-[0-9]+/ {
          ac=$2; check=$3; res=$4
          gsub(/^[ \t`]+|[ \t`]+$/, "", ac); gsub(/^[ \t]+|[ \t]+$/, "", check); gsub(/^[ \t`]+|[ \t`]+$/, "", res)
          if (res == "PASS" || res == "FAIL") latest[ac SUBSEP check]=res
        }
        END { for (k in latest) if (latest[k] == "FAIL") { split(k, p, SUBSEP); print p[1] ": " p[2] } }
      ' "$report")
      while read -r row; do
        [ -n "$row" ] && require "PASS for $row in qa-report.md (latest round is FAIL)"
      done <<< "$fails"
      n=$(blocking_bugs)
      [ "$n" = "0" ] || require "no BLOCKING bug in qa-report.md (found $n)"
    fi
    ;;
  scope)
    shift 2
    slice="${1:-}"
    changed="${2:-}"
    [ -n "$slice" ] && [ -n "$changed" ] || usage
    section=$(awk -v s="$slice" 'match($0, "^## Slice " s "([^0-9]|$)") {on=1; next} /^## / {on=0} on' "$run/plan.md")
    patterns=$(printf '%s\n' "$section" | grep -i 'files' | grep -oE '`[^`]+`' | tr -d '`')
    if [ -z "$patterns" ]; then
      require "Files list for slice $slice in plan.md"
    else
      while read -r file; do
        [ -n "$file" ] || continue
        inside=0
        while read -r pattern; do
          # shellcheck disable=SC2053 # unquoted right side is a glob on purpose
          if [[ "$file" == $pattern || "$file" == $pattern/* ]]; then inside=1; fi
        done <<< "$patterns"
        [ "$inside" -eq 1 ] || require "scope: $file outside slice $slice"
      done < "$changed"
    fi
    ;;
  shape)
    file="${3:-}" template="${4:-}"
    [ -n "$file" ] && [ -n "$template" ] || usage
    [ -f "$template" ] || { echo "check.sh: no template $template" >&2; exit 2; }
    if [ ! -f "$run/$file" ]; then
      require "$file (absent)"
    else
      # Frontmatter keys: the template's first --- block.
      front=$(awk 'NR==1 && !/^---$/{exit} NR>1 && /^---$/{exit} {print}' "$run/$file")
      while read -r key; do
        [ -n "$key" ] || continue
        grep -qE "^$key:" <<< "$front" || require "$key: in $file's frontmatter"
      done < <(awk 'NR==1 && !/^---$/{exit} NR>1 && /^---$/{exit} NR>1 {sub(/:.*/, ""); print}' "$template")
      # Headings: each of the template's ## headings, after the one before it.
      at=0
      while read -r heading; do
        [ -n "$heading" ] || continue
        line=$(awk -v h="$heading" -v from="$at" 'NR > from && $0 == h {print NR; exit}' "$run/$file")
        if [ -z "$line" ]; then
          if grep -qxF "$heading" "$run/$file"; then require "'$heading' in $file, in the template's order"
          else require "'$heading' in $file"; fi
        else
          at=$line
        fi
      done < <(grep -E '^## ' "$template")
    fi
    ;;
  state)
    if [ ! -f "$run/state.json" ]; then
      require "state.json (absent)"
    else
      for key in request status phase; do
        grep -qE "^[[:space:]]*\"$key\":" "$run/state.json" || require "\"$key\" in state.json"
      done
      grep -qF "<the user's request, verbatim>" "$run/state.json" && require "the request in state.json (still the placeholder)"
      status=$(state_field status)
      case "$status" in
        running|aborted|done) ;;
        *) require "status running, aborted, or done in state.json (says: ${status:-nothing})" ;;
      esac
      if ! order=$(phase_order); then
        require "a known skill in state.json (says: $skill)"
      else
        phase=$(state_field phase)
        case " preflight $order done " in
          *" ${phase:-?} "*) ;;
          *) require "a ${skill:-ship} phase in state.json (says: ${phase:-nothing}; phases: preflight $order done)" ;;
        esac
      fi
    fi
    ;;
  ready)
    phase="${3:-}"
    [ -n "$phase" ] || usage
    order=$(phase_order) || { echo "check.sh: no phase order for skill ${skill}" >&2; exit 2; }
    case " $order " in *" $phase "*) ;; *) echo "check.sh: ${skill:-ship} has no phase $phase (phases: $order)" >&2; exit 2 ;; esac

    # sub <check args...>: run one gate and keep only its MISSING lines.
    sub() {
      local result
      result=$("$0" "$1" "$run" "${@:2}" 2>&1) && return
      printf '%s\n' "$result" | grep '^MISSING' || printf 'MISSING %s\n' "$result"
      failed=1
    }
    slices_done() {
      local total done_count
      total=$(grep -cE '^- Status:' "$run/plan.md" 2>/dev/null)
      done_count=$(grep -cE '^- Status:[[:space:]]*`?done`?[[:space:]]*$' "$run/plan.md" 2>/dev/null)
      if [ "${total:-0}" -eq 0 ]; then require "slices with a Status line in plan.md"
      elif [ "$total" != "$done_count" ]; then require "every slice done in plan.md ($done_count of $total)"; fi
    }
    here=$(cd "$(dirname "$0")/../.." && pwd)
    template_for() {   # the template a run file of this skill starts from
      case "${skill:-ship}:$1" in
        ship-mini:spec.md|ship-mini:acceptance.md|ship-mini:handoff.md) echo "$here/ship-mini/templates/$1" ;;
        qa:brief.md|code-review:brief.md) echo "$here/$skill/templates/$1" ;;
        *:test-plan.md|*:qa-report.md) echo "$here/qa/templates/$1" ;;
        *:review-primary.md|*:review-cross.md) echo "$here/code-review/templates/review.md" ;;
        *) echo "$here/ship/templates/$1" ;;
      esac
    }
    shaped() { local f; for f in "$@"; do [ -f "$run/$f" ] && sub shape "$f" "$(template_for "$f")"; done; }
    leave() {   # the gate that closes phase $1 for this skill
      case "${skill:-ship}:$1" in
        *:intake)        grep -qE '^status: *done' "$run/brief.md" || require "status: done in brief.md (the user's go)"
                         [ -n "$(acceptance_ids)" ] || require "AC ids in brief.md"
                         shaped brief.md ;;
        ship:research)   sub ac research.md; shaped research.md ;;
        ship:spec)       sub ac spec.md test-plan.md; sub clean spec.md test-plan.md; shaped spec.md test-plan.md ;;
        ship:plan)       sub ac plan.md; shaped plan.md ;;
        ship-mini:spec)  sub ac spec.md plan.md; sub clean spec.md; shaped spec.md plan.md ;;
        *:build)         slices_done ;;
        code-review:review) sub reviewed review-primary.md review-cross.md; shaped review-primary.md review-cross.md ;;
        *:review)        sub review review-primary.md review-cross.md; shaped review-primary.md review-cross.md ;;
        ship:qa)         sub report; sub qa; shaped qa-report.md ;;
        qa:plan)         sub ac test-plan.md; sub clean test-plan.md; shaped test-plan.md ;;
        qa:execute)      sub ac qa-report.md; sub report; shaped qa-report.md ;;
        *:acceptance)    sub acceptance; shaped acceptance.md ;;
      esac
    }
    sub state
    for p in $order; do
      [ "$p" = "$phase" ] && break
      leave "$p"
    done
    ;;
  *) usage ;;
esac

if [ "$failed" -eq 0 ]; then
  printf 'CHECK_OK %s\n' "$kind"
  exit 0
fi
exit 1

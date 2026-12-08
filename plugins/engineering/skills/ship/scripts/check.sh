#!/usr/bin/env bash
# Mechanical gates for a ship run. Every check reads run files and reports one
# MISSING line per failure, so a gate is an exit code instead of a judgement.
#
#   check.sh ac         <run> <file>...   every AC-n in brief.md is referenced
#   check.sh clean      <run> <file>...   frontmatter: done, 0 blocking, 0 open
#   check.sh review     <run> <file>...   a review is done, has no open critical
#                                         issue, declares blocking truly, and
#                                         its Verdict is Approve
#   check.sh acceptance <run>             every AC has a PASS row
#   check.sh qa         <run>             no check whose latest round is FAIL, no open BLOCKING bug
#   check.sh scope      <run> <slice> <changed-files-list>
#                                         changed files stay inside the slice's
#                                         Files list in plan.md
#   check.sh ready      <run> <phase>     every gate before <phase> is green, so
#                                         the phase may start; the run's skill
#                                         (state.json "skill", default ship)
#                                         picks the phase order below
set -uo pipefail

usage() { echo "usage: check.sh <ac|clean|review|acceptance|qa|scope|ready> <run-folder> [args]" >&2; exit 2; }

kind="${1:-}"
run="${2:-}"
[ -n "$kind" ] && [ -n "$run" ] || usage
[ -d "$run" ] || { echo "check.sh: no run folder: $run" >&2; exit 2; }
[ -f "$run/brief.md" ] || { echo "check.sh: no brief.md in $run" >&2; exit 2; }

failed=0
require() { printf 'MISSING %s\n' "$1"; failed=1; }
acceptance_ids() { grep -oE 'AC-[0-9]+' "$run/brief.md" | sort -u; }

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
  review)
    shift 2
    [ "$#" -gt 0 ] || usage
    for file in "$@"; do
      if [ ! -f "$run/$file" ]; then require "$file (absent)"; continue; fi
      grep -qE '^status: *done' "$run/$file" || require "status: done in $file"
      grep -qE '^open-questions: *0' "$run/$file" || require "open-questions: 0 in $file"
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
      [ "$open_count" = "0" ] || require "no open critical issue in $file (open: $(printf '%s' "$open_ids" | tr '\n' ' '))"
      verdict=$(awk '/^## Verdict/{f=1; next} /^## /{f=0} f && NF {print; exit}' "$run/$file")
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
  qa)
    [ -f "$run/qa-report.md" ] || require "qa-report.md (absent)"
    if [ -f "$run/qa-report.md" ]; then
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
      ' "$run/qa-report.md")
      while read -r row; do
        [ -n "$row" ] && require "PASS for $row in qa-report.md (latest round is FAIL)"
      done <<< "$fails"
      grep -qE '\|[[:space:]]*`?BLOCKING`?[[:space:]]*\|' "$run/qa-report.md" && require "no open BLOCKING bug in qa-report.md"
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
  ready)
    phase="${3:-}"
    [ -n "$phase" ] || usage
    skill=$(sed -n 's/^[[:space:]]*"skill":[[:space:]]*"\([^"]*\)".*/\1/p' "$run/state.json" 2>/dev/null | head -1)
    # Each phase, in order, with the gate that must be green to leave it.
    case "${skill:-ship}" in
      ship)
        order="intake research spec plan build review qa acceptance delivery" ;;
      ship-mini)
        order="intake spec build review acceptance delivery" ;;
      *) echo "check.sh: no phase order for skill ${skill}" >&2; exit 2 ;;
    esac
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
    leave() {   # the gate that closes phase $1 for this skill
      case "${skill:-ship}:$1" in
        *:intake)        grep -qE '^status: *done' "$run/brief.md" || require "status: done in brief.md (the user's go)"
                         [ -n "$(acceptance_ids)" ] || require "AC ids in brief.md" ;;
        ship:research)   sub ac research.md ;;
        ship:spec)       sub ac spec.md test-plan.md; sub clean spec.md test-plan.md ;;
        ship:plan)       sub ac plan.md ;;
        ship-mini:spec)  sub ac spec.md plan.md; sub clean spec.md ;;
        *:build)         slices_done ;;
        *:review)        sub review review-primary.md review-cross.md ;;
        ship:qa)         sub qa ;;
        *:acceptance)    sub acceptance ;;
      esac
    }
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

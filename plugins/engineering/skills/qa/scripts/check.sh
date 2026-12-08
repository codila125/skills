#!/usr/bin/env bash
# Mechanical gates for a qa run. Every check reads run files and reports one
# MISSING line per failure, so a gate is an exit code instead of a judgement.
#
#   check.sh ac     <run> <file>...   every AC-n in brief.md is referenced
#   check.sh clean  <run> <file>...   frontmatter: done, 0 blocking, 0 open
#   check.sh report <run>             qa-report.md is complete: done, 0 open,
#                                     blocking count true, evidence files exist
#   check.sh qa     <run>             the verdict: no check whose latest result
#                                     is FAIL, no BLOCKING bug
#   check.sh ready  <run> <phase>     every gate before <phase> is green, so the
#                                     phase may start (intake plan execute report)
set -uo pipefail

usage() { echo "usage: check.sh <ac|clean|report|qa|ready> <run-folder> [args]" >&2; exit 2; }

kind="${1:-}"
run="${2:-}"
[ -n "$kind" ] && [ -n "$run" ] || usage
[ -d "$run" ] || { echo "check.sh: no run folder: $run" >&2; exit 2; }
[ -f "$run/brief.md" ] || { echo "check.sh: no brief.md in $run" >&2; exit 2; }

failed=0
require() { printf 'MISSING %s\n' "$1"; failed=1; }
acceptance_ids() { grep -oE 'AC-[0-9]+' "$run/brief.md" | sort -u; }
report="$run/qa-report.md"

# Rows of the Bugs table whose status cell is BLOCKING.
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
      grep -qE '^blocking: *0' "$run/$file" || require "blocking: 0 in $file"
      grep -qE '^open-questions: *0' "$run/$file" || require "open-questions: 0 in $file"
    done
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
    [ -f "$report" ] || { require "qa-report.md (absent)"; }
    if [ -f "$report" ]; then
      # Latest result per (AC, check) across all rounds: a re-test round
      # overrides only the checks it re-ran.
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
        [ -n "$row" ] && require "PASS for $row (latest round is FAIL)"
      done <<< "$fails"
      n=$(blocking_bugs)
      [ "$n" = "0" ] || require "no BLOCKING bug in qa-report.md (found $n)"
    fi
    ;;
  ready)
    phase="${3:-}"
    order="intake plan execute report"
    case " $order " in *" ${phase} "*) ;; *) echo "check.sh: qa has no phase ${phase} (phases: $order)" >&2; exit 2 ;; esac
    # sub <check args...>: run one gate and keep only its MISSING lines.
    sub() {
      local result
      result=$("$0" "$1" "$run" "${@:2}" 2>&1) && return
      printf '%s\n' "$result" | grep '^MISSING' || printf 'MISSING %s\n' "$result"
      failed=1
    }
    for p in $order; do
      [ "$p" = "$phase" ] && break
      case "$p" in
        intake)  grep -qE '^status: *done' "$run/brief.md" || require "status: done in brief.md (the user's go)"
                 [ -n "$(acceptance_ids)" ] || require "AC ids in brief.md" ;;
        plan)    sub ac test-plan.md; sub clean test-plan.md ;;
        execute) sub ac qa-report.md; sub report ;;
      esac
    done
    ;;
  *) usage ;;
esac

if [ "$failed" -eq 0 ]; then
  printf 'CHECK_OK %s\n' "$kind"
  exit 0
fi
exit 1

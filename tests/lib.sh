#!/usr/bin/env bash
# Shared helpers for script tests. Bash 3.2 compatible: no associative
# arrays, no mapfile, no ${var,,}.
#
# Each test file sources this, calls `check` per assertion, and ends with
# `finish`. tests/run.sh runs every tests/*/test-*.sh under $BASH_BIN.

set -u
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck disable=SC2034 # read by the test files that source this one
SKILLS="$REPO/plugins/engineering/skills"
passed=0
failed=0
out=""
code=0

# A fresh, empty folder per call, removed when the test file exits.
_tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/skills-test.XXXXXX")
trap 'rm -rf "$_tmp_root"' EXIT
fixture() {
  local dir
  dir=$(mktemp -d "$_tmp_root/run.XXXXXX")
  mkdir -p "$dir/evidence"
  printf '%s\n' "$dir"
}

# run <seconds> <command...>: capture stdout+stderr in $out and the exit
# status in $code; a command still running after <seconds> is killed and
# reported as code 124, so a hang fails the test instead of the CI job.
run() {
  local secs="$1"; shift
  local log="$_tmp_root/out.$$"
  # Pass this function's stdin on explicitly: a background job otherwise
  # gets /dev/null, which would hide every stdin-related bug.
  "$@" < /dev/fd/0 > "$log" 2>&1 &
  local pid=$!
  local waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge $((secs * 10)) ]; then
      kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
      out="(timed out after ${secs}s)"; code=124; return
    fi
    sleep 0.1; waited=$((waited + 1))
  done
  wait "$pid"; code=$?
  out=$(cat "$log")
}

# check <description> <expected exit> [<regex the output must match>]
check() {
  local desc="$1" want="$2" pattern="${3:-}"
  if [ "$code" != "$want" ]; then
    printf 'FAIL %s\n     exit %s, wanted %s\n%s\n' "$desc" "$code" "$want" "$(printf '%s\n' "$out" | sed 's/^/     | /')"
    failed=$((failed + 1)); return
  fi
  if [ -n "$pattern" ] && ! printf '%s\n' "$out" | grep -qE -- "$pattern"; then
    printf 'FAIL %s\n     output lacks /%s/\n%s\n' "$desc" "$pattern" "$(printf '%s\n' "$out" | sed 's/^/     | /')"
    failed=$((failed + 1)); return
  fi
  printf 'ok   %s\n' "$desc"
  passed=$((passed + 1))
}

finish() {
  printf -- '-- %s: %s passed, %s failed\n' "$(basename "$0")" "$passed" "$failed"
  [ "$failed" -eq 0 ]
}

# skeleton <template>: the template's ## headings, to append to a hand-made
# fixture so it passes check.sh shape and the test stays about its own gate.
skeleton() { printf '\n'; grep -E '^## ' "$SKILLS/$1"; }

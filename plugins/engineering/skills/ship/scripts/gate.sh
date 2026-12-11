#!/usr/bin/env bash
# Run a repo's gate commands one at a time, recording each exit code in a log.
#
#   gate.sh <label> <log> "<command>" ["<command>"...]
#
# Each command gets its own `GATE_EXIT <command> = <code>` line, so a fix
# prompt can name the command that failed. The run ends with
# `GATE_DONE <label> = <status>`, printed and appended to the log: it is the
# only line the orchestrator reads.
#
# Commands read stdin from /dev/null, so one that prompts ("Ok to proceed?",
# a watch mode) gets EOF instead of waiting on the terminal. Each command may run
# GATE_TIMEOUT seconds (default 1200; 0 turns the limit off); past that its
# whole process group is stopped and it exits 124.
set -uo pipefail

label="${1:?usage: gate.sh <label> <log> \"<command>\"...}"
log="${2:?usage: gate.sh <label> <log> \"<command>\"...}"
shift 2
[ "$#" -gt 0 ] || { echo "gate.sh needs at least one command" >&2; exit 2; }
limit="${GATE_TIMEOUT:-1200}"
case "$limit" in ''|*[!0-9]*) echo "gate.sh: GATE_TIMEOUT must be whole seconds" >&2; exit 2 ;; esac

mkdir -p "$(dirname "$log")"
: > "$log"

# run_one <command>: sets $code, and $timed_out to 1 when the limit hit.
run_one() {
  timed_out=0
  if [ "$limit" -eq 0 ]; then
    bash -c "$1" < /dev/null >> "$log" 2>&1
    code=$?
    return
  fi
  set -m   # the command gets its own process group, so a stop reaches its children
  bash -c "$1" < /dev/null >> "$log" 2>&1 &
  local pid=$!
  set +m
  local waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge "$limit" ]; then
      disown "$pid" 2>/dev/null   # no "Terminated" job notice in the terminal
      kill -TERM -- "-$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
      sleep 1
      kill -KILL -- "-$pid" 2>/dev/null
      code=124
      timed_out=1
      return
    fi
    sleep 1
    waited=$((waited + 1))
  done
  wait "$pid"
  code=$?
}

status=0
for command in "$@"; do
  printf '=== %s\n' "$command" >> "$log"
  run_one "$command"
  if [ "$timed_out" -eq 1 ]; then
    printf 'GATE_EXIT %s = %s (timed out after %ss)\n' "$command" "$code" "$limit" >> "$log"
  else
    printf 'GATE_EXIT %s = %s\n' "$command" "$code" >> "$log"
  fi
  [ "$code" -ne 0 ] && status="$code"
done

printf 'GATE_DONE %s = %s\n' "$label" "$status" | tee -a "$log"
exit "$status"

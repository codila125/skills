#!/usr/bin/env bash
# check.sh state: state.json names a known skill, status, and phase; ready refuses a bad one.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"
run_dir=$(fixture)
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n| AC-1 | a |\n' > "$run_dir/brief.md"

state() {   # state <skill> <status> <phase>
  printf '{\n  "request": "r",\n  "skill": "%s",\n  "status": "%s",\n  "phase": "%s"\n}\n' "$1" "$2" "$3" > "$run_dir/state.json"
}

run 5 "$check_sh" state "$run_dir"
check "a run needs state.json" 1 'state.json \(absent\)'

for skill in ship ship-mini qa code-review; do
  state "$skill" running preflight
  run 5 "$check_sh" state "$run_dir"
  check "$skill: preflight is a valid start" 0 'CHECK_OK state'
  state "$skill" "done" "done"
  run 5 "$check_sh" state "$run_dir"
  check "$skill: done is a valid end" 0 'CHECK_OK state'
done

state ship running review
run 5 "$check_sh" state "$run_dir"
check "ship: review is a ship phase" 0 'CHECK_OK state'
state ship-mini running qa
run 5 "$check_sh" state "$run_dir"
check "ship-mini: qa is not a ship-mini phase" 1 'a ship-mini phase in state.json \(says: qa'
state ship running reviewing
run 5 "$check_sh" state "$run_dir"
check "a misspelled phase fails" 1 'says: reviewing'
state ship paused build
run 5 "$check_sh" state "$run_dir"
check "an unknown status fails" 1 'status running, aborted, or done in state.json \(says: paused\)'
state shipit running build
run 5 "$check_sh" state "$run_dir"
check "an unknown skill fails" 1 'a known skill in state.json \(says: shipit\)'

printf '{\n  "skill": "ship"\n}\n' > "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "missing keys are each named" 1 '"phase" in state.json'
check "… request too" 1 '"request" in state.json'

state ship paused intake
run 5 "$check_sh" ready "$run_dir" research
check "ready refuses a broken state.json" 1 'status running, aborted, or done'

sed -i.bak 's/"request": "r"/"request": "<the user'"'"'s request, verbatim>"/' "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "an unfilled request placeholder fails" 1 'still the placeholder'

# state.json fields were read from the first "key": line anywhere, so a nested
# status counted as the run's, and compact JSON or "key" : read as missing.
printf '{\n  "request": "r",\n  "skill": "ship",\n  "slices": {\n    "1": {\n      "status": "done"\n    }\n  },\n  "status": "paused",\n  "phase": "build"\n}\n' > "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "a nested status written first is not the run's status" 1 'says: paused'
printf '{"request": "r", "skill": "ship", "status": "running", "phase": "build"}\n' > "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "compact one-line JSON is read" 0 'CHECK_OK state'
printf '{\n  "request" : "r",\n  "skill" : "ship",\n  "status" : "running",\n  "phase" : "build"\n}\n' > "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "a space before the colon is read" 0 'CHECK_OK state'
printf '{\n  "request": "r",\n  "status": "running",\n  "phase": "build",\n' > "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "broken JSON is named" 1 'valid JSON in state.json'

# Without python3, only top-level keys at two-space indentation count.
nopy="$(fixture)/bin"
mkdir -p "$nopy"
for t in env bash awk sed grep head sort tr wc dirname cat; do
  p=$(command -v "$t") && ln -sf "$p" "$nopy/$t"
done
ln -sf "$BASH" "$nopy/bash"
printf '{\n  "request": "r",\n  "skill": "ship",\n  "slices": {\n    "1": {\n      "status": "done"\n    }\n  },\n  "status": "paused",\n  "phase": "build"\n}\n' > "$run_dir/state.json"
run 5 env PATH="$nopy" "$nopy/bash" "$check_sh" state "$run_dir"
check "no python3: a nested status is not the run's status" 1 'says: paused'
printf '{\n  "request" : "r",\n  "skill" : "ship",\n  "status" : "running",\n  "phase" : "build"\n}\n' > "$run_dir/state.json"
run 5 env PATH="$nopy" "$nopy/bash" "$check_sh" state "$run_dir"
check "no python3: a space before the colon is read" 0 'CHECK_OK state'
finish

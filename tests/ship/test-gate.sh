#!/usr/bin/env bash
# ship/scripts/gate.sh.
. "$(dirname "$0")/../lib.sh"
gate="$SKILLS/ship/scripts/gate.sh"
run_dir=$(fixture)

run 10 "$gate" green "$run_dir/g.log" 'true' 'echo hi'
check "all commands pass: GATE_DONE = 0" 0 '^GATE_DONE green = 0$'

run 10 "$gate" red "$run_dir/r.log" 'true' 'exit 3' 'true'
check "a failing command makes the gate red with its code" 3 '^GATE_DONE red = 3$'
run 5 grep -c '^GATE_EXIT' "$run_dir/r.log"
check "every command gets its own GATE_EXIT line" 0 '^3$'

finish

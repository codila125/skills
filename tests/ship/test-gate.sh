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


# Bug 3: commands inherited the terminal's stdin and could wait on a prompt.
run 10 "$gate" prompt "$run_dir/p.log" 'read -r answer; echo "got [$answer]"' < <(sleep 30)
check "a command that reads stdin gets EOF instead of hanging" 0 '^GATE_DONE prompt = 0$'

# Bug 4: GATE_DONE went to stdout only, never to the log.
run 5 tail -1 "$run_dir/g.log"
check "the log ends with the GATE_DONE line" 0 '^GATE_DONE green = 0$'

# Per-command timeout, so a hung test fails with its name.
GATE_TIMEOUT=1 run 10 "$gate" slow "$run_dir/s.log" 'sleep 20' 'true'
check "GATE_TIMEOUT stops a hung command with code 124" 124 '^GATE_DONE slow = 124$'
run 5 grep 'GATE_EXIT' "$run_dir/s.log"
check "the timed-out command is named in the log" 0 'GATE_EXIT sleep 20 = 124 \(timed out after 1s\)'

GATE_TIMEOUT=0 run 10 "$gate" nolimit "$run_dir/n.log" 'true'
check "GATE_TIMEOUT=0 runs with no limit" 0 '^GATE_DONE nolimit = 0$'
GATE_TIMEOUT=soon run 10 "$gate" bad "$run_dir/b.log" 'true'
check "a non-numeric GATE_TIMEOUT is a usage error" 2 'GATE_TIMEOUT must be whole seconds'
run 10 "$gate" none "$run_dir/x.log"
check "no command is a usage error" 2 'needs at least one command'

finish

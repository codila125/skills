#!/usr/bin/env bash
# qa runs: the ready order and run folders, through ship's scripts.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"

run_dir=$(fixture)
printf '{\n  "request": "r",\n  "skill": "qa",\n  "status": "running",\n  "phase": "intake"\n}\n' > "$run_dir/state.json"
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n| AC-1 | a |\n' > "$run_dir/brief.md"
skeleton qa/templates/brief.md >> "$run_dir/brief.md"
run 5 "$check_sh" ready "$run_dir" execute
check "execute waits for the test plan" 1 'test-plan.md \(absent\)'
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\nAC-1 check\n' > "$run_dir/test-plan.md"
skeleton qa/templates/test-plan.md >> "$run_dir/test-plan.md"
run 5 "$check_sh" ready "$run_dir" execute
check "execute is ready after the plan gate" 0 'CHECK_OK ready'
run 5 "$check_sh" ready "$run_dir" report
check "report waits for a complete qa-report" 1 'qa-report.md \(absent\)'
touch "$run_dir/evidence/a.png"
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n## Round 1\n| AC | Check | Result | Evidence | Bug |\n| AC-1 | login | PASS | `evidence/a.png` | none |\n' > "$run_dir/qa-report.md"
skeleton qa/templates/qa-report.md >> "$run_dir/qa-report.md"
run 5 "$check_sh" ready "$run_dir" report
check "report is ready on a complete qa-report" 0 'CHECK_OK ready'
sed -i.bak 's/"phase": "intake"/"phase": "build"/' "$run_dir/state.json"
run 5 "$check_sh" state "$run_dir"
check "state: a phase from another skill is rejected" 1 'MISSING a qa phase in state.json \(says: build'
sed -i.bak 's/"phase": "build"/"phase": "intake"/' "$run_dir/state.json"
run 5 "$check_sh" ready "$run_dir" build
check "qa has no build phase" 2 'no phase build'

repo=$(fixture)
git -C "$repo" init -q && cd "$repo" || exit 1
T="$SKILLS/qa/templates"
run 5 "$SKILLS/ship/scripts/run-folder.sh" new .qa checkout "QA the checkout" "$T/state.json" "$T/brief.md" "$SKILLS/ship/templates/log.md"
check "run-folder: creates a .qa run" 0 '/.qa/checkout$'
run 5 "$SKILLS/ship/scripts/run-folder.sh" list .qa qa
check "run-folder: lists it as a running qa run" 0 'checkout	running	preflight	QA the checkout'

finish

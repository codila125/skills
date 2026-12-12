#!/usr/bin/env bash
# QA gates in ship/scripts/check.sh, on a qa run.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"

new_report() {
  run_dir=$(fixture)
  printf '| AC-1 | a |\n' > "$run_dir/brief.md"
  touch "$run_dir/evidence/a.png"
  cat > "$run_dir/qa-report.md" <<R
---
status: done
blocking: $1
open-questions: 0
---
## Round 1

| AC | Check | Result | Evidence |
|----|-------|--------|----------|
| AC-1 | login | $2 | \`evidence/a.png\` |

## Bugs

| Id | Severity | Steps | Expected | Actual | Evidence | Status |
|----|----------|-------|----------|--------|----------|--------|
| B-1 | high | x | y | z | \`evidence/a.png\` | $3 |
R
}

new_report 1 FAIL BLOCKING
run 5 "$check_sh" report "$run_dir"
check "report: complete, blocking count matches" 0 'CHECK_OK report'
run 5 "$check_sh" qa "$run_dir"
check "qa: FAIL and BLOCKING give NO-SHIP" 1 'no BLOCKING bug'
check "qa: … naming the failed check" 1 'MISSING PASS for AC-1: login in qa-report.md \(latest round is FAIL\)'

new_report 0 FAIL BLOCKING
run 5 "$check_sh" report "$run_dir"
check "report: a wrong blocking count is caught" 1 'blocking: 1 in qa-report.md \(declares 0\)'

new_report 0 PASS open
rm "$run_dir/evidence/a.png"
run 5 "$check_sh" report "$run_dir"
check "report: a missing evidence file is caught" 1 'evidence file evidence/a.png'

new_report 0 FAIL fixed
printf '\n## Round 2\n\n| AC | Check | Result | Evidence |\n|--|--|--|--|\n| AC-1 | login | PASS | `evidence/a.png` |\n' >> "$run_dir/qa-report.md"
run 5 "$check_sh" qa "$run_dir"
check "qa: re-test PASS overrides round 1 FAIL" 0 'CHECK_OK qa'

finish

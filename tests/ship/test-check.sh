#!/usr/bin/env bash
# Gates in ship/scripts/check.sh.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"

run_dir=$(fixture)
printf '| AC-1 | a |\n| AC-2 | b |\n' > "$run_dir/brief.md"

printf 'covers AC-1 and AC-2\n' > "$run_dir/spec.md"
run 5 "$check_sh" ac "$run_dir" spec.md
check "ac: every AC referenced" 0 'CHECK_OK ac'

printf 'covers AC-1 and AC-20\n' > "$run_dir/spec.md"
run 5 "$check_sh" ac "$run_dir" spec.md
check "ac: AC-20 does not count as AC-2" 1 'MISSING AC-2 in spec.md'

cat > "$run_dir/qa-report.md" <<'R'
## Round 1

| AC | Check | Result | Evidence |
|----|-------|--------|----------|
| AC-1 | login | FAIL | `evidence/a.png` |

## Bugs

| Id | Severity | Steps | Expected | Actual | Evidence | Status |
|----|----------|-------|----------|--------|----------|--------|
| B-1 | high | x | y | z | `evidence/a.png` | `BLOCKING` |
R
run 5 "$check_sh" qa "$run_dir"
check "qa: a failed check and an open bug are red" 1 'latest round is FAIL'

sed -i.bak 's/`BLOCKING`/`fixed`/' "$run_dir/qa-report.md"
printf '\n## Round 2\n\n| AC | Check | Result | Evidence |\n|--|--|--|--|\n| AC-1 | login | PASS | `evidence/b.png` |\n' >> "$run_dir/qa-report.md"
run 5 "$check_sh" qa "$run_dir"
check "qa: a later round's PASS overrides round 1's FAIL" 0 'CHECK_OK qa'

finish

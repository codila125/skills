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


# Bug 1: clean counted BLOCKING bullets from every review round.
review() {
  cat > "$run_dir/review-primary.md" <<R
---
status: done
blocking: 0
open-questions: 0
---
## Round 1

### BLOCKING

$1

### NOTE

## Security pass

| Area | Finding |
|------|---------|

## Round 2

### BLOCKING

$2

### NOTE

- fixed in abc123
R
}
review '- `a.ts:3` — null deref — guard it — breaks AC-1' ''
run 5 "$check_sh" clean "$run_dir" review-primary.md
check "clean: a finding fixed in round 2 no longer blocks" 0 'CHECK_OK clean'

review '' '- `a.ts:9` — still broken — fix — breaks AC-1'
run 5 "$check_sh" clean "$run_dir" review-primary.md
check "clean: a finding open in the latest round still blocks" 1 'found 1'

printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n### BLOCKING\n\n- `x` — y\n' > "$run_dir/spec.md"
run 5 "$check_sh" clean "$run_dir" spec.md
check "clean: a file without rounds counts its BLOCKING section" 1 'found 1'

# Bug 5: acceptance accepted a row with PASS anywhere in it.
printf '| AC-1 | user sees PASS badge | `evidence/a` | FAIL |\n| AC-2 | b | `evidence/b` | PASS |\n' > "$run_dir/acceptance.md"
run 5 "$check_sh" acceptance "$run_dir"
check "acceptance: PASS in the criterion text does not pass a FAIL row" 1 'PASS for AC-1'

printf '| AC-1 | a | `evidence/a` | PASS |\n| AC-2 | b | `evidence/b` | PASS |\n\n## Fails routed back\n\n| AC | Owning phase | Round |\n|--|--|--|\n| AC-1 | build | 1 |\n' > "$run_dir/acceptance.md"
run 5 "$check_sh" acceptance "$run_dir"
check "acceptance: every AC with a PASS result is green" 0 'CHECK_OK acceptance'

printf '| AC-1 | a | `evidence/a` | PASS |\n| AC-1 | a again | `evidence/c` | FAIL |\n| AC-2 | b | `evidence/b` | PASS |\n' > "$run_dir/acceptance.md"
run 5 "$check_sh" acceptance "$run_dir"
check "acceptance: an AC with any FAIL row is red" 1 'no FAIL for AC-1'

finish

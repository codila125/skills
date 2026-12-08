#!/usr/bin/env bash
# check.sh review: the gate on review-primary.md / review-cross.md.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"
run_dir=$(fixture)
printf '| AC-1 | a |\n' > "$run_dir/brief.md"

# review <blocking> <C1 status> <verdict line> [open-questions]
review() {
  cat > "$run_dir/review-cross.md" <<R
---
status: done
blocking: $1
open-questions: ${4:-0}
---
# Code review: Correctness and Security

## Summary

Adds rate limiting.

## Critical issues

| # | File | Line | Issue and fix expected | Severity | Dimension | Basis | AC | Round | Status |
|---|------|------|------------------------|----------|-----------|-------|----|-------|--------|
| C1 | \`api.ts\` | 42 | limit never resets | 🔴 Critical | Correctness | after 60s a client stays blocked | AC-1 | 1 | $2 |
| C2 | \`api.ts\` | 50 | key from header | 🟠 High | Security | spoofed X-Forwarded-For bypasses it | none | 1 | rejected |

## Suggestions

| # | File | Line | Suggestion | Category |
|---|------|------|------------|----------|
| S1 | \`api.ts\` | 10 | name the constant | Maintainability |

## What looks good

- small, well-tested change

## Verdict

$3
R
}

review 1 open 'Request Changes — C1 breaks AC-1'
run 5 "$check_sh" review "$run_dir" review-cross.md
check "an open critical issue blocks" 1 'no open critical issue in review-cross.md \(open: C1\)'
check "… and so does a verdict other than Approve" 1 'Verdict: Approve in review-cross.md \(says: Request Changes\)'

review 1 fixed 'Approve — C1 fixed in round 2'
run 5 "$check_sh" review "$run_dir" review-cross.md
check "a declared count that disagrees with the table is caught" 1 'blocking: 0 in review-cross.md \(declares 1\)'

review 0 fixed 'Approve — C1 fixed in round 2'
run 5 "$check_sh" review "$run_dir" review-cross.md
check "fixed and rejected issues with an Approve verdict pass" 0 'CHECK_OK review'

review 0 fixed 'Needs Discussion — retention window is a product call' 1
run 5 "$check_sh" review "$run_dir" review-cross.md
check "Needs Discussion holds the gate via open-questions" 1 'open-questions: 0 in review-cross.md'

review 0 fixed ''
run 5 "$check_sh" review "$run_dir" review-cross.md
check "a missing verdict is caught" 1 'a Verdict in review-cross.md'

run 5 "$check_sh" review "$run_dir" review-primary.md
check "a missing review file is caught" 1 'review-primary.md \(absent\)'

finish

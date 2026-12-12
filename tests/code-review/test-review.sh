#!/usr/bin/env bash
# code-review runs: the reviewed gate, the ready order, and run folders, through ship's scripts.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"

run_dir=$(fixture)
printf '{\n  "request": "r",\n  "skill": "code-review",\n  "status": "running",\n  "phase": "intake"\n}\n' > "$run_dir/state.json"
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n| AC-1 | a |\n' > "$run_dir/brief.md"
skeleton code-review/templates/brief.md >> "$run_dir/brief.md"

# review <file> <blocking> <C1 status> <verdict line>
review() {
  cat > "$run_dir/$1" <<R
---
status: done
blocking: $2
open-questions: 0
---
## Critical issues

| # | File | Line | Issue and fix expected | Severity | Dimension | Basis | AC | Round | Status |
|---|------|------|------------------------|----------|-----------|-------|----|-------|--------|
| C1 | \`api.ts\` | 42 | limit never resets | 🔴 Critical | Correctness | a client stays blocked | AC-1 | 1 | $3 |

## Verdict

$4
R
  skeleton code-review/templates/review.md >> "$run_dir/$1"
}

run 5 "$check_sh" ready "$run_dir" report
check "report waits for both reviews" 1 'review-primary.md \(absent\)'

review review-cross.md 1 open 'Request Changes — C1 breaks AC-1'
review review-primary.md 0 fixed 'Approve — nothing blocking'
run 5 "$check_sh" reviewed "$run_dir" review-primary.md review-cross.md
check "reviewed: a complete Request Changes review passes" 0 'CHECK_OK reviewed'
run 5 "$check_sh" ready "$run_dir" report
check "report is ready once both reviews are complete" 0 'CHECK_OK ready'
run 5 "$check_sh" review "$run_dir" review-primary.md review-cross.md
check "review: the verdict is red on an open critical issue" 1 'no open critical issue in review-cross.md \(open: C1\)'

review review-cross.md 0 open 'Request Changes — C1 breaks AC-1'
run 5 "$check_sh" reviewed "$run_dir" review-cross.md
check "reviewed: a false blocking count is caught" 1 'blocking: 1 in review-cross.md \(declares 0\)'

review review-cross.md 1 open ''
run 5 "$check_sh" reviewed "$run_dir" review-cross.md
check "reviewed: a missing verdict is caught" 1 'a Verdict in review-cross.md'

# A rejected row is on record but not open: it never counts toward blocking.
review review-cross.md 1 open 'Request Changes — C1 breaks AC-1'
printf '%s\n' '| C2 | `api.ts` | 50 | key from header | 🟠 High | Security | spoofed header | none | 1 | rejected |' > "$run_dir/row"
sed -i.bak "/^| C1 /r $run_dir/row" "$run_dir/review-cross.md"
run 5 "$check_sh" reviewed "$run_dir" review-cross.md
check "reviewed: a partly rejected file counts only its open rows" 0 'CHECK_OK reviewed'
sed -i.bak 's/^blocking: 1/blocking: 2/' "$run_dir/review-cross.md"
run 5 "$check_sh" reviewed "$run_dir" review-cross.md
check "reviewed: … so counting the rejected row is caught" 1 'blocking: 1 in review-cross.md \(declares 2\)'
review review-cross.md 0 rejected 'Approve — C1 rejected by the lead judge'
run 5 "$check_sh" review "$run_dir" review-cross.md
check "review: a rejected row alone does not block" 0 'CHECK_OK review'

review review-cross.md 0 fixed 'Needs Discussion — retention window is a product call'
run 5 "$check_sh" reviewed "$run_dir" review-cross.md
check "reviewed: a Needs Discussion review is complete" 0 'CHECK_OK reviewed'
run 5 "$check_sh" review "$run_dir" review-cross.md
check "review: … but is not an Approve" 1 'Verdict: Approve in review-cross.md \(says: Needs Discussion\)'

run 5 "$check_sh" ready "$run_dir" build
check "code-review has no build phase" 2 'no phase build'

repo=$(fixture)
git -C "$repo" init -q && cd "$repo" || exit 1
run 5 "$SKILLS/ship/scripts/run-folder.sh" new .code-review rate-limit "Review the rate limit PR" \
  "$SKILLS/code-review/templates/state.json" "$SKILLS/code-review/templates/brief.md" "$SKILLS/ship/templates/log.md"
check "run-folder: creates a .code-review run" 0 '/.code-review/rate-limit$'
run 5 "$SKILLS/ship/scripts/run-folder.sh" list .code-review code-review
check "run-folder: lists it as a running code-review run" 0 'rate-limit	running	preflight	Review the rate limit PR'

finish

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

# ac passed a brief with no AC ids at all.
no_ac=$(fixture)
printf 'a brief without criteria\n' > "$no_ac/brief.md"
printf 'anything\n' > "$no_ac/spec.md"
run 5 "$check_sh" ac "$no_ac" spec.md
check "ac: a brief without AC ids is red" 1 'MISSING AC ids in brief.md'

# Frontmatter fields were grepped across the whole file, and 0 matched 05.
printf -- '---\nstatus: draft\nblocking: 0\nopen-questions: 0\n---\nstatus: done\n' > "$run_dir/spec.md"
run 5 "$check_sh" clean "$run_dir" spec.md
check "clean: status: done in the body does not count" 1 'MISSING status: done in spec.md'
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 05\n---\n' > "$run_dir/spec.md"
run 5 "$check_sh" clean "$run_dir" spec.md
check "clean: open-questions: 05 is not 0" 1 'MISSING open-questions: 0 in spec.md'
printf -- '---\nstatus: done\nopen-questions: 0\n---\nblocking: 0\n' > "$run_dir/spec.md"
run 5 "$check_sh" clean "$run_dir" spec.md
check "clean: blocking: 0 in the body does not count" 1 'MISSING blocking: 0 in spec.md'
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\nbody\n' > "$run_dir/spec.md"
run 5 "$check_sh" clean "$run_dir" spec.md
check "clean: a clean frontmatter is green" 0 'CHECK_OK clean'
printf -- '---\nstatus: draft\nblocking: 0\nopen-questions: 0\n---\nstatus: done\n## Verdict\n\nApprove\n' > "$run_dir/review-cross.md"
run 5 "$check_sh" review "$run_dir" review-cross.md
check "review: status: done in the body does not count" 1 'MISSING status: done in review-cross.md'
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 05\n---\n## Bugs\n' > "$run_dir/qa-report.md"
run 5 "$check_sh" report "$run_dir"
check "report: open-questions: 05 is not 0" 1 'MISSING open-questions: 0 in qa-report.md'

# scope passed when the changed list or plan.md was missing, missed files
# under a folder written with a trailing slash, and read any line with "files".
scope_dir=$(fixture)
printf '| AC-1 | a |\n' > "$scope_dir/brief.md"
printf 'src/a.ts\n' > "$scope_dir/changed"
run 5 "$check_sh" scope "$scope_dir" 1 "$scope_dir/changed"
check "scope: a missing plan.md is a usage error" 2 'no plan.md'
printf '## Slice 1\n\n- Files touched: `src/`, `docs/x.md`\n\n## Slice 2\n\n- Goal: list files in `lib`\n- Files touched: `lib/a.ts`\n' > "$scope_dir/plan.md"
run 5 "$check_sh" scope "$scope_dir" 1 "$scope_dir/nope"
check "scope: a missing changed-files list is a usage error" 2 'no changed-files list'
printf 'src/a.ts\nsrc/deep/b.ts\ndocs/x.md\n' > "$scope_dir/changed"
run 5 "$check_sh" scope "$scope_dir" 1 "$scope_dir/changed"
check "scope: a folder with a trailing slash covers the files under it" 0 'CHECK_OK scope'
printf 'lib/b.ts\n' > "$scope_dir/changed"
run 5 "$check_sh" scope "$scope_dir" 2 "$scope_dir/changed"
check "scope: only the Files line counts, not other lines that mention files" 1 'MISSING scope: lib/b.ts outside slice 2'


# facts: every API named in the External facts table cites its version and doc.
facts_dir=$(fixture)
printf '| AC-1 | a |\n' > "$facts_dir/brief.md"
cat > "$facts_dir/research.md" <<'F'
## External facts

| API / library | Version pinned | Fact relied on | Doc URL |
|---------------|----------------|----------------|---------|
| …             | …              | …              | …       |
| stripe-node   | 14.2.0         | idempotency key header | https://docs.stripe.com/api/idempotent_requests |

## Prior art
F
run 5 "$check_sh" facts "$facts_dir" research.md
check "facts: a cited row and the template's placeholder row pass" 0 'CHECK_OK facts'
printf '| redis | | TTL in seconds | … |\n' > "$facts_dir/row"
sed -i.bak "/^| stripe-node/r $facts_dir/row" "$facts_dir/research.md"
run 5 "$check_sh" facts "$facts_dir" research.md
check "facts: a row without a version is named" 1 'MISSING Version pinned for redis in research.md'
check "facts: … and so is one without a doc URL" 1 'MISSING Doc URL for redis in research.md'
run 5 bash -c "'$check_sh' facts '$facts_dir' research.md | grep -c stripe"
check "facts: a complete row is never named" 1 '^0$'
run 5 "$check_sh" facts "$facts_dir" nope.md
check "facts: an absent file is named" 1 'MISSING nope.md \(absent\)'

# Usage errors exit 2 before any gate runs.
run 5 "$check_sh"
check "usage: no arguments is a usage error" 2 'usage: check.sh'
run 5 "$check_sh" ac "$facts_dir/missing" spec.md
check "usage: a missing run folder is a usage error" 2 'no run folder'
no_brief=$(fixture)
run 5 "$check_sh" ac "$no_brief" spec.md
check "usage: a run without brief.md is a usage error" 2 'no brief.md'
run 5 "$check_sh" bogus "$facts_dir"
check "usage: an unknown check is a usage error" 2 'usage: check.sh'

# proof (ship-mini): every AC has a Proof test, and each lands in exactly one slice.
proof_dir=$(fixture)
printf '| AC-1 | a |\n| AC-2 | b |\n' > "$proof_dir/brief.md"
run 5 "$check_sh" proof "$proof_dir"
check "proof: missing spec.md and plan.md are named" 1 'MISSING spec.md \(absent\)'
cat > "$proof_dir/spec.md" <<'S'
## Proof

| AC    | Test (file › name) | Layer it drives |
|-------|--------------------|-----------------|
| AC-1 | `src/cart.test.ts` › "adds an item" | route |
| AC-2 | `src/cart.test.ts` › "empties the cart" | route |

## Interfaces
S
cat > "$proof_dir/plan.md" <<'P'
## Slice 1

- Goal: add
- Tests to write first: `src/cart.test.ts` › "adds an item"
- Files touched: `src/cart.ts`

## Slice 2

- Goal: empty, after "adds an item" works
- Tests to write first:
  - `src/cart.test.ts` › "empties the cart"
- Files touched: `src/cart.ts`
P
run 5 "$check_sh" proof "$proof_dir"
check "proof: each test in exactly one slice passes, sub-bullets included" 0 'CHECK_OK proof'
sed -i.bak 's/"empties the cart"/"clears the cart"/' "$proof_dir/plan.md"
run 5 "$check_sh" proof "$proof_dir"
check "proof: a Proof test no slice writes first is named" 1 'MISSING Proof test "empties the cart" \(AC-2\) under Tests to write first'
sed -i.bak 's/"clears the cart"/"empties the cart", "adds an item"/' "$proof_dir/plan.md"
run 5 "$check_sh" proof "$proof_dir"
check "proof: a test in two slices is named" 1 'MISSING Proof test "adds an item" \(AC-1\) in exactly one plan.md slice \(in slices: 1 2\)'
sed -i.bak '/AC-2 | `src/d' "$proof_dir/spec.md"
run 5 "$check_sh" proof "$proof_dir"
check "proof: an AC without a Proof row is named" 1 'MISSING a Proof row for AC-2 in spec.md'
sed -i.bak 's/| AC-1 | `src[^|]*|/| AC-1 |  |/' "$proof_dir/spec.md"
run 5 "$check_sh" proof "$proof_dir"
check "proof: an empty Test cell is named" 1 'MISSING a test for AC-1'

finish

#!/usr/bin/env bash
# check.sh ready: a phase may start only when every earlier gate is green.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"

new_run() {   # new_run <skill>
  run_dir=$(fixture)
  printf '{\n  "request": "r",\n  "skill": "%s",\n  "status": "running",\n  "phase": "preflight"\n}\n' "$1" > "$run_dir/state.json"
  printf -- '---\nstatus: draft\nblocking: 0\nopen-questions: 0\n---\n| AC-1 | a |\n' > "$run_dir/brief.md"
  skeleton ship/templates/brief.md >> "$run_dir/brief.md"
}
done_file() {   # done_file <name> [body]
  printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\ncovers AC-1\n%s\n' "${2:-}" > "$run_dir/$1"
  case "$1" in
    test-plan.md) skeleton qa/templates/test-plan.md ;;
    review-*)     skeleton code-review/templates/review.md ;;
    *)            skeleton "ship/templates/$1" ;;
  esac >> "$run_dir/$1"
}

new_run ship
run 5 "$check_sh" ready "$run_dir" intake
check "ship: intake is always ready" 0 'CHECK_OK ready'
run 5 "$check_sh" ready "$run_dir" research
check "ship: research waits for the user's go" 1 "status: done in brief.md"
sed -i.bak 's/^status: draft/status: done/' "$run_dir/brief.md"
run 5 "$check_sh" ready "$run_dir" research
check "ship: research is ready after go" 0 'CHECK_OK ready'
run 5 "$check_sh" ready "$run_dir" build
check "ship: build names every missing earlier gate" 1 'research.md \(absent\)'
check "ship: … including the plan" 1 'plan.md \(absent\)'

done_file research.md; done_file spec.md; done_file test-plan.md
done_file plan.md '## Slice 1
- Status: `done`
## Slice 2
- Status: `pending`'
run 5 "$check_sh" ready "$run_dir" build
check "ship: build is ready once spec, test plan, and plan pass" 0 'CHECK_OK ready'
run 5 "$check_sh" ready "$run_dir" review
check "ship: review waits for every slice" 1 'every slice done in plan.md \(1 of 2\)'
sed -i.bak 's/`pending`/`done`/' "$run_dir/plan.md"
for f in review-primary.md review-cross.md; do
  done_file "$f" '## Critical issues

| # | File | Line | Issue | Severity | Dimension | Basis | AC | Round | Status |
|---|------|------|-------|----------|-----------|-------|----|-------|--------|

## Verdict

Approve — nothing blocking'
done
run 5 "$check_sh" ready "$run_dir" acceptance
check "ship: acceptance waits for QA" 1 'qa-report.md \(absent\)'
printf -- '---\nstatus: draft\nblocking: 0\nopen-questions: 0\n---\n## Round 1\n| AC | Check | Result | Evidence |\n| AC-1 | a | PASS | `evidence/a.png` |\n' > "$run_dir/qa-report.md"
skeleton qa/templates/qa-report.md >> "$run_dir/qa-report.md"
run 5 "$check_sh" ready "$run_dir" acceptance
check "ship: acceptance waits for a complete QA report, evidence included" 1 'evidence file evidence/a.png'

new_run ship-mini
sed -i.bak 's/^status: draft/status: done/' "$run_dir/brief.md"
run 5 "$check_sh" ready "$run_dir" build
check "ship-mini: build needs spec and plan, no research" 1 'spec.md \(absent\)'
run 5 bash -c "'$check_sh' ready '$run_dir' build | grep -c research"
check "ship-mini: … and never asks for research" 1 '^0$'
run 5 "$check_sh" ready "$run_dir" qa
check "ship-mini: has no QA phase" 2 'no phase qa'

# ready never read research.md's or plan.md's frontmatter, and ship's qa
# phase never checked that qa-report.md names every AC.
new_run ship
sed -i.bak 's/^status: draft/status: done/' "$run_dir/brief.md"
done_file research.md; done_file spec.md; done_file test-plan.md
done_file plan.md '## Slice 1
- Status: `done`'
run 5 "$check_sh" ready "$run_dir" build
check "ship: a clean research and plan open build" 0 'CHECK_OK ready'
sed -i.bak 's/^status: done/status: blocked/' "$run_dir/research.md"
run 5 "$check_sh" ready "$run_dir" spec
check "ship: a blocked research.md holds spec" 1 'MISSING status: done in research.md'
done_file research.md
done_file research.md '## External facts

| API / library | Version pinned | Fact relied on | Doc URL |
|---|---|---|---|
| redis | | TTL in seconds | https://redis.io/docs |'
run 5 "$check_sh" ready "$run_dir" spec
check "ship: a fact without its version holds spec" 1 'MISSING Version pinned for redis in research.md'
done_file research.md
for edit in 's/^status: done/status: draft/' 's/^blocking: 0/blocking: 3/' 's/^open-questions: 0/open-questions: 2/'; do
  done_file plan.md '## Slice 1
- Status: `done`'
  sed -i.bak "$edit" "$run_dir/plan.md"
  run 5 "$check_sh" ready "$run_dir" build
  check "ship: plan.md with $edit holds build" 1 'MISSING .* in plan.md'
done
done_file plan.md '## Slice 1
- Status: `done`'

# sub re-ran check.sh through its exec bit.
copy="$(fixture)/skills"
cp -R "$SKILLS" "$copy"
chmod -x "$copy/ship/scripts/check.sh"
run 5 bash "$copy/ship/scripts/check.sh" ready "$run_dir" build
check "ready works when check.sh is not executable" 0 'CHECK_OK ready'

for f in review-primary.md review-cross.md; do
  done_file "$f" '## Critical issues

| # | File | Line | Issue | Severity | Dimension | Basis | AC | Round | Status |
|---|------|------|-------|----------|-----------|-------|----|-------|--------|

## Verdict

Approve — nothing blocking'
done
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n## Round 1\n| AC | Check | Result | Evidence |\n| AC-9 | a | PASS | none |\n' > "$run_dir/qa-report.md"
skeleton qa/templates/qa-report.md >> "$run_dir/qa-report.md"
run 5 "$check_sh" ready "$run_dir" acceptance
check "ship: acceptance waits for a QA report that covers every AC" 1 'MISSING AC-1 in qa-report.md'
sed -i.bak 's/AC-9/AC-1/' "$run_dir/qa-report.md"
run 5 "$check_sh" ready "$run_dir" acceptance
check "ship: … and opens once it does" 0 'CHECK_OK ready'

new_run ship-mini
sed -i.bak 's/^status: draft/status: done/' "$run_dir/brief.md"
done_file spec.md
done_file plan.md '## Slice 1
- Status: `done`'
sed -i.bak 's/^status: done/status: draft/' "$run_dir/plan.md"
run 5 "$check_sh" ready "$run_dir" build
check "ship-mini: a draft plan.md holds build" 1 'MISSING status: done in plan.md'
check "ship-mini: build waits for a Proof test per AC" 1 'MISSING a Proof row for AC-1 in spec.md'

finish

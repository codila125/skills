#!/usr/bin/env bash
# Templates and gates agree: a run built from the real templates, with only
# their placeholders filled, walks every skill's phases green through
# check.sh ready, and the gates still see each template's tables. A renamed
# heading, column, or frontmatter key in a template fails here.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"

# fill <template> <dest>: the least an agent writes to finish a template.
fill() {
  sed -e 's/^status: draft/status: done/' \
      -e 's/<AC-id>/AC-1/g' \
      -e 's/`pending` | `done` | `blocked`/`done`/' \
      -e 's#evidence/…#evidence/a.png#g' \
      -e 's#src/…#src#g' \
      -e 's#| 1 | open |$#| 1 | fixed |#' \
      -e 's#^<Approve | Request Changes | Needs Discussion> — .*#Approve — nothing blocking#' \
      -e 's#| BLOCKING |$#| fixed |#' \
      -e 's#^- Tests to write first: <…>#- Tests to write first: `src.test.ts` › "…"#' \
      "$1" > "$2"
}

repo=$(fixture)
git -C "$repo" init -q
touch "$repo/evidence/a.png"

# new_command <skill>: the `run-folder.sh new` command the skill's SKILL.md
# gives, with its placeholders resolved, so the test runs what the agent runs.
new_command() {
  grep -oE '`<ship>/scripts/run-folder.sh new [^`]+`' "$SKILLS/$1/SKILL.md" | head -1 | tr -d '`' \
    | sed -e "s#<skill>/#$SKILLS/$1/#g" -e "s#<\([a-z-]*\)>/#$SKILLS/\1/#g" \
          -e "s#<slug>#$1-run#" -e 's#"<request>"#"contract run"#'
}

# walk <skill> <runs> <phase=file:template,...>...: create the run as the
# skill's SKILL.md says, then for each phase in order: the next phase is red,
# the phase's filled templates land, and the next phase is green.
walk() {
  local skill="$1" runs="$2" dir step phase files next pair cmd
  shift 2
  cmd=$(new_command "$skill")
  run 5 bash -c "cd '$repo' && $cmd"
  check "$skill: SKILL.md's run-folder command creates a run" 0
  dir="$repo/$runs/$skill-run"
  mkdir -p "$dir/evidence"; touch "$dir/evidence/a.png"
  run 5 "$check_sh" state "$dir"
  check "$skill: a fresh run's state.json passes the state gate" 0 'CHECK_OK state'

  fill "$dir/brief.md" "$dir/brief.tmp" && mv "$dir/brief.tmp" "$dir/brief.md"
  for step in "$@"; do
    phase="${step%%=*}"; files="${step#*=}"; next="${phase#*>}"; phase="${phase%%>*}"
    if [ -n "$files" ]; then
      run 5 "$check_sh" ready "$dir" "$next"
      check "$skill: $next waits for $phase" 1 'MISSING'
      for pair in $(printf '%s' "$files" | tr ',' ' '); do
        fill "$SKILLS/${pair#*:}" "$dir/${pair%%:*}"
      done
    fi
    run 5 "$check_sh" ready "$dir" "$next"
    check "$skill: filled templates open $next" 0 'CHECK_OK ready'
  done
}

review="code-review/templates/review.md"
walk ship .ship \
  "intake>research=" \
  "research>spec=research.md:ship/templates/research.md" \
  "spec>plan=spec.md:ship/templates/spec.md,test-plan.md:qa/templates/test-plan.md" \
  "plan>build=plan.md:ship/templates/plan.md" \
  "build>review=" \
  "review>qa=review-primary.md:$review,review-cross.md:$review" \
  "qa>acceptance=qa-report.md:qa/templates/qa-report.md" \
  "acceptance>delivery=acceptance.md:ship/templates/acceptance.md"
walk ship-mini .ship \
  "intake>spec=" \
  "spec>build=spec.md:ship-mini/templates/spec.md,plan.md:ship/templates/plan.md" \
  "build>review=" \
  "review>acceptance=review-primary.md:$review,review-cross.md:$review" \
  "acceptance>delivery=acceptance.md:ship-mini/templates/acceptance.md"
walk qa .qa \
  "intake>plan=" \
  "plan>execute=test-plan.md:qa/templates/test-plan.md" \
  "execute>report=qa-report.md:qa/templates/qa-report.md"
walk code-review .code-review \
  "intake>review=" \
  "review>report=review-primary.md:$review,review-cross.md:$review"

# The gates read each template's tables, not just its frontmatter: keep the
# template's example row unresolved and the gate must name it.
run_dir=$(fixture)
printf -- '| AC-1 | a |\n' > "$run_dir/brief.md"
touch "$run_dir/evidence/a.png"

sed -e 's/^status: draft/status: done/' "$SKILLS/$review" > "$run_dir/review-cross.md"
run 5 "$check_sh" review "$run_dir" review-cross.md
check "review.md: the Critical issues table is parsed" 1 'open: C1'
check "review.md: … and its Verdict section" 1 'Verdict: Approve in review-cross.md'

for t in ship/templates/acceptance.md ship-mini/templates/acceptance.md; do
  fill "$SKILLS/$t" "$run_dir/acceptance.md"
  sed -i.bak 's/| PASS |$/| FAIL |/' "$run_dir/acceptance.md"
  run 5 "$check_sh" acceptance "$run_dir"
  check "$t: the Result column is parsed" 1 'no FAIL for AC-1'
done

fill "$SKILLS/qa/templates/qa-report.md" "$run_dir/qa-report.md"
sed -i.bak 's/| fixed |$/| BLOCKING |/' "$run_dir/qa-report.md"
run 5 "$check_sh" qa "$run_dir"
check "qa-report.md: the Bugs table is parsed" 1 'no BLOCKING bug in qa-report.md \(found 1\)'
fill "$SKILLS/qa/templates/qa-report.md" "$run_dir/qa-report.md"
sed -i.bak 's/| PASS |/| FAIL |/' "$run_dir/qa-report.md"
run 5 "$check_sh" qa "$run_dir"
check "qa-report.md: the Round table is parsed" 1 'PASS for AC-1'

fill "$SKILLS/ship/templates/plan.md" "$run_dir/plan.md"
printf 'src/a.ts\nlib/a.ts\n' > "$run_dir/changed"
run 5 "$check_sh" scope "$run_dir" 1 "$run_dir/changed"
check "plan.md: a slice's Files line is parsed" 1 'MISSING scope: lib/a.ts outside slice 1'
run 5 bash -c "'$check_sh' scope '$run_dir' 1 '$run_dir/changed' | grep -c src/a.ts"
check "plan.md: … and files inside it pass" 1 '^0$'

# Handoff is the last file and no later phase gates it: the skills gate it
# with shape directly, ship-mini's Not verified section included.
for skill in ship ship-mini; do
  fill "$SKILLS/$skill/templates/handoff.md" "$run_dir/handoff.md"
  run 5 "$check_sh" shape "$run_dir" handoff.md "$SKILLS/$skill/templates/handoff.md"
  check "$skill: a filled handoff passes shape" 0 'CHECK_OK shape'
done
grep -v '^## Not verified' "$SKILLS/ship-mini/templates/handoff.md" > "$run_dir/handoff.md"
run 5 "$check_sh" shape "$run_dir" handoff.md "$SKILLS/ship-mini/templates/handoff.md"
check "ship-mini: a handoff without Not verified fails" 1 "'## Not verified' in handoff.md"

finish

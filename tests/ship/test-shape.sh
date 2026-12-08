#!/usr/bin/env bash
# check.sh shape: a run file keeps its template's frontmatter keys and ## headings, in order.
. "$(dirname "$0")/../lib.sh"
check_sh="$SKILLS/ship/scripts/check.sh"
run_dir=$(fixture)
printf -- '| AC-1 | a |\n' > "$run_dir/brief.md"
t="$run_dir/t.md"
printf -- '---\nstatus: draft\nblocking: 0\n---\n# Title\n## One\nx\n## Two\n## Three\n' > "$t"

write() { printf -- "$1" > "$run_dir/f.md"; }

write '---\nstatus: done\nblocking: 0\n---\n## One\ntext\n## Extra\n## Two\n## Three\n'
run 5 "$check_sh" shape "$run_dir" f.md "$t"
check "every heading in order, extra headings allowed" 0 'CHECK_OK shape'

write '---\nstatus: done\nblocking: 0\n---\n## One\n## Three\n'
run 5 "$check_sh" shape "$run_dir" f.md "$t"
check "a missing heading is named" 1 "MISSING '## Two' in f.md$"

write '---\nstatus: done\nblocking: 0\n---\n## Two\n## One\n## Three\n'
run 5 "$check_sh" shape "$run_dir" f.md "$t"
check "a heading out of order is named" 1 "'## Two' in f.md, in the template's order"

write '---\nstatus: done\n---\n## One\n## Two\n## Three\nblocking: 0\n'
run 5 "$check_sh" shape "$run_dir" f.md "$t"
check "a frontmatter key must be in the frontmatter" 1 "blocking: in f.md's frontmatter"

write '## One\n## Two\n## Three\n'
run 5 "$check_sh" shape "$run_dir" f.md "$t"
check "no frontmatter names every key" 1 "status: in f.md's frontmatter"

run 5 "$check_sh" shape "$run_dir" absent.md "$t"
check "an absent file fails" 1 'absent.md \(absent\)'
run 5 "$check_sh" shape "$run_dir" f.md "$run_dir/no-template.md"
check "an absent template is a usage error" 2 'no template'

# ready applies shape to the files it gates.
printf '{\n  "request": "r",\n  "skill": "ship",\n  "status": "running",\n  "phase": "intake"\n}\n' > "$run_dir/state.json"
printf -- '---\nstatus: done\nblocking: 0\nopen-questions: 0\n---\n## Request\n| AC-1 | a |\n' > "$run_dir/brief.md"
run 5 "$check_sh" ready "$run_dir" research
check "ready names the brief's missing sections" 1 "MISSING '## Acceptance criteria' in brief.md"

finish

#!/usr/bin/env bash
# ship/scripts/run-folder.sh: creating and finding runs (bug 6: aborted runs
# and runs moved into a worktree were never found on resume).
. "$(dirname "$0")/../lib.sh"
rf="$SKILLS/ship/scripts/run-folder.sh"
T="$SKILLS/ship/templates"

repo=$(fixture)
git -C "$repo" init -q && git -C "$repo" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
cd "$repo" || exit 1

request='add "rate limiting" to C:\api
second line'
run 5 "$rf" new .ship rate-limit "$request" "$T/state.json" "$T/brief.md" "$T/log.md"
check "new: creates the run folder" 0 "/.ship/rate-limit$"
run 5 python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["request"] == sys.argv[2], d["skill"])' .ship/rate-limit/state.json "$request"
check "new: state.json is valid JSON holding the exact request" 0 '^True ship$'
run 5 grep -c 'rate-limit' .ship/rate-limit/brief.md
check "new: the slug is filled into brief.md" 0 '^1$'
run 5 test -d .ship/rate-limit/evidence
check "new: evidence/ exists" 0

"$rf" new .ship other "x" "$T/state.json" > /dev/null
run 5 grep -c '^\.ship/$' .git/info/exclude
check "new: .ship/ is excluded once, however many runs" 0 '^1$'

run 5 "$rf" new .ship rate-limit "again" "$T/state.json"
check "new: refuses an existing slug" 1 'already exists'
run 5 "$rf" new .ship Bad_Slug "x" "$T/state.json"
check "new: refuses a slug that is not kebab-case" 2 'kebab-case'
run 5 "$rf" new .ship no-state "x" "$T/brief.md"
check "new: refuses a run without state.json" 2 'state.json must be one'

sed -i.bak 's/"status": "running"/"status": "aborted"/' .ship/other/state.json
mkdir -p .ship/old && printf '{\n  "request": "legacy",\n  "status": "running",\n  "phase": "build"\n}\n' > .ship/old/state.json
mkdir -p .ship/finished && sed 's/"status": "running"/"status": "done"/' .ship/rate-limit/state.json > .ship/finished/state.json
mkdir -p .ship/mini && sed 's/"skill": "ship"/"skill": "ship-mini"/' .ship/rate-limit/state.json > .ship/mini/state.json
git worktree add -q -b wt "$repo.wt" 2>/dev/null
mkdir -p "$repo.wt/.ship/moved" && sed 's/"phase": "preflight"/"phase": "review"/' .ship/rate-limit/state.json > "$repo.wt/.ship/moved/state.json"

run 5 "$rf" list .ship ship
check "list: finds an aborted run" 0 "other	aborted	preflight	x"
check "list: a run without a skill field counts as ship" 0 "old	running	build	legacy"
check "list: finds a run moved into a worktree" 0 "moved	running	review"
run 5 bash -c "'$rf' list .ship ship | grep -cE 'finished|mini'"
check "list: skips done runs and other skills" 1 '^0$'
run 5 "$rf" list .ship ship-mini
check "list: filters by skill" 0 "mini	running"
rm -rf "$repo.wt"

finish

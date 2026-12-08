#!/usr/bin/env bash
# ship/scripts/guard-git.sh, in argv and hook form.
. "$(dirname "$0")/../lib.sh"
guard="$SKILLS/ship/scripts/guard-git.sh"

run 5 "$guard" "git push origin main" < /dev/null
check "argv: git push is blocked" 2 'BLOCKED'

run 5 "$guard" "git status" < /dev/null
check "argv: git status is allowed" 0

run 5 "$guard" "git push origin main" < <(sleep 30)
check "argv: answers even when stdin stays open" 2 'BLOCKED'

run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"git reset --hard"}}')
check "hook: reset --hard is blocked" 2 'BLOCKED'

run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"ls"}}')
check "hook: ls is allowed" 0


# Bug 2: destructive commands the worker prompts forbid got through.
for cmd in "git -C . push origin main" "git -c user.name=x push" "git commit --amend -m x" \
           "git commit -m x --amend" "git rebase main" "git merge other" "git stash drop" \
           "git stash clear" "git switch -f main" "git checkout -- src" "git checkout -f" \
           "git restore ." "git clean -xdf" "cd x && git push"; do
  run 5 "$guard" "$cmd" < /dev/null
  check "argv: blocks: $cmd" 2 'BLOCKED'
done
for cmd in "git merge-base main HEAD" "git diff --name-only a...b" "git log --merges" \
           "git restore --staged a.ts" "git commit -m 'add push button'" "git status" "git stash" \
           "git checkout -b slice-2" "git switch slice-2"; do
  run 5 "$guard" "$cmd" < /dev/null
  check "argv: allows: $cmd" 0
done

finish

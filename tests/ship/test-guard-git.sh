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

# Multi-line hook commands, git by path, valued global options, and restore and
# branch forms that discard work got through.
run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"cd src\ngit push origin main"}}')
check "hook: git push on the second line of a command is blocked" 2 'BLOCKED'
run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"ls\tx\r\ngit reset --hard"}}')
check "hook: a command after escaped tab and CRLF is blocked" 2 'BLOCKED'
run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"cd src\ngit status"}}')
check "hook: a safe multi-line command is allowed" 0
run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"git branch -d old\nrm -f tmp.txt"}}')
check "hook: a newline ends a command, so a later -f is not the branch's" 0
run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"git restore src"}}')
check "hook: git restore of a path is blocked" 2 'BLOCKED'
run 5 "$guard" < <(printf '%s' '{"tool_input":{"command":"git restore --staged a.ts"}}')
check "hook: git restore --staged is allowed" 0
for cmd in "/usr/bin/git push" "git --git-dir .git push" "git --work-tree . --git-dir .git push" \
           "git --git-dir=.git push" "git restore src" "git restore -W a.ts" "git restore --staged -W a.ts" \
           "git restore -SW a.ts" "git restore --staged --worktree a.ts" "git branch -df x" \
           "git branch -fd x" "git branch -d -f x" "git branch --delete -f x" "git branch -D x" \
           "git branch --delete --force x"; do
  run 5 "$guard" "$cmd" < /dev/null
  check "argv: blocks: $cmd" 2 'BLOCKED'
done
for cmd in "git restore --staged ." "git restore -S a.ts" "git branch -d x" "git branch --delete x" \
           "git branch fix-f" "/usr/bin/git status" "git --git-dir .git status" "git -C some/dir log" \
           "echo /usr/bin/gitx push"; do
  run 5 "$guard" "$cmd" < /dev/null
  check "argv: allows: $cmd" 0
done

finish

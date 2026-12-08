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

finish

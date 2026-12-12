#!/usr/bin/env bash
# Create and find run folders, so every run starts and resumes the same way.
#
#   run-folder.sh new  <runs> <slug> "<request>" <template>...
#       Create <repo root>/<runs>/<slug>/ with evidence/, copy each template
#       in (state.json among them), write the request and slug into them, and
#       add <runs>/ to .git/info/exclude. Prints the run folder's path.
#   run-folder.sh list <runs> <skill>
#       Print every running or aborted run of <skill> in the repo root and in
#       each of its worktrees, one per line: path, status, phase, request,
#       separated by tabs. A state.json without a skill field counts as ship.
#
# <runs> is the run-folder name: `.ship` for ship and ship-mini, `.qa` for qa,
# `.code-review` for code-review.
set -uo pipefail

usage() {
  echo 'usage: run-folder.sh new <runs> <slug> "<request>" <template>... | list <runs> <skill>' >&2
  exit 2
}

# field <key> <state.json>: a top-level string value, still JSON-escaped, or
# nothing. Parses the JSON with python3 when it can; otherwise reads only
# top-level keys, at two-space indentation.
field() {
  local rc
  if command -v python3 >/dev/null 2>&1; then
    python3 -I -c 'import json, sys
try:
    d = json.load(open(sys.argv[2], encoding="utf-8"))
except Exception:
    sys.exit(3)
v = d.get(sys.argv[1]) if isinstance(d, dict) else None
if isinstance(v, str):
    print(json.dumps(v, ensure_ascii=False)[1:-1])' "$1" "$2"
    rc=$?
    [ "$rc" -eq 3 ] || return 0
  fi
  sed -n 's/^  "'"$1"'"[[:space:]]*:[[:space:]]*"\(.*\)",\{0,1\}[[:space:]]*$/\1/p' "$2" | head -1
}
# shown <escaped>: a JSON-escaped value for display; \" and \\ unescaped, so
# the line stays one line.
shown() {
  printf '%s' "$1" | awk 'BEGIN{ORS=""} {
    n = length($0)
    for (i = 1; i <= n; i++) {
      c = substr($0, i, 1)
      if (c == "\\" && i < n && (substr($0, i + 1, 1) == "\\" || substr($0, i + 1, 1) == "\"")) { i++; c = substr($0, i, 1) }
      print c
    } }'
}

root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "run-folder.sh: not inside a git repository" >&2; exit 2; }

case "${1:-}" in
  new)
    [ "$#" -ge 5 ] || usage
    runs="$2" slug="$3" request="$4"
    shift 4
    case "$slug" in ''|*[!a-z0-9-]*) echo "run-folder.sh: slug must be kebab-case: $slug" >&2; exit 2 ;; esac
    dir="$root/$runs/$slug"
    [ -e "$dir" ] && { echo "run-folder.sh: $dir already exists; resume it or choose another slug" >&2; exit 1; }
    have_state=0
    for t in "$@"; do
      [ -f "$t" ] || { echo "run-folder.sh: no template $t" >&2; exit 2; }
      [ "$(basename "$t")" = state.json ] && have_state=1
    done
    [ "$have_state" -eq 1 ] || { echo "run-folder.sh: state.json must be one of the templates" >&2; exit 2; }

    mkdir -p "$dir/evidence"
    # JSON-escape the request for state.json; markdown files take it verbatim.
    # Control characters become \t \r \n or \u00XX. The trailing "." keeps a
    # final newline, which awk would otherwise drop with the last record.
    json_request=$(printf '%s.' "$request" | awk 'BEGIN { ORS = ""; for (i = 1; i < 32; i++) ctl[sprintf("%c", i)] = i }
      { if (NR > 1) print "\\n"
        n = length($0)
        for (i = 1; i <= n; i++) {
          c = substr($0, i, 1)
          if (c == "\\") print "\\\\"
          else if (c == "\"") print "\\\""
          else if (c == "\t") print "\\t"
          else if (c == "\r") print "\\r"
          else if (c in ctl) printf "\\u%04x", ctl[c]
          else print c
        } }')
    json_request="${json_request%.}"
    for t in "$@"; do
      name=$(basename "$t")
      if [ "$name" = state.json ]; then value="$json_request"; else value="$request"; fi
      VALUE="$value" SLUG="$slug" awk '
        BEGIN { p = "<the user'"'"'s request, verbatim>" }
        { line = $0
          i = index(line, p)
          if (i) line = substr(line, 1, i - 1) ENVIRON["VALUE"] substr(line, i + length(p))
          while ((j = index(line, "<slug>"))) line = substr(line, 1, j - 1) ENVIRON["SLUG"] substr(line, j + 6)
          print line }' "$t" > "$dir/$name"
    done

    exclude="$(git rev-parse --git-common-dir)/info/exclude"
    mkdir -p "$(dirname "$exclude")"
    grep -qxF "$runs/" "$exclude" 2>/dev/null || printf '%s/\n' "$runs" >> "$exclude"
    printf '%s\n' "$dir"
    ;;
  list)
    [ "$#" -eq 3 ] || usage
    runs="$2" skill="$3"
    git worktree list --porcelain | sed -n 's/^worktree //p' | while read -r tree; do
      for state in "$tree/$runs"/*/state.json; do
        [ -f "$state" ] || continue
        status=$(field status "$state")
        case "$status" in running|aborted) ;; *) continue ;; esac
        run_skill=$(field skill "$state")
        [ "${run_skill:-ship}" = "$skill" ] || continue
        printf '%s\t%s\t%s\t%s\n' "$(dirname "$state")" "$status" "$(field phase "$state")" "$(shown "$(field request "$state")")"
      done
    done
    ;;
  *) usage ;;
esac

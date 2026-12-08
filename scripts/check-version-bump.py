#!/usr/bin/env python3
"""Fail when a plugin changed but its version did not go up.

Usage: python3 scripts/check-version-bump.py <base-ref>

For every plugin whose files changed between <base-ref> and HEAD (its README
alone does not count), all three manifests -- Claude Code, Codex, and the
portable Agent Plugins one at the plugin root -- must carry the same version,
and it must be higher than the version at <base-ref>. Installed copies only
update when the version moves, so a behaviour change without a bump never
reaches users.
"""
import json
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MANIFESTS = (".claude-plugin/plugin.json", ".codex-plugin/plugin.json", "plugin.json")


def git(*args):
    return subprocess.run(["git", "-C", ROOT, *args], capture_output=True, text=True)


def version_at(ref, path):
    r = git("show", f"{ref}:{path}") if ref else None
    text = r.stdout if r else open(os.path.join(ROOT, path)).read()
    if r is not None and r.returncode:
        return None
    return json.loads(text).get("version")


def parse(v):
    return tuple(int(x) for x in v.split("."))


def main():
    if len(sys.argv) != 2:
        print(__doc__.strip())
        return 2
    base = sys.argv[1]
    if git("rev-parse", "--verify", f"{base}^{{commit}}").returncode:
        print(f"ERROR base ref {base} not found; fetch it first (actions/checkout fetch-depth: 0)")
        return 2
    plugins_dir = os.path.join(ROOT, "plugins")
    problems = []
    for name in sorted(os.listdir(plugins_dir)):
        rel = f"plugins/{name}"
        changed = [f for f in git("diff", "--name-only", f"{base}...HEAD", "--", rel).stdout.split()
                   if f != f"{rel}/README.md"]
        if not changed:
            continue
        old = version_at(base, f"{rel}/{MANIFESTS[0]}")
        new = [version_at(None, f"{rel}/{m}") for m in MANIFESTS]
        if len(set(new)) > 1:
            held = ", ".join(f"{m} {v}" for m, v in zip(MANIFESTS, new))
            problems.append(f"{rel}: manifests disagree ({held})")
        elif old is not None and parse(new[0]) <= parse(old):
            problems.append(f"{rel}: {len(changed)} file(s) changed but version is still {new[0]} (was {old}); raise it in both manifests")
        else:
            print(f"ok {rel}: {old or 'new'} -> {new[0]}")
    for p in problems:
        print(f"ERROR {p}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

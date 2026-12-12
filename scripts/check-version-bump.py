#!/usr/bin/env python3
"""Fail when a plugin changed but its version did not go up.

Usage: python3 scripts/check-version-bump.py <base-ref>

For every plugin whose files changed since <base-ref> -- committed, staged,
unstaged, or untracked (its README alone does not count) -- all three manifests -- Claude Code, Codex, and the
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


class Problem(Exception):
    pass


def version_at(ref, path):
    """The manifest's version at <ref>, or in the working tree when ref is None.
    A manifest absent at <ref> gives None; absent in the working tree, or not
    JSON, is a Problem."""
    if ref:
        r = git("show", f"{ref}:{path}")
        if r.returncode:
            return None
        text = r.stdout
    else:
        try:
            with open(os.path.join(ROOT, path), encoding="utf-8") as f:
                text = f.read()
        except OSError:
            raise Problem(f"{path}: manifest missing")
    try:
        return json.loads(text).get("version")
    except (ValueError, AttributeError):
        raise Problem(f"{path}{'@' + ref if ref else ''}: invalid JSON")


def parse(v, where):
    try:
        return tuple(int(x) for x in v.split("."))
    except (AttributeError, ValueError):
        raise Problem(f"{where}: version {v!r} is not numeric (want e.g. 1.2.3)")


def changed_files(base, rel):
    """Files under rel changed since base: committed, staged, unstaged, or untracked."""
    names = set()
    for args in (("diff", "--name-only", f"{base}...HEAD"),
                 ("diff", "--name-only", "HEAD"),
                 ("diff", "--name-only", "--cached"),
                 ("ls-files", "-o", "--exclude-standard")):
        names.update(git(*args, "--", rel).stdout.splitlines())
    return sorted(f for f in names if f and f != f"{rel}/README.md")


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
        changed = changed_files(base, rel)
        if not changed:
            continue
        try:
            old = version_at(base, f"{rel}/{MANIFESTS[0]}")
            new = [version_at(None, f"{rel}/{m}") for m in MANIFESTS]
            if len(set(new)) > 1:
                held = ", ".join(f"{m} {v}" for m, v in zip(MANIFESTS, new))
                problems.append(f"{rel}: manifests disagree ({held})")
            elif old is not None and parse(new[0], f"{rel}/{MANIFESTS[0]}") <= parse(old, f"{rel}/{MANIFESTS[0]}@{base}"):
                problems.append(f"{rel}: {len(changed)} file(s) changed but version is still {new[0]} (was {old}); raise it in all three manifests")
            else:
                parse(new[0], f"{rel}/{MANIFESTS[0]}")
                print(f"ok {rel}: {old or 'new'} -> {new[0]}")
        except Problem as e:
            problems.append(str(e))
    for p in problems:
        print(f"ERROR {p}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Validate every skill, plugin, and marketplace manifest in this repository.

Usage: python3 scripts/validate.py [repo-root]

Prints one ERROR line per problem and exits 1 if there are any. Standard
library only, so it runs the same locally and in CI.
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), ".."))
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
LINK_RE = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
# Every frontmatter key a skill may use: the Agent Skills spec's six, plus
# disable-model-invocation, the one Claude-specific exception AGENTS.md allows.
# A misspelled key is silently ignored by every runtime, so an unknown one is an
# error here.
SPEC_KEYS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
KNOWN_KEYS = SPEC_KEYS | {"disable-model-invocation"}
COMPATIBILITY_MAX = 500
AGENT_PLUGINS_SCHEMA = "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"
OPENAI_YAML_KEYS = ("display_name", "short_description", "default_prompt")
# Skill files hold instructions only; credits live in THIRD_PARTY_NOTICES.md.
CREDIT_RE = re.compile(r"(?i)\b(adapted from|adapts?\s+`|copied (unchanged )?from|copyright|licen[cs]ed under|apache[- ]2|mit[- ]licen[cs]ed|provenance)")
errors = []

def err(path, msg):
    errors.append(f"ERROR {os.path.relpath(path, ROOT)}: {msg}")


def load_json(path):
    try:
        with open(path) as f:
            return json.load(f)
    except FileNotFoundError:
        err(path, "missing")
    except json.JSONDecodeError as e:
        err(path, f"invalid JSON: {e}")
    return None


def frontmatter(path):
    with open(path) as f:
        text = f.read()
    if not text.startswith("---\n"):
        err(path, "must start with a --- frontmatter block")
        return {}
    end = text.find("\n---", 4)
    if end == -1:
        err(path, "frontmatter block is not closed with ---")
        return {}
    fields = {}
    for line in text[4:end].splitlines():
        m = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
        if m:
            fields[m.group(1)] = m.group(2).strip().strip("\"'")
    return fields


def check_skill(skill_dir):
    name = os.path.basename(skill_dir)
    skill_md = os.path.join(skill_dir, "SKILL.md")
    if not os.path.isfile(skill_md):
        err(skill_dir, "skill folder has no SKILL.md")
        return
    fm = frontmatter(skill_md)
    if not fm:
        return
    if fm.get("name") != name:
        err(skill_md, f"frontmatter name '{fm.get('name')}' must equal folder name '{name}'")
    if not NAME_RE.match(name) or len(name) > 64:
        err(skill_md, f"name '{name}' must be lowercase-hyphenated, 64 chars max")
    for key in fm:
        if key not in KNOWN_KEYS:
            err(skill_md, f"unknown frontmatter key '{key}' (allowed: {' '.join(sorted(KNOWN_KEYS))})")
    desc = fm.get("description", "")
    if not desc:
        err(skill_md, "frontmatter needs a non-empty description")
    elif len(desc) > 1024:
        err(skill_md, f"description is {len(desc)} chars; max is 1024")
    compat = fm.get("compatibility", "")
    if len(compat) > COMPATIBILITY_MAX:
        err(skill_md, f"compatibility is {len(compat)} chars; the Agent Skills spec allows {COMPATIBILITY_MAX}")
    check_openai_yaml(skill_dir, name, fm.get("disable-model-invocation") == "true")


def check_openai_yaml(skill_dir, name, user_only):
    """Codex reads the display metadata from agents/openai.yaml; a missing key
    or a prompt that names another skill leaves the skill unusable there."""
    path = os.path.join(skill_dir, "agents", "openai.yaml")
    if not os.path.isfile(path):
        err(skill_dir, "missing agents/openai.yaml (Codex display metadata)")
        return
    with open(path) as f:
        text = f.read()
    if not re.search(r"^interface:\s*$", text, re.M):
        err(path, "needs a top-level 'interface:' block")
        return
    fields = dict(re.findall(r"^  ([a-z_]+):\s*(.*)$", text, re.M))
    for key in OPENAI_YAML_KEYS:
        if not fields.get(key, "").strip():
            err(path, f"interface.{key} is missing")
    prompt = fields.get("default_prompt", "")
    if prompt.strip() and f"${name}" not in prompt:
        err(path, f"interface.default_prompt must name the skill as ${name}")
    # Claude reads disable-model-invocation, Codex reads this policy: a skill only
    # the user may start needs both, or one of them still starts it by itself.
    codex_user_only = bool(re.search(r"^policy:\s*\n(?:[ ]+.*\n)*?  allow_implicit_invocation: false\s*$", text, re.M))
    if codex_user_only != user_only:
        err(path, "policy.allow_implicit_invocation: false must be set exactly when SKILL.md sets disable-model-invocation: true")


def check_links(md_path):
    with open(md_path) as f:
        text = re.sub(r"```.*?```", "", f.read(), flags=re.S)
    for target in LINK_RE.findall(text):
        if re.match(r"^[a-z]+:", target) or target.startswith("#") or "<" in target:
            continue
        rel = target.split("#", 1)[0]
        if rel and not os.path.exists(os.path.join(os.path.dirname(md_path), rel)):
            err(md_path, f"broken link -> {target}")


def check_plugin(plugin_dir, name):
    """Check one plugin and return its Claude manifest."""
    manifests = {}
    for kind in (".claude-plugin", ".codex-plugin"):
        path = os.path.join(plugin_dir, kind, "plugin.json")
        manifest = load_json(path)
        if manifest and manifest.get("name") != name:
            err(path, f"name must be '{name}'")
        manifests[kind] = manifest or {}
    claude = manifests[".claude-plugin"]
    for key in ("version", "description"):
        if manifests[".codex-plugin"] and manifests[".codex-plugin"].get(key) != claude.get(key):
            err(os.path.join(plugin_dir, ".codex-plugin", "plugin.json"),
                f"{key} must match .claude-plugin/plugin.json ('{claude.get(key)}')")
    check_portable_manifest(plugin_dir, name, claude)
    skills_root = os.path.join(plugin_dir, "skills")
    if not os.path.isdir(skills_root):
        err(plugin_dir, "plugin has no skills/ folder")
        return claude
    readme_path = os.path.join(plugin_dir, "README.md")
    readme = open(readme_path).read() if os.path.isfile(readme_path) else ""
    if not readme:
        err(plugin_dir, "plugin has no README.md")
    for entry in sorted(os.listdir(skills_root)):
        path = os.path.join(skills_root, entry)
        if os.path.isdir(path):
            check_skill(path)
            if readme and f"(skills/{entry}/SKILL.md)" not in readme:
                err(readme_path, f"no row links skill '{entry}' as (skills/{entry}/SKILL.md)")
    return claude


def check_portable_manifest(plugin_dir, name, claude):
    """The root plugin.json is the portable Agent Plugins manifest. Three
    manifests describing one plugin drift, so the shared fields must agree."""
    path = os.path.join(plugin_dir, "plugin.json")
    if not os.path.isfile(path):
        err(plugin_dir, "missing plugin.json (portable Agent Plugins manifest)")
        return
    portable = load_json(path)
    if not portable:
        return
    if portable.get("$schema") != AGENT_PLUGINS_SCHEMA:
        err(path, f"$schema must be {AGENT_PLUGINS_SCHEMA}")
    if portable.get("name") != name:
        err(path, f"name must be '{name}'")
    for key in ("version", "description"):
        if portable.get(key) != claude.get(key):
            err(path, f"{key} must match .claude-plugin/plugin.json ('{claude.get(key)}')")


def check_marketplaces():
    claude = load_json(os.path.join(ROOT, ".claude-plugin", "marketplace.json")) or {}
    codex = load_json(os.path.join(ROOT, ".agents", "plugins", "marketplace.json")) or {}
    if claude.get("name") != codex.get("name"):
        err(ROOT, "Claude and Codex marketplace names differ")
    claude_plugins = {p["name"]: p["source"] for p in claude.get("plugins", [])}
    claude_descriptions = {p["name"]: p.get("description") for p in claude.get("plugins", [])}
    codex_plugins = {p["name"]: p["source"]["path"] for p in codex.get("plugins", [])}
    if set(claude_plugins) != set(codex_plugins):
        err(ROOT, f"marketplaces list different plugins: {sorted(claude_plugins)} vs {sorted(codex_plugins)}")
    plugins_root = os.path.join(ROOT, "plugins")
    on_disk = {os.path.join(plugins_root, d) for d in os.listdir(plugins_root) if os.path.isdir(os.path.join(plugins_root, d))}
    listed = {os.path.normpath(os.path.join(ROOT, s)) for s in [*claude_plugins.values(), *codex_plugins.values()]}
    for d in sorted(on_disk - listed):
        err(d, "plugin folder is not listed in the marketplaces")
    for name in sorted(set(claude_plugins) & set(codex_plugins)):
        if os.path.normpath(claude_plugins[name]) != os.path.normpath(codex_plugins[name]):
            err(ROOT, f"plugin '{name}' has different sources in the two marketplaces")
    for name, source in {**codex_plugins, **claude_plugins}.items():
        path = os.path.normpath(os.path.join(ROOT, source))
        if not os.path.isdir(path):
            err(ROOT, f"plugin '{name}' source {source} does not exist")
        else:
            manifest = check_plugin(path, name)
            if manifest and name in claude_descriptions and claude_descriptions[name] != manifest.get("description"):
                err(os.path.join(ROOT, ".claude-plugin", "marketplace.json"),
                    f"plugin '{name}' description must match its plugin.json ('{manifest.get('description')}')")


def walk_files():
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in (".git", "node_modules")]
        for f in filenames:
            yield os.path.join(dirpath, f)


def check_no_credits(path):
    rel = os.path.relpath(path, ROOT).split(os.sep)
    if len(rel) < 4 or rel[0] != "plugins" or rel[2] != "skills":
        return
    if os.path.basename(path).upper().startswith("LICENSE"):
        return
    with open(path) as f:
        for n, line in enumerate(f, 1):
            m = CREDIT_RE.search(line)
            if m:
                err(path, f"line {n}: credit or license text ('{m.group(0)}') belongs in the plugin's THIRD_PARTY_NOTICES.md, not a skill file")


SKILL_REF_RE = re.compile(r"<(skill|[a-z0-9]+(?:-[a-z0-9]+)*)>/([A-Za-z0-9_./-]+)")
SENTENCE_SPLIT_RE = re.compile(r"(?<=[.!?;:])\s+|\s*\|\s*")
MIN_SHARED_WORDS = 12


def skill_markdown():
    """Every Markdown file inside a skill folder, as (plugin, skill, path)."""
    for path in walk_files():
        rel = os.path.relpath(path, ROOT).split(os.sep)
        if len(rel) >= 5 and rel[0] == "plugins" and rel[2] == "skills" and path.endswith(".md") \
                and not os.path.basename(path).upper().startswith("LICENSE"):
            yield rel[1], rel[3], path


def check_skill_refs():
    """<ship>/x, <qa>/x, <skill>/x paths a skill names must exist, so a
    dependency on another skill's file can never dangle."""
    for plugin, skill, path in skill_markdown():
        skills_dir = os.path.join(ROOT, "plugins", plugin, "skills")
        with open(path) as f:
            for n, line in enumerate(f, 1):
                for m in SKILL_REF_RE.finditer(line):
                    target_skill = skill if m.group(1) == "skill" else m.group(1)
                    target_dir = os.path.join(skills_dir, target_skill)
                    if m.group(1) != "skill" and not os.path.isdir(target_dir):
                        continue  # <run>/, <worktree>/ and other placeholders
                    rel = m.group(2).rstrip(".,:;")
                    if not os.path.exists(os.path.join(target_dir, rel)):
                        err(path, f"line {n}: <{m.group(1)}>/{rel} does not exist")


def check_duplicate_prose():
    """A procedure has one owner. The same long sentence in two skill files
    means it was copied, and copies drift: point to the owner instead."""
    seen = {}
    for plugin, skill, path in skill_markdown():
        if f"{os.sep}templates{os.sep}" in path:
            continue  # skeletons to fill in, not procedures
        with open(path) as f:
            text = f.read()
        text = re.sub(r"^---\n.*?\n---\n", "", text, flags=re.S)
        for chunk in SENTENCE_SPLIT_RE.split(text.replace("\n", " ")):
            norm = re.sub(r"[`*_]", "", chunk.lower())
            norm = re.sub(r"\s+", " ", norm).strip(" .,:;-—")
            if len(norm.split()) < MIN_SHARED_WORDS:
                continue
            seen.setdefault((plugin, norm), set()).add(path)
    for (plugin, norm), paths in sorted(seen.items()):
        if len(paths) > 1:
            first, *rest = sorted(paths)
            for p in rest:
                err(p, f"repeats a sentence from {os.path.relpath(first, ROOT)}: \"{norm[:90]}…\" — keep it in one file and point to it")


USAGE_RE = re.compile(r"usage: ([a-z0-9-]+\.sh) (.*?)['\"]?\s*(?:>&2|\}|$)", re.M)
PHASES_DECL_RE = re.compile(r"this skill's phases: `([a-z ]+)`")
PHASE_ORDER_RE = re.compile(r"^\s*([a-z-]+)\)\s+echo \"([a-z ]+)\"", re.M)


def script_subcommands():
    """{script name: set of subcommands} from each script's usage line:
    `name <a|b|c> …` or `name a … | b …`. Scripts without subcommands are left out."""
    subs = {}
    for path in walk_files():
        if not path.endswith(".sh") or f"{os.sep}scripts{os.sep}" not in path or not path.startswith(os.path.join(ROOT, "plugins")):
            continue
        with open(path) as f:
            m = USAGE_RE.search(f.read())
        if not m:
            continue
        name, rest = m.groups()
        alt = re.match(r"<([a-z-]+(?:\|[a-z-]+)+)>", rest)
        if alt:
            words = alt.group(1).split("|")
        else:
            words = [part.split()[0] for part in rest.split(" | ") if part.split()] if " | " in rest else []
        words = [w for w in words if re.fullmatch(r"[a-z][a-z-]*", w)]
        if words:
            subs[name] = set(words)
    return subs


def check_script_refs():
    """Prose names only subcommands a script has, and a SKILL.md that lists
    its phases lists the ones check.sh ready walks."""
    subs = script_subcommands()
    ref_re = re.compile(r"\b(" + "|".join(re.escape(n) for n in subs) + r") ([a-z][a-z-]*)") if subs else None
    for plugin, skill, path in skill_markdown():
        with open(path) as f:
            for n, line in enumerate(f, 1):
                for name, word in (ref_re.findall(line) if ref_re else []):
                    if word not in subs[name]:
                        err(path, f"line {n}: {name} has no subcommand '{word}' (has: {' '.join(sorted(subs[name]))})")
    for check_sh in [p for p in walk_files() if os.path.basename(p) == "check.sh" and f"{os.sep}scripts{os.sep}" in p]:
        with open(check_sh) as f:
            orders = dict(PHASE_ORDER_RE.findall(f.read()))
        skills_dir = os.path.dirname(os.path.dirname(os.path.dirname(check_sh)))
        for skill, order in orders.items():
            skill_md = os.path.join(skills_dir, skill, "SKILL.md")
            if not os.path.isfile(skill_md):
                err(check_sh, f"phase order for '{skill}', which is not a skill beside it")
                continue
            with open(skill_md) as f:
                for n, line in enumerate(f, 1):
                    for declared in PHASES_DECL_RE.findall(line):
                        if declared.split() != order.split():
                            err(skill_md, f"line {n}: phases `{declared}` differ from check.sh's `{order}`")


def main():
    check_marketplaces()
    check_skill_refs()
    check_script_refs()
    check_duplicate_prose()
    for path in walk_files():
        base = os.path.basename(path)
        if base == ".DS_Store":
            err(path, "remove .DS_Store")
        elif path.endswith(".json"):
            load_json(path)
        elif path.endswith(".md"):
            check_links(path)
            check_no_credits(path)
        elif path.endswith(".sh"):
            if not os.access(path, os.X_OK):
                err(path, "shell script is not executable")
            r = subprocess.run(["bash", "-n", path], capture_output=True, text=True)
            if r.returncode:
                err(path, f"bash syntax error: {r.stderr.strip()}")
    for e in errors:
        print(e)
    print(f"{'FAIL' if errors else 'OK'}: {len(errors)} problem(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())

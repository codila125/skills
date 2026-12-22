#!/usr/bin/env bash
# scripts/validate.py and scripts/check-version-bump.py: each rule fails on the
# mistake it exists for, with an ERROR line that names it.
. "$(dirname "$0")/../lib.sh"

# copy: a fresh copy of the tracked repo, printed as its path.
copy() {
  local dir
  dir=$(fixture)
  (cd "$REPO" && git ls-files -z | xargs -0 tar -cf -) | (cd "$dir" && tar -xf -)
  rm -rf "$dir/evidence"
  printf '%s\n' "$dir"
}
validate() { run 30 python3 "$REPO/scripts/validate.py" "$1"; }
set_manifest() {   # set_manifest <repo> <manifest> <key> <value>
  sed -i.bak "s/\"$3\": \"[^\"]*\"/\"$3\": \"$4\"/" "$1/plugins/engineering/$2"
  rm "$1/plugins/engineering/$2.bak"
}
E="plugins/engineering/skills"

c=$(copy); validate "$c"
check "validate: the repo as committed is clean" 0 'OK: 0 problem'

c=$(copy); sed -i.bak 's/^name: qa$/name: q-a/' "$c/$E/qa/SKILL.md"; rm "$c/$E/qa/SKILL.md.bak"; validate "$c"
check "validate: frontmatter name must equal the folder" 1 "frontmatter name 'q-a' must equal folder name 'qa'"

c=$(copy); rm "$c/$E/qa/agents/openai.yaml"; validate "$c"
check "validate: every skill has agents/openai.yaml" 1 'missing agents/openai.yaml'

c=$(copy); sed -i.bak 's/^disable-model-invocation: true$/disable-model-invocataion: true/' "$c/$E/qa/SKILL.md"; rm "$c/$E/qa/SKILL.md.bak"; validate "$c"
check "validate: a misspelled frontmatter key is an error" 1 "unknown frontmatter key 'disable-model-invocataion'"

c=$(copy); pad=$(printf 'x%.0s' {1..501}); sed -i.bak "s/^compatibility: .*/compatibility: $pad/" "$c/$E/qa/SKILL.md"; rm "$c/$E/qa/SKILL.md.bak"; validate "$c"
check "validate: compatibility stays inside the spec's 500 chars" 1 'compatibility is 501 chars'

c=$(copy); sed -i.bak '/^  default_prompt:/d' "$c/$E/qa/agents/openai.yaml"; rm "$c/$E/qa/agents/openai.yaml.bak"; validate "$c"
check "validate: openai.yaml names every interface key" 1 'interface.default_prompt is missing'

c=$(copy); sed -i.bak 's/^  default_prompt: .*/  default_prompt: "Use $ship to do this."/' "$c/$E/qa/agents/openai.yaml"; rm "$c/$E/qa/agents/openai.yaml.bak"; validate "$c"
check "validate: openai.yaml's prompt names its own skill" 1 'interface.default_prompt must name the skill as \$qa'

c=$(copy); sed -i.bak '/allow_implicit_invocation/d' "$c/$E/qa/agents/openai.yaml"; rm "$c/$E/qa/agents/openai.yaml.bak"; validate "$c"
check "validate: a user-only skill is user-only in Codex too" 1 'qa/agents/openai.yaml: policy.allow_implicit_invocation: false must be set exactly when'

c=$(copy); printf 'policy:\n  allow_implicit_invocation: false\n' >> "$c/plugins/learning/skills/socratic-tutor/agents/openai.yaml"; validate "$c"
check "validate: a skill the model may start is not user-only in Codex" 1 'socratic-tutor/agents/openai.yaml: policy.allow_implicit_invocation: false must be set exactly when'

c=$(copy); printf '\nRead `<ship>/references/nope.md`.\n' >> "$c/$E/qa/SKILL.md"; validate "$c"
check "validate: a <skill>/ path must exist" 1 '<ship>/references/nope.md does not exist'

c=$(copy); printf '\nAdapted from someone else.\n' >> "$c/$E/qa/SKILL.md"; validate "$c"
check "validate: credit text stays out of skill files" 1 "credit or license text \('Adapted from'\)"

c=$(copy)
sentence='The orchestrator reads every gate log by name before it sends any fix prompt to a builder.'
printf '\n%s\n' "$sentence" >> "$c/$E/qa/SKILL.md"; printf '\n%s\n' "$sentence" >> "$c/$E/ship/SKILL.md"; validate "$c"
check "validate: a long sentence lives in one skill file" 1 'repeats a sentence from'

c=$(copy); printf '\nRun `check.sh frobnicate <run>`.\n' >> "$c/$E/qa/SKILL.md"; validate "$c"
check "validate: prose names only real check.sh subcommands" 1 "check.sh has no subcommand 'frobnicate'"

c=$(copy); printf '\nThen `run-folder.sh delete .qa x`.\n' >> "$c/$E/qa/SKILL.md"; validate "$c"
check "validate: … and real run-folder.sh subcommands" 1 "run-folder.sh has no subcommand 'delete'"

c=$(copy); sed -i.bak "s/this skill's phases: \`intake plan execute report\`/this skill's phases: \`intake execute plan report\`/" "$c/$E/qa/SKILL.md"; validate "$c"
check "validate: a SKILL.md phase list matches check.sh" 1 'phases `intake execute plan report` differ'

c=$(copy); printf '{' > "$c/$E/qa/templates/state.json"; validate "$c"
check "validate: JSON files parse" 1 'invalid JSON'

c=$(copy); printf '{"' > "$c/plugins/engineering/plugin.json"; validate "$c"
check "validate: the portable manifest parses" 1 'invalid JSON'

c=$(copy); rm "$c/plugins/engineering/plugin.json"; validate "$c"
check "validate: every plugin has a portable plugin.json" 1 'missing plugin.json \(portable Agent Plugins manifest\)'

c=$(copy); sed -i.bak 's/"version": "[^"]*"/"version": "0.0.1"/' "$c/plugins/engineering/plugin.json"; rm "$c/plugins/engineering/plugin.json.bak"; validate "$c"
check "validate: the portable manifest's version matches the others" 1 "engineering/plugin.json.*version must match .claude-plugin/plugin.json"

c=$(copy); sed -i.bak 's/^disable-model-invocation: true$/model: opus/' "$c/$E/qa/SKILL.md"; rm "$c/$E/qa/SKILL.md.bak"; validate "$c"
check "validate: a Claude-only key past disable-model-invocation is an error" 1 "unknown frontmatter key 'model'"

c=$(copy); set_manifest "$c" .codex-plugin/plugin.json version 0.0.1; validate "$c"
check "validate: the Codex manifest's version matches the Claude one" 1 "engineering/.codex-plugin/plugin.json: version must match"

c=$(copy); set_manifest "$c" .codex-plugin/plugin.json description elsewhere; validate "$c"
check "validate: … and its description" 1 "engineering/.codex-plugin/plugin.json: description must match"

c=$(copy); sed -i.bak '/(skills\/qa\/SKILL.md)/d' "$c/plugins/engineering/README.md"; rm "$c/plugins/engineering/README.md.bak"; validate "$c"
check "validate: every skill has a row in its plugin README" 1 "no row links skill 'qa'"

c=$(copy); sed -i.bak 's/"description": "Take a request/"description": "Make a request/' "$c/.claude-plugin/marketplace.json"; rm "$c/.claude-plugin/marketplace.json.bak"; validate "$c"
check "validate: a marketplace description matches its plugin's manifest" 1 "plugin 'codila125-engineering' description must match its plugin.json"

c=$(copy); chmod -x "$c/$E/ship/scripts/gate.sh"; validate "$c"
check "validate: scripts are executable" 1 'gate.sh: shell script is not executable'

# check-version-bump.py diffs HEAD against a base ref in its own repo.
bump_repo() {
  local dir
  dir=$(copy)
  git -C "$dir" init -q
  git -C "$dir" add -A
  git -C "$dir" -c user.name=t -c user.email=t@t commit -qm base
  git -C "$dir" tag base
  printf '%s\n' "$dir"
}
commit() { git -C "$1" add -A && git -C "$1" -c user.name=t -c user.email=t@t commit -qm change; }
set_version() {   # set_version <repo> <manifest> <version>
  sed -i.bak "s/\"version\": \"[^\"]*\"/\"version\": \"$3\"/" "$1/plugins/engineering/$2"
  rm "$1/plugins/engineering/$2.bak"
}
bump() { run 30 python3 "$1/scripts/check-version-bump.py" base; }

r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"; commit "$r"; bump "$r"
check "version-bump: a skill change without a bump fails" 1 'plugins/engineering: 1 file\(s\) changed but version is still'

r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"
set_version "$r" .claude-plugin/plugin.json 99.0.0; set_version "$r" .codex-plugin/plugin.json 99.0.0; set_version "$r" plugin.json 99.0.0; commit "$r"; bump "$r"
check "version-bump: a bump in all three manifests passes" 0 'ok plugins/engineering: .* -> 99.0.0'

r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"
set_version "$r" .claude-plugin/plugin.json 99.0.0; set_version "$r" .codex-plugin/plugin.json 99.0.0; commit "$r"; bump "$r"
check "version-bump: a portable manifest left behind fails" 1 'manifests disagree'

r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"
set_version "$r" .claude-plugin/plugin.json 99.0.0; commit "$r"; bump "$r"
check "version-bump: manifests that disagree fail" 1 'manifests disagree'

r=$(bump_repo); printf '\nx\n' >> "$r/plugins/engineering/README.md"; commit "$r"; bump "$r"
check "version-bump: a README-only change needs no bump" 0

r=$(bump_repo); run 30 python3 "$r/scripts/check-version-bump.py" nope
check "version-bump: an unknown base ref is a usage error" 2 'base ref nope not found'

# check-version-bump.py saw only commits, so a change not yet committed passed,
# and a missing manifest or a non-numeric version raised a traceback.
r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"; bump "$r"
check "version-bump: an unstaged change without a bump fails" 1 'plugins/engineering: 1 file\(s\) changed but version is still'
r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"; git -C "$r" add -A; bump "$r"
check "version-bump: a staged change without a bump fails" 1 'raise it in all three manifests'
r=$(bump_repo); printf 'x\n' > "$r/$E/qa/new.md"; bump "$r"
check "version-bump: an untracked file without a bump fails" 1 '1 file\(s\) changed but version is still'
r=$(bump_repo); rm "$r/plugins/engineering/plugin.json"; bump "$r"
check "version-bump: a missing manifest is an ERROR line" 1 '^ERROR plugins/engineering/plugin.json: manifest missing'
run 30 bash -c "python3 '$r/scripts/check-version-bump.py' base 2>&1 | grep -c Traceback"
check "version-bump: … not a traceback" 1 '^0$'
r=$(bump_repo); printf '\nx\n' >> "$r/$E/qa/SKILL.md"
set_version "$r" .claude-plugin/plugin.json 2.x; set_version "$r" .codex-plugin/plugin.json 2.x; set_version "$r" plugin.json 2.x; bump "$r"
check "version-bump: a non-numeric version is an ERROR line" 1 "^ERROR .*version '2.x' is not numeric"

finish

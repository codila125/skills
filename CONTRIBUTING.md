# Contributing

Open an issue with one of the templates before a large change, so we can agree
on the approach first. Report security problems privately, as
[SECURITY.md](SECURITY.md) describes. Everyone taking part follows the
[code of conduct](CODE_OF_CONDUCT.md).

Pull requests use the template in `.github/pull_request_template.md`. Merges are
rebase-only, `main` keeps a linear history, every review conversation must be
resolved, and all CI checks must pass. Dependabot opens a weekly PR that updates
the commit-pinned GitHub Actions.

## Add a skill to an existing plugin

1. Create `plugins/<plugin>/skills/<skill-name>/SKILL.md`. Use a lowercase,
   hyphenated folder name, and put the same name in the frontmatter:

   ```markdown
   ---
   name: <skill-name>
   description: What the skill does and when to use it (1024 characters max).
   ---
   ```

2. Add `plugins/<plugin>/skills/<skill-name>/agents/openai.yaml` for Codex.
   `scripts/validate.py` checks all three keys, and that `default_prompt` names
   the skill as `$<skill-name>`:

   ```yaml
   interface:
     display_name: "Skill Name"
     short_description: "One line"
     default_prompt: "Use $<skill-name> to ..."
   ```

   A skill that sets `disable-model-invocation: true` also needs Codex's version
   of it here, and `scripts/validate.py` fails when only one is set:

   ```yaml
   policy:
     allow_implicit_invocation: false
   ```

3. Add a row for the skill to the plugin's README.

Frontmatter keys come from two lists, and `scripts/validate.py` fails on any other
key, so a misspelled one cannot be ignored silently at runtime:

- **The [Agent Skills](https://agentskills.io) spec**: `name`, `description`,
  `license`, `compatibility` (500 characters max), `metadata`, `allowed-tools`.
- **Claude Code**, documented in its skill reference: `when_to_use`,
  `argument-hint`, `arguments`, `disable-model-invocation`, `user-invocable`,
  `disallowed-tools`, `model`, `effort`, `context`, `agent`, `background`,
  `hooks`, `paths`, `shell`.

A skill that uses a Claude Code key is not uploadable to claude.ai, the Skills API,
or `package_skill.py`, which accept the spec's fields only: the four orchestrators
need `disable-model-invocation`, so they ship as plugins.
`uvx --from skills-ref agentskills validate <skill-folder>` is the reference check.
It reports the Claude Code keys as unexpected, by design.

## What goes in a skill folder

Skill files hold instructions for the agent and nothing else. Credits, sources,
licenses, and change history go in the plugin's `THIRD_PARTY_NOTICES.md`, with
full license texts in the plugin's `licenses/` folder. `scripts/validate.py`
fails on credit or license wording in a skill's Markdown. The one exception is a
skill copied unchanged from elsewhere, which keeps its own `LICENSE.md` beside it.

Procedure files in `skills/<skill>/references/`:

- **Procedures only.** A body template belongs in `templates/`; a rule that fits
  in one sentence belongs in `SKILL.md`. Keep every file under ~55 lines.
- **One source of truth.** The phase says *when* to read a file; the file says
  *how*. Never repeat a procedure in two places.
- **Adapted, not mirrored.** When a source changes upstream, take the idea, not
  the diff, and update `THIRD_PARTY_NOTICES.md` if what was taken changes.

## Add a plugin

1. Create `plugins/<plugin>/` with a `skills/` folder.
2. Add three manifests that agree on `name`, `version`, and `description`, so no
   host keeps a stale copy:
   - `plugin.json`, the portable [Agent Plugins](https://agent-plugins.org)
     manifest: it sets `"$schema": "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"`
     and `"skills": "./skills/"`.
   - `.claude-plugin/plugin.json` and `.codex-plugin/plugin.json`.

   Copy all three from `plugins/engineering/` and edit. `scripts/validate.py`
   fails when they disagree, and `scripts/check-version-bump.py` requires all
   three to move together.
3. List the plugin in **both** `.claude-plugin/marketplace.json` and
   `.agents/plugins/marketplace.json`, with a `description`, `displayName`, and
   `tags` so `/plugin` has something to show.
4. Add a row for the plugin to the root README.

## Before you push

```sh
scripts/ci.sh
```

It runs every check CI runs: `validate.py`, shellcheck at warning level,
actionlint on the workflows, the
script and template-contract tests (on macOS also under the bash 3.2 the skills
promise to support), the version bump check below, and `claude plugin validate`.
`scripts/ci.sh <step>` runs one step. CI calls the same script, one step per job,
on pinned runner images and the shellcheck and actionlint versions `ci.sh` names. To block
merging when a check fails, mark the `Validate skills` jobs as required status
checks in the branch protection rule for `main`.

## Script tests

Every gate script in a skill gets tests in `tests/<skill>/test-<script>.sh`: build
a run folder with `fixture`, call the script through `run <seconds> …` (a hang
becomes a failure, not a stuck job), and assert with `check`. See
[`tests/lib.sh`](tests/lib.sh). A bug fix lands with the test that failed before it.

## Skills that depend on each other

Each skill does one job and can be called on its own, but a job has exactly one
owner, and other skills point to the owner instead of keeping a copy:

| Owner | Owns |
|-------|------|
| `ship` | orchestration (`ORCHESTRATION.md`), crew policy (`CREW.md`), worktree layout, `scripts/`, `references/`, the shared templates |
| `qa` | the QA roles and the `test-plan` and `qa-report` templates |
| `code-review` | the reviewer roles, the review procedure, the lead-judge step, and the `review` template |

A skill names another skill's file as `<ship>/…`, `<qa>/…`, or `<code-review>/…` and says so in its
`compatibility` line. `scripts/validate.py` fails when such a path does not
exist, and when a sentence of a dozen words or more appears in two skill files
(templates aside). Fix that by keeping the sentence in its owner and pointing to
it.

## Releasing

Raise `version` in all three plugin manifests when a plugin's behaviour changes.
Claude Code uses this version to decide whether installed copies need an update.
`scripts/check-version-bump.py <base>` enforces it on pull requests: any change
under `plugins/<plugin>/` other than its README needs a higher, matching version
in all three manifests.

# tokenmaxxing

Agent skills that trade tokens for quality. Packaged as the `tm` Claude Code plugin,
served from this repo as the `tokenmaxxing` marketplace, and installable directly for
Codex and Kimi Code.

## Layout

```
.claude-plugin/marketplace.json   # marketplace manifest (repo = marketplace)
tm/                               # the "tm" plugin
├── .claude-plugin/plugin.json    # plugin manifest, "name": "tm"
└── skills/<name>/
    ├── SKILL.md                  # frontmatter + instructions (all hosts)
    └── agents/openai.yaml        # Codex metadata and invocation policy
scripts/skills.sh                 # symlink installer (Bash 3.2+, no Python)
scripts/validate.sh               # manifest + frontmatter checks
scripts/new-skill.sh              # scaffolder behind `make new`
install.sh                        # curl | bash bootstrap
tests/                            # installer and validator tests
```

## What belongs here

A skill belongs here when it gets a better result by spending more compute than a
single pass: independent parallel attempts, verification by someone other than the
author, adversarial review, deeper research, loops that iterate until checks pass.
Each skill states where its extra tokens go, what the user gets for them, and what
stops it.

## Conventions

- One directory per skill, `tm/skills/<name>/`, in kebab-case. The frontmatter
  `name:` equals the directory name and is **bare**: the plugin adds the prefix, so
  plugin `tm` + skill `best-of-n` gives `/tm:best-of-n`. Writing `name: tm:best-of-n`
  would give `/tm:tm:best-of-n`.
- Skills are **manual-only by default**, because they multiply token spend and should
  never fire on their own. A manual skill sets `disable-model-invocation: true` (Claude, Kimi)
  and `policy.allow_implicit_invocation: false` in `agents/openai.yaml` (Codex), and
  starts its description with `MANUAL TRIGGER ONLY:`. `make validate` fails if the
  two flags disagree. Make a skill model-invocable only when it is cheap or the
  request itself asks for the extra spend.
- Portable instructions: describe capabilities ("run in parallel subagents when the
  host has them, otherwise sequentially"), not one host's tool names. Keep the
  "Agent compatibility" section the scaffold generates.
- Bundled files resolve relative to the skill's `SKILL.md` (follow symlinks).
  Runtime output never goes inside the skill directory: use `${CLAUDE_PLUGIN_DATA}`
  under the Claude plugin, otherwise `${XDG_DATA_HOME:-~/.local/share}/tokenmaxxing/<skill>`.
  Never hardcode `~/.claude/skills/...`, which exists only on the symlink install.
- Limits checked by `make validate`: name is `[a-z0-9-]`, at most 64 characters;
  description is present, at most 1024 characters, and free of `TODO`.

## Workflow

```bash
make new NAME=my-skill          # scaffold a manual-only skill (AUTO=1 for model-invocable)
make validate                   # manifests, versions, frontmatter (needs jq)
make test                       # validate + validator and installer tests (needs jq, git)
make lint                       # shellcheck
make install SKILLS=my-skill    # symlink into ~/.claude/skills; try it as /my-skill
```

When adding or changing a skill: add it to the table in `README.md`, and bump
`version` in both `.claude-plugin/marketplace.json` and `tm/.claude-plugin/plugin.json`
(validate requires them to match) so existing plugin installs pick up the change.

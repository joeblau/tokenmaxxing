<h1 align="center">tokenmaxxing</h1>

<p align="center">
  <strong>Agent skills that trade tokens for quality.</strong><br>
  Compare solutions, verify findings, and benchmark changes with Claude Code, Codex, and Kimi Code.
</p>

## Skills

Skills run only when you ask.

| Skill | What it does |
| --- | --- |
| [invariant](tm/skills/invariant/SKILL.md) | Traces reads and writes to find assumptions the code never checks. |
| [hindsight](tm/skills/hindsight/SKILL.md) | Replays recent bugs against alternative designs and ranks changes by bugs prevented. |
| [cracked](tm/skills/cracked/SKILL.md) | Profiles a real workload and benchmarks prototypes in search of a 10× speedup. |

## Install

### Local skills

Requires Git and Bash on macOS, Linux, or WSL.

```bash
curl -fsSL https://raw.githubusercontent.com/joeblau/tokenmaxxing/main/install.sh | bash
```

This installs all skills for Claude Code in `~/.claude/skills` and for Codex and Kimi Code in `~/.agents/skills`. Restart your agent if the skills don't appear.

To choose an agent or install selected skills, use `--agent` and append skill names:

```bash
curl -fsSL https://raw.githubusercontent.com/joeblau/tokenmaxxing/main/install.sh | bash -s -- --agent codex invariant cracked
```

Available agents are `claude`, `codex`, `shared`, `kimi`, and `all` (default). Codex and `shared` use `~/.agents/skills`; Kimi Code uses `$KIMI_CODE_HOME/skills`, defaulting to `~/.kimi-code/skills`.

Rerun the installer to update. Keep the checkout in place because the skill links point to it. To uninstall:

```bash
bash "${XDG_DATA_HOME:-$HOME/.local/share}/tokenmaxxing/repo/scripts/skills.sh" uninstall --agent all
```

### Claude Code plugin

```text
/plugin marketplace add joeblau/tokenmaxxing
/plugin install tm@tokenmaxxing
```

Skip the local Claude Code install when using the plugin to avoid duplicate skills.

### From a Git clone

```bash
git clone https://github.com/joeblau/tokenmaxxing.git
cd tokenmaxxing
make install-all
```

Use `make install` for Claude Code or `make install AGENT=shared` for Codex and Kimi Code. Add `SKILLS=invariant` to install one skill. The same options work with `make list`, `make check`, and `make uninstall`.

## Usage

Use your agent's prefix with any skill name.

| Agent | Example |
| --- | --- |
| Claude Code (local) | `/invariant src/billing` |
| Claude Code (plugin) | `/tm:hindsight 30d src/billing` |
| Codex | `$invariant src/billing` |
| Kimi Code | `/skill:cracked npm run benchmark:billing` |

`invariant` and `hindsight` are read-only. `cracked` keeps its optimizations on a separate branch.

## Add a skill

```bash
make new NAME=deep-review
```

New skills require explicit invocation by default. Append `AUTO=1` to allow automatic invocation.

1. Replace the placeholders in `tm/skills/deep-review/` using the [authoring guidelines](AGENTS.md).
2. Add the skill to the table above and bump the [marketplace](.claude-plugin/marketplace.json) and [plugin](tm/.claude-plugin/plugin.json) versions together.
3. Run `make test` (requires Git and `jq`).
4. Run `make install SKILLS=deep-review` and try `/deep-review` in Claude Code.

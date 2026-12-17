# tokenmaxxing

**Agent skills that trade tokens for quality.** Available for Claude Code, Codex, and Kimi Code.

Skills run only when you ask. They spend extra tokens to compare solutions,
verify findings, or benchmark changes.

## Skills

| Skill | How it works | What you get |
| --- | --- | --- |
| [best-of-n](tm/skills/best-of-n/SKILL.md) | Scores independent attempts against the same criteria. | The best solution and a scorecard showing why it won. |
| [invariant](tm/skills/invariant/SKILL.md) | Traces reads and writes to find assumptions the code never checks. | Ranked findings with failure scenarios and suggested fixes. |
| [hindsight](tm/skills/hindsight/SKILL.md) | Replays recent bugs against alternative designs. | Design changes ranked by bugs prevented, with costs and first steps. |
| [cracked](tm/skills/cracked/SKILL.md) | Profiles a real workload and benchmarks prototypes to look for a 10× speedup. | Measured gains, correctness checks, and remaining bottlenecks. |

## Install

### Local skills

Requires Git and Bash on macOS, Linux, or WSL.

```bash
curl -fsSL https://raw.githubusercontent.com/joeblau/tokenmaxxing/main/install.sh | bash
```

This links all skills into `~/.claude/skills` for Claude Code and `~/.agents/skills`
for Codex and Kimi Code. Restart your agent if the skills don't appear.

<details>
<summary>Choose an agent or install selected skills</summary>

Use `--agent` to choose a destination and append skill names to install a subset.

```bash
curl -fsSL https://raw.githubusercontent.com/joeblau/tokenmaxxing/main/install.sh | bash -s -- --agent codex best-of-n
```

- `claude` uses `~/.claude/skills`.
- `codex` and `shared` use `~/.agents/skills`.
- `all` (default) uses both directories.
- `kimi` uses `$KIMI_CODE_HOME/skills` or defaults to `~/.kimi-code/skills`.

</details>

<details>
<summary>Update, customize, or uninstall</summary>

To **update**, rerun the install command. The installer only fast-forwards a clean
`main` branch with the expected origin. It preserves local edits and unpublished commits.

**Keep the checkout in place.** The skill links point into `~/.local/share/tokenmaxxing/repo`
or `$XDG_DATA_HOME/tokenmaxxing/repo`. To override the location or source, set
`TOKENMAXXING_INSTALL_DIR` or `TOKENMAXXING_REPO_URL` on the `bash` side of the pipe.

To **uninstall**, remove the links with the command below. Adjust the path and
`--agent` to match your installation.

```bash
bash "${XDG_DATA_HOME:-$HOME/.local/share}/tokenmaxxing/repo/scripts/skills.sh" uninstall --agent all
```

</details>

<details>
<summary>Install from a Git clone</summary>

```bash
git clone https://github.com/joeblau/tokenmaxxing.git
cd tokenmaxxing
```

| Command | Destination |
| --- | --- |
| `make install` | Claude Code |
| `make install AGENT=shared` | Codex and Kimi Code |
| `make install-all` | All three agents |
| `make install SKILLS=best-of-n` | Only `best-of-n` for Claude Code |

The installer checks for conflicts before creating any symlinks. Use the same
`AGENT` and `SKILLS` values with `make list`, `make check`, or `make uninstall`.
For `make install-all`, use `AGENT=all`. Uninstall removes only links to this clone.

</details>

### Claude Code plugin

If you prefer the `tm` plugin, skip the local Claude Code install to avoid duplicate skills.

```text
/plugin marketplace add joeblau/tokenmaxxing
/plugin install tm@tokenmaxxing
```

## Usage

Use your agent's prefix with any skill name.

| Agent | Example |
| --- | --- |
| Claude Code (local) | `/invariant src/billing` |
| Claude Code (plugin) | `/tm:hindsight 30d src/billing` |
| Codex | `$best-of-n 3 Fix duplicate invoices on retry` |
| Kimi Code | `/skill:cracked npm run benchmark:billing` |

`invariant` and `hindsight` are read-only. `cracked` keeps its optimizations on a
separate branch. For code changes, `best-of-n` applies the winning result to your
working tree and leaves it uncommitted.

## Add a skill

New skills require explicit invocation by default. Append `AUTO=1` to allow automatic invocation.

```bash
make new NAME=deep-review
```

1. Replace the placeholders in `tm/skills/deep-review/` using the [authoring guidelines](AGENTS.md).
2. Add a row to the [skills table](#skills). Bump the version in the [marketplace](.claude-plugin/marketplace.json) and [plugin](tm/.claude-plugin/plugin.json) manifests together.
3. Run `make test` (requires Git and `jq`).
4. Run `make install SKILLS=deep-review` and try `/deep-review` in Claude Code.

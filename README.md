# tokenmaxxing

Agent skills that trade tokens for quality. Each one deliberately spends more compute
than a single pass would, through parallel attempts, independent verification and
deeper iteration, and says what you get in return. The same source tree works in
Claude Code, Codex, and Kimi Code.

Every skill is **opt-in**: none of them fires on its own, because each multiplies token
spend. You invoke them by name.

## Skills

| Skill | What it spends tokens on | Claude local | Claude plugin | Codex | Kimi Code |
|---|---|---|---|---|---|
| [invariant](tm/skills/invariant/SKILL.md) | Every file read in full, every writer and reader of important state traced, each candidate disproved or confirmed by a separate verifier, and gap rounds until few new findings appear; finds the invariants the app relies on but doesn't enforce | `/invariant` | `/tm:invariant` | `$invariant` | `/skill:invariant` |
| [hindsight](tm/skills/hindsight/SKILL.md) | Every commit in the window read and each fix traced back to the design choice that allowed it; competing from-scratch redesigns, with every bug replayed against each one; finds the architecture or feature changes that would have made last week's bugs impossible | `/hindsight` | `/tm:hindsight` | `$hindsight` | `/skill:hindsight` |
| [cracked](tm/skills/cracked/SKILL.md) | Benchmarks the real workload and profiles where the time goes, sends hunters after every kind of 10x win, prototypes candidates in parallel worktrees, measures each one and checks it gives the same answers, then re-profiles until it reaches 10x or hits a wall | `/cracked` | `/tm:cracked` | `$cracked` | `/skill:cracked` |
| [best-of-n](tm/skills/best-of-n/SKILL.md) | N isolated attempts at one task, verified and judged against criteria set in advance; the winner ships with the best parts of the rest | `/best-of-n` | `/tm:best-of-n` | `$best-of-n` | `/skill:best-of-n` |

## Install

### One command (macOS, Linux, or WSL)

```bash
curl -fsSL https://raw.githubusercontent.com/joeblau/tokenmaxxing/main/install.sh | bash
```

This clones a managed checkout to `~/.local/share/tokenmaxxing/repo` (or
`$XDG_DATA_HOME/tokenmaxxing/repo`) and links every skill into `~/.claude/skills`
(Claude Code) and `~/.agents/skills` (Codex and Kimi Code). It needs only Git and Bash.
Re-run it to update. It fast-forwards only a clean `main` checkout from the expected
origin. Local edits, local commits, and skills installed from other sources are left alone and
reported. Keep the checkout, because the links point into it.

Choose an agent or a subset of skills:

```bash
curl -fsSL https://raw.githubusercontent.com/joeblau/tokenmaxxing/main/install.sh | bash -s -- --agent codex best-of-n
```

`TOKENMAXXING_INSTALL_DIR` overrides the checkout location, and `TOKENMAXXING_REPO_URL`
overrides the source repository. Set them on the `bash` process when piping. Remove
the links with `bash ~/.local/share/tokenmaxxing/repo/scripts/skills.sh uninstall --agent all`.

### Claude Code plugin

```
/plugin marketplace add joeblau/tokenmaxxing
/plugin install tm@tokenmaxxing
```

This installs the skills under `/tm:<skill>`. Use either the plugin or the local
links, not both, or every skill appears twice.

### From a clone

```bash
git clone https://github.com/joeblau/tokenmaxxing.git && cd tokenmaxxing
make install                    # ~/.claude/skills (default AGENT=claude)
make install AGENT=shared       # ~/.agents/skills: Codex and Kimi Code
make install-all                # both
make install SKILLS=best-of-n   # a subset; also works with uninstall/check/list
```

Installs are symlinks to the clone. They never overwrite an existing path, and they stop
before linking anything if one conflicts. `make uninstall` removes only links that point
into this checkout. Restart the agent if new skills don't appear.

## Add a skill

```bash
make new NAME=deep-review       # manual-only scaffold; AUTO=1 for model-invocable
$EDITOR tm/skills/deep-review/SKILL.md
make test                       # validate + tests (needs jq and git)
make install SKILLS=deep-review # try it locally as /deep-review
```

`make validate` fails until every `TODO` in the description is replaced. Then add the
skill to the table above and bump `version` in both manifests. Conventions for writing
skills are in [AGENTS.md](AGENTS.md).

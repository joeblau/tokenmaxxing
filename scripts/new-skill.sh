#!/usr/bin/env bash
# Scaffold a skill in tm/skills/<name>. Skills are manual-only unless --auto is given.
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }
usage() { printf '%s\n' 'Usage: new-skill.sh [--auto] <name>   (name: kebab-case, e.g. deep-review)'; }

main() {
  local root auto=false name='' dir title
  root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --auto) auto=true; shift ;;
      --help|-h) usage; return ;;
      -*) usage; fail "Unknown option: $1" ;;
      *) [[ -z "$name" ]] || fail "Only one name allowed"; name="$1"; shift ;;
    esac
  done
  [[ -n "$name" ]] || { usage; exit 1; }
  if [[ ! "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ || ${#name} -gt 64 ]]; then
    fail "Invalid skill name: $name (kebab-case [a-z0-9-], at most 64 characters, no tm: prefix)"
  fi
  dir="$root/tm/skills/$name"
  [[ ! -e "$dir" ]] || fail "Already exists: $dir"
  title="$(awk -F- '{ for (i = 1; i <= NF; i++) $i = toupper(substr($i, 1, 1)) substr($i, 2) } 1' OFS=' ' <<<"$name")"

  mkdir -p "$dir/agents"
  {
    printf -- '---\nname: %s\ndescription: |\n' "$name"
    if [[ "$auto" == true ]]; then
      printf '  TODO: Say what this skill does, what extra compute it spends, and when to use it.\n'
    else
      printf '  MANUAL TRIGGER ONLY: use when the user explicitly invokes %s through their agent'"'"'s skill command or asks to run this skill.\n' "$name"
      printf '  TODO: Say what this skill does and what extra compute it spends.\n'
      printf 'disable-model-invocation: true\n'
    fi
    cat <<EOF
---

# $title

## Agent compatibility

Use this skill with Claude Code (\`/tm:$name\` as a plugin or \`/$name\` locally), Codex (\`\$$name\`), or Kimi Code (\`/skill:$name\`). Resolve bundled files relative to the directory containing this \`SKILL.md\`, following symlinks to the source directory. Use the host's available file, shell, and subagent tools; tool names are not requirements. When the host cannot run subagents, do parallel steps sequentially.

TODO: State the result this skill buys with extra tokens, then the steps. Say where the compute goes (parallel attempts, independent verification, more passes) and what stops it.

## Report

TODO: What the user sees at the end, including what was verified and roughly how much work was spent.
EOF
  } > "$dir/SKILL.md"

  if [[ "$auto" == true ]]; then
    printf 'interface:\n  display_name: "%s"\n  short_description: "TODO"\n  default_prompt: "Use $%s to TODO."\n' \
      "$title" "$name" > "$dir/agents/openai.yaml"
  else
    printf 'policy:\n  allow_implicit_invocation: false\n' > "$dir/agents/openai.yaml"
  fi

  printf 'Created %s\n' "${dir#"$root"/}"
  printf 'Next: fill in the TODOs, run make validate, then make install SKILLS=%s to try it.\n' "$name"
}
main "$@"

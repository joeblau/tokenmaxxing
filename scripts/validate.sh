#!/usr/bin/env bash
# Validate the marketplace and plugin manifests and every skill's frontmatter.
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
plugin=tm
marketplace="$root/.claude-plugin/marketplace.json"
manifest="$root/$plugin/.claude-plugin/plugin.json"
skills="$root/$plugin/skills"
errors=0

ok() { printf 'OK:   %s\n' "$*"; }
bad() { printf 'BAD:  %s\n' "$*" >&2; errors=$((errors + 1)); }

# Print the YAML frontmatter between the opening and closing --- lines.
frontmatter() { awk 'NR == 1 { if ($0 != "---") exit; next } $0 == "---" { exit } { print }' "$1"; }
field() { sed -n "s/^$2:[[:space:]]*//p" <<<"$1" | head -n 1; }
# Print the description, joining a block scalar (| or >) into one line.
description() {
  awk '
    /^description:/ {
      sub(/^description:[[:space:]]*/, "")
      if ($0 ~ /^[|>][-+]?$/) { block = 1; next }
      print; exit
    }
    block && /^[[:space:]]+[^[:space:]]/ { sub(/^[[:space:]]+/, ""); printf "%s ", $0; next }
    block { exit }
  ' <<<"$1"
}

command -v jq >/dev/null 2>&1 || { printf 'Required tool missing: jq\n' >&2; exit 1; }

for file in "$marketplace" "$manifest"; do
  if jq empty "$file" 2>/dev/null; then ok "${file#"$root"/}"; else bad "${file#"$root"/} is missing or not valid JSON"; fi
done

if [[ "$errors" -eq 0 ]]; then
  got="$(jq -r .name "$manifest")"
  [[ "$got" == "$plugin" ]] || bad "plugin.json name is '$got', expected '$plugin'"
  listed="$(jq -r --arg p "$plugin" '[.plugins[] | select(.name == $p)] | length' "$marketplace")"
  [[ "$listed" == 1 ]] || bad "marketplace.json must list plugin '$plugin' exactly once"
  market_version="$(jq -r --arg p "$plugin" 'first(.plugins[] | select(.name == $p) | .version) // ""' "$marketplace")"
  plugin_version="$(jq -r '.version // ""' "$manifest")"
  if [[ -n "$plugin_version" && "$market_version" == "$plugin_version" ]]; then
    ok "version $plugin_version"
  else
    bad "version mismatch: marketplace.json '$market_version', plugin.json '$plugin_version'"
  fi
fi

count=0
for dir in "$skills"/*/; do
  [[ -d "$dir" ]] || continue
  dir="${dir%/}"; skill="${dir##*/}"; count=$((count + 1))
  file="$dir/SKILL.md"
  if [[ ! -f "$file" ]]; then bad "$skill: missing SKILL.md"; continue; fi
  fm="$(frontmatter "$file")"
  if [[ -z "$fm" ]]; then bad "$skill: SKILL.md must start with --- frontmatter"; continue; fi
  before="$errors"

  name="$(field "$fm" name)"
  [[ "$name" == "$skill" ]] || bad "$skill: frontmatter has 'name: $name', expected 'name: $skill'"
  if [[ ! "$skill" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ || ${#skill} -gt 64 ]]; then
    bad "$skill: directory name must be kebab-case [a-z0-9-], at most 64 characters"
  fi

  desc="$(description "$fm")"
  if [[ -z "${desc// /}" ]]; then
    bad "$skill: missing description"
  elif [[ "$desc" == *TODO* ]]; then
    bad "$skill: description still contains TODO"
  elif [[ ${#desc} -gt 1024 ]]; then
    bad "$skill: description is ${#desc} characters; the limit is 1024"
  fi

  # Claude/Kimi and Codex each need their own opt-out, so a manual-only skill sets both.
  manual=false; codex_manual=false
  [[ "$(field "$fm" disable-model-invocation)" == true ]] && manual=true
  if [[ -f "$dir/agents/openai.yaml" ]] \
    && grep -Eq '^[[:space:]]*allow_implicit_invocation:[[:space:]]*false' "$dir/agents/openai.yaml"; then
    codex_manual=true
  fi
  if [[ "$manual" != "$codex_manual" ]]; then
    bad "$skill: disable-model-invocation ($manual) and agents/openai.yaml allow_implicit_invocation: false ($codex_manual) must agree"
  fi

  [[ "$errors" -ne "$before" ]] || ok "$skill$([[ "$manual" == true ]] && printf ' (manual)')"
done
[[ "$count" -gt 0 ]] || bad "no skills found in ${skills#"$root"/}"

if [[ "$errors" -gt 0 ]]; then
  printf '%d problem(s) found.\n' "$errors" >&2
  exit 1
fi

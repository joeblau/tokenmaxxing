#!/usr/bin/env bash
# Tests for scripts/validate.sh and scripts/new-skill.sh, run against disposable fixtures.
set -euo pipefail
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/tokenmaxxing-validate.XXXXXX")"
trap 'rm -rf -- "$test_root"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
reject() { if "$@" >"$test_root/rejected.log" 2>&1; then fail "Unexpected success: $*"; fi; }
quiet() { "$@" >/dev/null 2>&1 || fail "Unexpected failure: $*"; }
# Portable in-place edit (BSD and GNU sed disagree on -i).
edit() { sed "$1" "$2" > "$2.tmp" && mv "$2.tmp" "$2"; }

# A copy of the repository's manifests and scripts holding one finished manual skill.
fixture() {
  local dir="$test_root/$1"
  mkdir -p "$dir/scripts" "$dir/.claude-plugin" "$dir/tm/.claude-plugin" "$dir/tm/skills"
  cp "$repo_root/scripts/validate.sh" "$repo_root/scripts/new-skill.sh" "$dir/scripts/"
  cp "$repo_root/.claude-plugin/marketplace.json" "$dir/.claude-plugin/"
  cp "$repo_root/tm/.claude-plugin/plugin.json" "$dir/tm/.claude-plugin/"
  quiet bash "$dir/scripts/new-skill.sh" good
  finish "$dir/tm/skills/good/SKILL.md"
  printf '%s\n' "$dir"
}
finish() { edit 's/^  TODO:.*/  Does one thing thoroughly./' "$1"; }
validate() { bash "$1/scripts/validate.sh"; }

quiet bash "$repo_root/scripts/validate.sh"
printf 'PASS: repository validates\n'

dir="$(fixture base)"
quiet validate "$dir"
quiet bash "$dir/scripts/new-skill.sh" fresh
reject validate "$dir"
grep -q 'description still contains TODO' "$test_root/rejected.log" || fail 'TODO not reported'
finish "$dir/tm/skills/fresh/SKILL.md"
quiet validate "$dir"
quiet bash "$dir/scripts/new-skill.sh" --auto helper
finish "$dir/tm/skills/helper/SKILL.md"
quiet validate "$dir"
! grep -q disable-model-invocation "$dir/tm/skills/helper/SKILL.md" || fail '--auto skill is manual-only'
printf 'PASS: scaffolds fail until the description is written, then validate\n'

reject bash "$dir/scripts/new-skill.sh" good
for name in Bad_Name tm:good -leading trailing- double--dash ''; do
  reject bash "$dir/scripts/new-skill.sh" "$name"
done
printf 'PASS: scaffolder rejects existing and invalid names\n'

dir="$(fixture name)"
edit 's/^name: good$/name: tm:good/' "$dir/tm/skills/good/SKILL.md"
reject validate "$dir"
grep -q "expected 'name: good'" "$test_root/rejected.log" || fail 'Name mismatch not reported'

dir="$(fixture description)"
edit '/^description:/,/^disable-model-invocation:/{/^disable-model-invocation:/!d;}' "$dir/tm/skills/good/SKILL.md"
reject validate "$dir"
grep -q 'missing description' "$test_root/rejected.log" || fail 'Missing description not reported'

dir="$(fixture manual)"
rm "$dir/tm/skills/good/agents/openai.yaml"
reject validate "$dir"
grep -q 'must agree' "$test_root/rejected.log" || fail 'Manual-only mismatch not reported'

dir="$(fixture version)"
jq '.version = "9.9.9"' "$dir/tm/.claude-plugin/plugin.json" > "$dir/plugin.tmp"
mv "$dir/plugin.tmp" "$dir/tm/.claude-plugin/plugin.json"
reject validate "$dir"
grep -q 'version mismatch' "$test_root/rejected.log" || fail 'Version mismatch not reported'

dir="$(fixture json)"
printf '{' > "$dir/.claude-plugin/marketplace.json"
reject validate "$dir"

dir="$(fixture empty)"
rm -r "$dir/tm/skills/good"
reject validate "$dir"
grep -q 'no skills found' "$test_root/rejected.log" || fail 'Empty library not reported'
printf 'PASS: validator rejects bad names, descriptions, manual flags, versions, JSON, and empty libraries\n'
printf 'All validator tests passed.\n'

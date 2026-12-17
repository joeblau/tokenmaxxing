#!/usr/bin/env bash
# Isolated integration tests for the Bash installer and hosted bootstrap.
# Runs against a fixture checkout with two throwaway skills, so the tests do not
# depend on which real skills the repository ships.
set -euo pipefail
repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/tokenmaxxing-test.XXXXXX")"
trap 'rm -rf -- "$test_root"' EXIT
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
reject() { if "$@" >"$test_root/rejected.log" 2>&1; then fail "Unexpected success: $*"; fi; }
mkdir -p "$test_root/bin"
# Prove no installer path calls Python, even on a machine where it exists.
for name in python python3; do
  cat > "$test_root/bin/$name" <<'BLOCK'
#!/bin/sh
printf 'Python was called\n' >&2
exit 99
BLOCK
  chmod +x "$test_root/bin/$name"
done
ln -s /bin/bash "$test_root/bin/bash"

source_root="$test_root/source"
mkdir -p "$source_root/scripts"
cp "$repo_root/scripts/skills.sh" "$source_root/scripts/skills.sh"
cp "$repo_root/Makefile" "$source_root/Makefile"
for name in alpha beta; do
  mkdir -p "$source_root/tm/skills/$name"
  printf -- '---\nname: %s\ndescription: Fixture skill %s.\n---\n\nFixture.\n' "$name" "$name" \
    > "$source_root/tm/skills/$name/SKILL.md"
done

isolated() {
  env HOME="$test_root/home" KIMI_CODE_HOME="$test_root/kimi" \
    PATH="$test_root/bin:$PATH" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
    TOKENMAXXING_REPO_URL="$source_root" TOKENMAXXING_INSTALL_DIR="$test_root/managed checkout" "$@"
}
manage() { isolated /bin/bash "$source_root/scripts/skills.sh" "$@"; }
bootstrap() { isolated /bin/bash -s -- "$@" < "$repo_root/install.sh"; }

manage install --agent all
manage install --agent all
manage check --agent all
[[ ! -e "$test_root/kimi" ]] || fail 'Duplicate Kimi installation'
manage uninstall --agent all
reject manage check --agent all
printf 'PASS: all-agent installation, repeat, checks, and uninstall\n'

mkdir -p "$test_root/home/.agents/skills/beta"
printf keep > "$test_root/home/.agents/skills/beta/keep"
reject manage install --agent all alpha beta
[[ ! -e "$test_root/home/.claude/skills/alpha" ]] || fail 'Partial installation on conflict'
manage uninstall --agent shared beta
[[ -f "$test_root/home/.agents/skills/beta/keep" ]] || fail 'Deleted user work'
rm -r "$test_root/home/.agents/skills/beta"
ln -s "$test_root/missing" "$test_root/home/.agents/skills/beta"
reject manage install --agent shared beta
manage uninstall --agent shared beta
[[ -L "$test_root/home/.agents/skills/beta" ]] || fail 'Deleted foreign link'
rm "$test_root/home/.agents/skills/beta"
printf 'PASS: directories and broken foreign links preserved; conflict preflight\n'

manage install --agent kimi beta
[[ -f "$test_root/kimi/skills/beta/SKILL.md" && ! -e "$test_root/kimi/skills/alpha" ]] || fail 'Kimi subset'
reject manage install --agent unknown
reject manage install --agent codex unknown
reject manage install --agent all --directory "$test_root/custom"
reject manage install --agent codex ../beta
reject manage install --agent
printf 'PASS: Kimi override, subset, and invalid arguments\n'

for action in install check uninstall; do
  isolated make -s -C "$source_root" "$action" AGENT=codex "SKILLS_DIR=$test_root/custom skills" SKILLS=beta
done
reject isolated make -s -C "$source_root" install AGENT=codex SKILLS=unknown
printf 'PASS: Make integration, unknown skill rejection, and paths containing spaces\n'

isolated git -C "$source_root" init -q -b main
isolated git -C "$source_root" config user.name 'Installer Test'
isolated git -C "$source_root" config user.email installer@example.test
isolated git -C "$source_root" add .
isolated git -C "$source_root" commit -q -m initial
bootstrap --agent codex beta
[[ -f "$test_root/home/.agents/skills/beta/SKILL.md" && ! -e "$test_root/home/.agents/skills/alpha" ]] || fail 'Bootstrap subset'
bootstrap
bootstrap
printf '\nUpdated.\n' >> "$source_root/tm/skills/beta/SKILL.md"
isolated git -C "$source_root" commit -q -am update
bootstrap
[[ "$(tail -n 1 "$test_root/home/.agents/skills/beta/SKILL.md")" == Updated. ]] || fail 'Update not visible through link'
printf 'PASS: piped bootstrap, subset, repeat, and fast-forward update without Python\n'

printf keep > "$test_root/managed checkout/local-work"
reject bootstrap
[[ -f "$test_root/managed checkout/local-work" ]] || fail 'Deleted checkout changes'
[[ ! -d "$test_root/managed checkout.install-lock" ]] || fail 'Leaked lock on failure'
rm "$test_root/managed checkout/local-work"
isolated git -C "$test_root/managed checkout" -c user.name=Test -c user.email=test@example.test commit -q --allow-empty -m local
before="$(git -C "$test_root/managed checkout" rev-parse HEAD)"
reject bootstrap
[[ "$(git -C "$test_root/managed checkout" rev-parse HEAD)" == "$before" ]] || fail 'Discarded local commit'
printf 'PASS: local changes and commits preserved; failure releases lock\n'

# A different destination exercises rejection without touching the managed checkout.
mkdir -p "$test_root/foreign"
printf keep > "$test_root/foreign/keep"
reject env HOME="$test_root/home" TOKENMAXXING_INSTALL_DIR="$test_root/foreign" /bin/bash "$repo_root/install.sh"
[[ -f "$test_root/foreign/keep" ]] || fail 'Deleted unrelated destination'
printf 'PASS: unrelated bootstrap destination preserved\nAll installation tests passed.\n'

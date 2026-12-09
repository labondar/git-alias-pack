#!/usr/bin/env bash
# Run local checks for the alias pack.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

failures=0
pass() {
  printf 'ok - %s\n' "$1"
}
fail() {
  printf 'not ok - %s\n' "$1" >&2
  failures=$((failures + 1))
}

for script in git-guard.sh tests/run-tests.sh; do
  if bash -n "$script"; then
    pass "bash syntax: $script"
  else
    fail "bash syntax: $script"
  fi
done

if git config --file .gitconfig --get include.path >/dev/null; then
  pass 'gitconfig include path'
else
  fail 'gitconfig include path'
fi

if git config --file aliases.gitconfig --get alias.pushf >/dev/null; then
  pass 'gitconfig guarded push alias'
else
  fail 'gitconfig guarded push alias'
fi

if python3 - "$repo_root/aliases.yaml" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
lines = path.read_text().splitlines()
seen_aliases = 0
current = None
for raw in lines:
    line = raw.rstrip()
    if not line or line.lstrip().startswith('#'):
        continue
    if line == 'aliases:':
        current = 'aliases'
        continue
    if line.startswith('  - name:'):
        if current != 'aliases':
            raise SystemExit('alias entry outside aliases block')
        seen_aliases += 1
        continue
    if current == 'aliases' and line.startswith('    ') and not line.startswith('      '):
        key, _, value = line.strip().partition(':')
        if not key or not value.strip():
            raise SystemExit('empty alias field: ' + key)
        continue
    if line.startswith('defaults:'):
        current = 'defaults'
        continue
    if line.startswith('version:'):
        continue
    if current == 'defaults' and line.startswith('  protected_branches:'):
        continue
    if current == 'defaults' and line.startswith('    - '):
        continue
    raise SystemExit('unexpected yaml line: ' + line)
if seen_aliases < 10:
    raise SystemExit('too few aliases in catalog')
PY
then
  pass 'yaml catalog structure'
else
  fail 'yaml catalog structure'
fi

if bash git-guard.sh --branch main --dry-run >/dev/null 2>&1; then
  fail 'protected branch is refused'
else
  pass 'protected branch is refused'
fi

if bash git-guard.sh --branch feature/index --force --dry-run >/dev/null 2>&1; then
  fail 'raw force is refused'
else
  pass 'raw force is refused'
fi

if output="$(bash git-guard.sh --branch feature/index --dry-run)"; then
  pass 'dry run succeeds'
else
  fail 'dry run succeeds'
fi

case "$output" in
  *--force-with-lease*) pass 'dry run uses lease' ;;
  *) fail 'dry run uses lease' ;;
esac

if output="$(bash git-guard.sh --remote upstream --branch feature/index --dry-run)"; then
  pass 'remote override dry run'
else
  fail 'remote override dry run'
fi

case "$output" in
  *'git push upstream'*) pass 'remote override uses upstream' ;;
  *) fail 'remote override uses upstream' ;;
esac

if [ "$failures" -ne 0 ]; then
  printf '%d test(s) failed\n' "$failures" >&2
  exit 1
fi

printf 'all checks passed\n'

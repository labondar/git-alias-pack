# git-alias-pack

A compact, inspectable collection of Git aliases plus a guard for force pushes. The pack is meant to be included from a personal Git configuration, not vendored into unrelated repositories.

## Motivation

Short aliases reduce friction during review and bisect work. A guarded force-push path makes the risky operation explicit without hiding it behind a shell function. The YAML catalog records the same aliases in a form that is easy to audit and extend.

## Files

- `.gitconfig`: entry point; includes `aliases.gitconfig`.
- `aliases.gitconfig`: short aliases and the `pushf` wrapper.
- `git-guard.sh`: validates branch and force flags before calling `git push`.
- `aliases.yaml`: structured catalog of alias names, commands, and categories.
- `tests/run-tests.sh`: syntax, configuration, YAML, and guard checks.

## Behaviour and edge cases

- `pushf` defaults to `--force-with-lease` when no force flag is supplied.
- A raw `--force` or `-f` is refused unless `--force-with-lease` is also present.
- Branches named `main`, `master`, `release`, or `release/*` are blocked by default.
- `GIT_GUARD_ALLOW_PROTECTED=1` overrides the protected-branch check.
- `--dry-run` prints the command without invoking `git push`.
- The guard uses the current branch when `--branch` is omitted.

## Usage

```sh
git config --global include.path /absolute/path/to/git-alias-pack/.gitconfig
git pushf
bash git-guard.sh --branch feature/index --dry-run
```

The include path must be absolute or start with `~/`. Existing global aliases are not modified; the include adds a new set.

## Tests

```sh
bash tests/run-tests.sh
```

The test script checks Bash syntax, parses the Git config files, validates the YAML structure with the Python standard library, and exercises the guard in dry-run mode.

## Limitations

The guard is a convenience, not an access control. It cannot prevent force pushes made outside the alias, and it does not inspect remote branch protection rules. The alias catalog is descriptive; editing `aliases.yaml` does not update `aliases.gitconfig`.

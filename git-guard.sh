#!/usr/bin/env bash
# Guard force pushes by checking branch protection and lease flags.
set -u

usage() {
  cat <<'EOF'
Usage: git-guard.sh [options]

Options:
  --branch NAME       Branch to push (default: current branch)
  --remote NAME       Remote name (default: origin)
  --force, -f         Request a force push
  --force-with-lease  Request a lease-protected force push
  --dry-run           Print the git command without running it
  -h, --help          Show this help
EOF
}

is_protected() {
  case "$1" in
    main|master|release|release/*) return 0 ;;
    *) return 1 ;;
  esac
}

main() {
  local remote="origin"
  local branch=""
  local force=0
  local lease=0
  local dry_run=0

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --branch)
        if [ "$#" -lt 2 ]; then
          printf 'missing value for --branch\n' >&2
          return 2
        fi
        branch="$2"
        shift 2
        ;;
      --remote)
        if [ "$#" -lt 2 ]; then
          printf 'missing value for --remote\n' >&2
          return 2
        fi
        remote="$2"
        shift 2
        ;;
      --force|-f)
        force=1
        shift
        ;;
      --force-with-lease)
        lease=1
        shift
        ;;
      --dry-run)
        dry_run=1
        shift
        ;;
      -h|--help)
        usage
        return 0
        ;;
      *)
        printf 'unknown argument: %s\n' "$1" >&2
        return 2
        ;;
    esac
  done

  if [ -z "$branch" ]; then
    branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
  fi

  if [ -z "$branch" ] || [ "$branch" = "HEAD" ]; then
    printf 'cannot determine branch; pass --branch\n' >&2
    return 2
  fi

  if is_protected "$branch" && [ "${GIT_GUARD_ALLOW_PROTECTED:-0}" != "1" ]; then
    printf 'refusing to force-push protected branch: %s\n' "$branch" >&2
    printf 'set GIT_GUARD_ALLOW_PROTECTED=1 only when the remote policy allows it\n' >&2
    return 2
  fi

  if [ "$force" -eq 1 ] && [ "$lease" -eq 0 ]; then
    printf 'refusing raw --force; use --force-with-lease\n' >&2
    return 2
  fi

  if [ "$force" -eq 0 ] && [ "$lease" -eq 0 ]; then
    lease=1
  fi

  local command=(git push "$remote" "$branch")
  if [ "$lease" -eq 1 ]; then
    command+=(--force-with-lease)
  fi

  if [ "$dry_run" -eq 1 ]; then
    printf 'would run:'
    printf ' %q' "${command[@]}"
    printf '\n'
    return 0
  fi

  "${command[@]}"
}

main "$@"

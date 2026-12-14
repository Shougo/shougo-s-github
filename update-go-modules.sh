#!/usr/bin/env bash
#
# Update the Go modules in this repository.
#
# Every directory that has a go.mod (found automatically, so added or
# removed modules need no change here) is processed in turn:
#
#   go get -u ./...  ->  go mod tidy  ->  go build ./...
#
# Modules that fail are listed at the end and the exit status is 1.
#
# Usage:
#   ./update-go-modules.sh            update every module
#   ./update-go-modules.sh --check    only list available updates
#   ./update-go-modules.sh DIR...     limit to the given module directories

set -euo pipefail

ROOT=$(cd "$(dirname "$0")" && pwd)

usage() {
  sed -n '12,15s/^# \{0,1\}//p' "$0"
}

check=0
dirs=()
for arg in "$@"; do
  case $arg in
    --check) check=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*)
      echo "Unknown option: $arg" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [[ ! -f $arg/go.mod ]]; then
        echo "Not a module directory: $arg" >&2
        exit 2
      fi
      dirs+=("$(cd "$arg" && pwd)")
      ;;
  esac
done

if [[ ${#dirs[@]} -eq 0 ]]; then
  while IFS= read -r mod; do
    dirs+=("$(dirname "$mod")")
  done < <(find "$ROOT" -name .git -prune -o -name go.mod -print | sort)
fi

if [[ ${#dirs[@]} -eq 0 ]]; then
  echo "No go.mod found under $ROOT" >&2
  exit 1
fi

# Keep each module independent even if a go.work appears somewhere above.
export GOWORK=off

failed=()
for dir in "${dirs[@]}"; do
  name=${dir#"$ROOT"/}
  echo "==> $name"

  if [[ $check -eq 1 ]]; then
    (cd "$dir" && go list -m -u \
      -f '{{if and .Update (not .Main)}}{{.Path}} {{.Version}} -> {{.Update.Version}}{{end}}' \
      all) | sed '/^$/d' || failed+=("$name")
    continue
  fi

  if ! (cd "$dir" && go get -u ./... && go mod tidy); then
    echo "!! $name: update failed" >&2
    failed+=("$name")
    continue
  fi
  # -o /dev/null: discard the binary of a main package.
  if ! (cd "$dir" && go build -o /dev/null ./...); then
    echo "!! $name: build failed" >&2
    failed+=("$name")
  fi
done

if [[ ${#failed[@]} -gt 0 ]]; then
  echo
  echo "Failed modules:" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi

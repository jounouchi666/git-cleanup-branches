#!/usr/bin/env bash

set -u
set -o pipefail

COMMAND_NAME="git-cleanup-branches"
INSTALL_DIR="${INSTALL_DIR:-${HOME}/.local/bin}"
TARGET_FILE="${INSTALL_DIR}/${COMMAND_NAME}"

usage() {
  cat <<'USAGE'
Usage: ./scripts/uninstall.sh [--dir INSTALL_DIR] [--help]

Remove git-cleanup-branches from the install directory.

Options:
  --dir INSTALL_DIR  Remove from a specific directory. Default: ~/.local/bin
  --help             Show this help.
USAGE
}

while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --dir)
      [[ "$#" -ge 2 ]] || {
        echo "error: --dir requires a value" >&2
        exit 64
      }
      INSTALL_DIR="$2"
      TARGET_FILE="${INSTALL_DIR}/${COMMAND_NAME}"
      shift 2
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 64
      ;;
  esac
done

if [[ ! -e "${TARGET_FILE}" ]]; then
  echo "Nothing to remove: ${TARGET_FILE}"
  exit 0
fi

rm -f "${TARGET_FILE}" || {
  echo "error: failed to remove ${TARGET_FILE}" >&2
  exit 1
}

echo "Removed: ${TARGET_FILE}"
echo
echo "Note: ~/.bashrc PATH entries are not edited automatically."

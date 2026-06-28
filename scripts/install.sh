#!/usr/bin/env bash

set -u
set -o pipefail

COMMAND_NAME="git-cleanup-branches"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SOURCE_FILE="${REPO_ROOT}/bin/${COMMAND_NAME}"
INSTALL_DIR="${INSTALL_DIR:-${HOME}/.local/bin}"
TARGET_FILE="${INSTALL_DIR}/${COMMAND_NAME}"
BASHRC_FILE="${HOME}/.bashrc"
PATH_LINE='export PATH="$HOME/.local/bin:$PATH"'

usage() {
  cat <<'USAGE'
Usage: ./scripts/install.sh [--dir INSTALL_DIR] [--no-path-update] [--help]

Install git-cleanup-branches as a Git custom command.

Options:
  --dir INSTALL_DIR  Install to a specific directory. Default: ~/.local/bin
  --no-path-update   Do not update ~/.bashrc, only print PATH guidance.
  --help             Show this help.
USAGE
}

path_update=1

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
    --no-path-update)
      path_update=0
      shift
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

need_command() {
  local name="$1"
  if ! command -v "${name}" >/dev/null 2>&1; then
    echo "error: ${name} is required" >&2
    exit 1
  fi
}

is_on_path() {
  local dir="$1"
  case ":${PATH}:" in
    *":${dir}:"*) return 0 ;;
    *) return 1 ;;
  esac
}

need_command git
need_command bash

if [[ ! -f "${SOURCE_FILE}" ]]; then
  echo "error: ${SOURCE_FILE} was not found" >&2
  exit 1
fi

mkdir -p "${INSTALL_DIR}" || {
  echo "error: failed to create ${INSTALL_DIR}" >&2
  exit 1
}

cp "${SOURCE_FILE}" "${TARGET_FILE}" || {
  echo "error: failed to copy ${SOURCE_FILE} to ${TARGET_FILE}" >&2
  exit 1
}

chmod +x "${TARGET_FILE}" || {
  echo "error: failed to make ${TARGET_FILE} executable" >&2
  exit 1
}

echo "Installed: ${TARGET_FILE}"

if is_on_path "${INSTALL_DIR}"; then
  echo "PATH ok: ${INSTALL_DIR}"
else
  echo "PATH missing: ${INSTALL_DIR}"
  if [[ "${path_update}" -eq 1 && "${INSTALL_DIR}" == "${HOME}/.local/bin" ]]; then
    if [[ -f "${BASHRC_FILE}" ]] && grep -F "${PATH_LINE}" "${BASHRC_FILE}" >/dev/null 2>&1; then
      echo "~/.bashrc already contains PATH setup."
    else
      printf '\n# git-cleanup-branches\n%s\n' "${PATH_LINE}" >>"${BASHRC_FILE}" || {
        echo "error: failed to update ${BASHRC_FILE}" >&2
        exit 1
      }
      echo "Added PATH setup to ~/.bashrc."
      echo "Run: source ~/.bashrc"
    fi
  else
    echo "Add this to your shell profile:"
    echo "export PATH=\"${INSTALL_DIR}:\$PATH\""
  fi
fi

echo
echo "Verify with:"
echo "  git cleanup-branches --help"

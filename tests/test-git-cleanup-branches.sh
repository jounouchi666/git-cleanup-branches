#!/usr/bin/env bash

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
COMMAND="${REPO_ROOT}/bin/git-cleanup-branches"
TMP_ROOT="$(mktemp -d)"
FAILURES=0

cleanup() {
  rm -rf "${TMP_ROOT}"
}
trap cleanup EXIT

fail() {
  echo "not ok - $*"
  FAILURES=$((FAILURES + 1))
}

pass() {
  echo "ok - $*"
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"
  if [[ "${haystack}" == *"${needle}"* ]]; then
    pass "${label}"
  else
    fail "${label}: expected to find ${needle}"
  fi
}

assert_not_contains() {
  local haystack="$1"
  local needle="$2"
  local label="$3"
  if [[ "${haystack}" == *"${needle}"* ]]; then
    fail "${label}: did not expect to find ${needle}"
  else
    pass "${label}"
  fi
}

assert_branch_exists() {
  local repo="$1"
  local branch="$2"
  local label="$3"
  if git -C "${repo}" show-ref --verify --quiet "refs/heads/${branch}"; then
    pass "${label}"
  else
    fail "${label}: missing branch ${branch}"
  fi
}

assert_branch_missing() {
  local repo="$1"
  local branch="$2"
  local label="$3"
  if git -C "${repo}" show-ref --verify --quiet "refs/heads/${branch}"; then
    fail "${label}: branch still exists ${branch}"
  else
    pass "${label}"
  fi
}

new_repo() {
  local repo="$1"
  mkdir -p "${repo}"
  git -C "${repo}" init -q -b main
  git -C "${repo}" config user.email "cleanup@example.test"
  git -C "${repo}" config user.name "Cleanup Test"
  printf 'base\n' >"${repo}/file.txt"
  git -C "${repo}" add file.txt
  git -C "${repo}" commit -q -m "initial"
}

add_merged_branch() {
  local repo="$1"
  local branch="$2"
  git -C "${repo}" checkout -q -b "${branch}" main
  printf '%s\n' "${branch}" >>"${repo}/file.txt"
  git -C "${repo}" add file.txt
  git -C "${repo}" commit -q -m "add ${branch}"
  git -C "${repo}" checkout -q main
  git -C "${repo}" merge -q --no-ff "${branch}" -m "merge ${branch}"
}

add_unmerged_branch() {
  local repo="$1"
  local branch="$2"
  git -C "${repo}" checkout -q -b "${branch}" main
  printf '%s\n' "${branch}" >"${repo}/${branch//\//_}.txt"
  git -C "${repo}" add .
  git -C "${repo}" commit -q -m "add ${branch}"
  git -C "${repo}" checkout -q main
}

test_not_repo() {
  local dir="${TMP_ROOT}/not-repo"
  local output status
  mkdir -p "${dir}"
  set +e
  output="$(cd "${dir}" && "${COMMAND}" 2>&1)"
  status=$?
  set -e

  if [[ "${status}" -eq 1 ]]; then
    pass "non repository exits 1"
  else
    fail "non repository exits 1: got ${status}, output ${output}"
  fi
}

test_dry_run_and_defaults() {
  local repo="${TMP_ROOT}/dry-run-defaults"
  local output log_count
  new_repo "${repo}"
  add_merged_branch "${repo}" "feature/done"
  add_unmerged_branch "${repo}" "feature/open"

  output="$(cd "${repo}" && "${COMMAND}" --dry-run)"

  assert_contains "${output}" "protected patterns:" "dry-run shows protected patterns"
  assert_contains "${output}" "  main" "missing ignore defaults to main"
  assert_contains "${output}" "  feature/done" "dry-run shows merged delete candidate"
  assert_contains "${output}" "  feature/open" "dry-run shows unmerged branch"
  assert_branch_exists "${repo}" "feature/done" "dry-run does not delete branch"

  log_count="$(find "${repo}/.git/branch-cleanup/logs" -type f | wc -l | tr -d '[:space:]')"
  if [[ "${log_count}" -ge 1 ]]; then
    pass "dry-run writes log"
  else
    fail "dry-run writes log"
  fi
}

test_ignore_globs_and_run() {
  local repo="${TMP_ROOT}/run-ignore"
  local output log_count
  new_repo "${repo}"
  add_merged_branch "${repo}" "feature/done"
  add_merged_branch "${repo}" "release/keep"
  add_merged_branch "${repo}" "docs"
  add_unmerged_branch "${repo}" "feature/open"

  cat >"${repo}/.branch-clean-ignore" <<'EOF_IGNORE'
# protected branches
main
docs
release/*
EOF_IGNORE

  output="$(cd "${repo}" && "${COMMAND}" --run --verbose)"

  assert_contains "${output}" "deleted branches:" "run shows deleted section"
  assert_contains "${output}" "  feature/done" "run deletes merged unprotected branch"
  assert_not_contains "${output}" "deleted branches:
  feature/open" "run does not delete unmerged branch"
  assert_branch_missing "${repo}" "feature/done" "merged unprotected branch removed"
  assert_branch_exists "${repo}" "release/keep" "glob protected branch remains"
  assert_branch_exists "${repo}" "docs" "exact protected branch remains"
  assert_branch_exists "${repo}" "feature/open" "unmerged branch remains"

  log_count="$(find "${repo}/.git/branch-cleanup/logs" -type f | wc -l | tr -d '[:space:]')"
  if [[ "${log_count}" -ge 1 ]]; then
    pass "run writes log"
  else
    fail "run writes log"
  fi
}

test_current_branch_skipped() {
  local repo="${TMP_ROOT}/current-branch"
  local output
  new_repo "${repo}"
  add_merged_branch "${repo}" "feature/current"
  git -C "${repo}" checkout -q "feature/current"

  output="$(cd "${repo}" && "${COMMAND}" --dry-run --verbose)"

  assert_contains "${output}" "feature/current: skipped current branch" "current branch skipped"
  assert_not_contains "${output}" "branches to delete:
  feature/current" "current branch not delete candidate"
}

test_no_force_delete_literal() {
  if grep -F 'git branch -D' "${COMMAND}" >/dev/null; then
    fail "command does not contain force-delete invocation"
  else
    pass "command does not contain force-delete invocation"
  fi
}

set -e
test_not_repo
test_dry_run_and_defaults
test_ignore_globs_and_run
test_current_branch_skipped
test_no_force_delete_literal

if [[ "${FAILURES}" -gt 0 ]]; then
  echo "${FAILURES} test(s) failed"
  exit 1
fi

echo "all tests passed"

# Test helpers, sourced by tests/*_test.sh. POSIX sh.

FAILS=0
ROOT=$(cd "$(dirname "$0")/.." && pwd)

fail() {
  printf '  not ok: %s\n' "$1" >&2
  FAILS=$((FAILS + 1))
}

assert_eq() { # ACTUAL EXPECTED MSG
  [ "$1" = "$2" ] || fail "$3 (expected '$2', got '$1')"
}

assert_contains() { # HAYSTACK NEEDLE MSG
  case $1 in
    *"$2"*) ;;
    *) fail "$3 (missing '$2')" ;;
  esac
}

assert_not_contains() { # HAYSTACK NEEDLE MSG
  case $1 in
    *"$2"*) fail "$3 (unexpected '$2')" ;;
  esac
}

assert_exit() { # CODE MSG -- CMD...
  _want=$1 _msg=$2
  shift 3
  "$@" >/dev/null 2>&1
  _got=$?
  [ "$_got" = "$_want" ] || fail "$_msg (exit $_got, expected $_want)"
}

# One scratch root per test file, removed on exit. mktempdir makes subfolders in it,
# so it is safe to call inside $(...).
TEST_TMP=$(mktemp -d "${TMPDIR:-/tmp}/factoree-test.XXXXXX")
trap 'rm -rf "$TEST_TMP"' EXIT

mktempdir() {
  mktemp -d "$TEST_TMP/d.XXXXXX"
}

# A git repo with an identity, so commits work on any machine.
git_repo() { # DIR
  git init -q -b main "$1"
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.com
  git -C "$1" config commit.gpgsign false
}

finish() {
  [ "$FAILS" -eq 0 ]
}

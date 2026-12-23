#!/usr/bin/env bash
# Verify every Blood example and exercise solution in this book.
#
# Usage:
#   ./scripts/verify-all.sh           # run tests, builds, and CLI smoke tests
#   ./scripts/verify-all.sh --clean   # also remove examples/*/.blood caches when done
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: ./scripts/verify-all.sh [--clean]

Runs `blood test` in every example and solution package, builds the ch06 and
ch10 examples, and smoke-tests the reading-log CLI. Requires Blood 0.0.19 (or a
compatible version) on PATH. With --clean, removes examples/*/.blood caches
after all checks succeed.
EOF
}

if [[ $# -gt 1 ]]; then
    echo "verify-all: too many arguments" >&2
    usage >&2
    exit 2
fi

CLEAN=0
case "${1:-}" in
    "")
        ;;
    --clean)
        CLEAN=1
        ;;
    -h|--help)
        usage
        exit 0
        ;;
    *)
        printf 'verify-all: unknown argument: %s\n' "$1" >&2
        usage >&2
        exit 2
        ;;
esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXAMPLES="$ROOT/examples"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/blood-book-verify.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

if ! command -v blood >/dev/null 2>&1; then
    echo "verify-all: blood was not found on PATH." >&2
    echo "Install Blood and add its bin directory to PATH, then run this script again." >&2
    exit 127
fi

EXPECTED_TOTAL=66
PACKAGES=(
    ch01_hello
    ch02_basics
    ch03_ownership
    ch04_shapes
    ch05_effects
    ch06_packages
    ch07_generics
    ch08_verify
    ch09_tasks
    ch10_reading_log
    solutions
    solutions_ch10
)

passed_count() {
    local out="$1"
    printf '%s\n' "$out" \
        | sed -n 's/.*[[:space:]]passed=\([0-9][0-9]*\).*/\1/p' \
        | tail -n 1
}

run_pkg_tests() {
    local pkg="$1" out status n
    echo
    echo "== test: $pkg =="
    set +e
    out="$(cd "$EXAMPLES/$pkg" && blood test 2>&1)"
    status=$?
    set -e
    printf '%s\n' "$out"
    if [[ "$status" -ne 0 ]]; then
        echo "FAIL: blood test failed in examples/$pkg (exit $status)" >&2
        exit 1
    fi
    if [[ "$out" != *"failed=0"* || "$out" != *"refused=0"* ]]; then
        echo "FAIL: expected failed=0 and refused=0 in examples/$pkg" >&2
        exit 1
    fi
    if ! n="$(passed_count "$out")" || [[ -z "$n" ]]; then
        echo "FAIL: could not parse passed=N from blood test output in examples/$pkg" >&2
        exit 1
    fi
    echo "-> examples/$pkg: $n passed"
    total=$((total + n))
}

build_example() {
    local pkg="$1" bin="$2"
    echo
    echo "== build: $pkg =="
    (cd "$EXAMPLES/$pkg" && blood build -o "$bin")
    if [[ ! -x "$bin" ]]; then
        echo "FAIL: build did not produce an executable: $bin" >&2
        exit 1
    fi
}

LAST_OUT=""
LAST_ERR=""

run_expect() {
    local want="$1" dir="$2"
    shift 2
    local got
    set +e
    (cd "$dir" && "$@") >"$TMP/cmd.out" 2>"$TMP/cmd.err"
    got=$?
    set -e
    LAST_OUT="$(cat "$TMP/cmd.out")"
    LAST_ERR="$(cat "$TMP/cmd.err")"
    if [[ "$got" -ne "$want" ]]; then
        echo "FAIL: expected exit code $want, got $got: $*" >&2
        echo "--- stdout ---" >&2
        cat "$TMP/cmd.out" >&2
        echo "--- stderr ---" >&2
        cat "$TMP/cmd.err" >&2
        exit 1
    fi
}

assert_contains() {
    local haystack="$1" needle="$2" label="$3"
    if [[ "$haystack" != *"$needle"* ]]; then
        echo "FAIL: $label: expected output to contain: $needle" >&2
        printf 'actual output:\n%s\n' "$haystack" >&2
        exit 1
    fi
}

assert_not_contains() {
    local haystack="$1" needle="$2" label="$3"
    if [[ "$haystack" == *"$needle"* ]]; then
        echo "FAIL: $label: expected output NOT to contain: $needle" >&2
        printf 'actual output:\n%s\n' "$haystack" >&2
        exit 1
    fi
}

echo "== environment =="
echo "book:  $ROOT"
echo "blood: $(command -v blood)"
blood --version

total=0
for pkg in "${PACKAGES[@]}"; do
    run_pkg_tests "$pkg"
done

echo
echo "== tests: $total passed across ${#PACKAGES[@]} packages (expected $EXPECTED_TOTAL) =="
if [[ "$total" -ne "$EXPECTED_TOTAL" ]]; then
    echo "FAIL: expected $EXPECTED_TOTAL passing tests, got $total" >&2
    exit 1
fi

build_example ch06_packages "$TMP/ch06-bin"
run_expect 0 "$TMP" "$TMP/ch06-bin"
assert_contains "$LAST_OUT" "冊数: 2" "ch06 output"
assert_contains "$LAST_OUT" "合計ページ: 440" "ch06 output"
assert_contains "$LAST_OUT" "- Blood を手で書く本" "ch06 output"
assert_contains "$LAST_OUT" "- 小さな本" "ch06 output"
echo "-> ch06 executable output checked"

build_example ch10_reading_log "$TMP/reading-log"
CLI_DIR="$TMP/cli-demo"
mkdir -p "$CLI_DIR"
LOG="$TMP/reading-log"

echo
echo "== CLI smoke: reading-log =="

run_expect 0 "$CLI_DIR" "$LOG" --help
assert_contains "$LAST_OUT" "reading-log" "--help output"

run_expect 0 "$CLI_DIR" "$LOG" add "Blood を手で書く本"
assert_contains "$LAST_OUT" "追加しました: #1" "add first entry"
run_expect 0 "$CLI_DIR" "$LOG" add "小さな本"
assert_contains "$LAST_OUT" "追加しました: #2" "add second entry"

run_expect 0 "$CLI_DIR" "$LOG" list
assert_contains "$LAST_OUT" "[ ] #1 Blood を手で書く本" "list before done"
assert_contains "$LAST_OUT" "[ ] #2 小さな本" "list before done"

run_expect 0 "$CLI_DIR" "$LOG" done 1
assert_contains "$LAST_OUT" "完了にしました: #1" "done first time"
run_expect 0 "$CLI_DIR" "$LOG" done 1
assert_contains "$LAST_OUT" "見つかりません、またはすでに完了しています: #1" "done second time"

run_expect 0 "$CLI_DIR" "$LOG" list
assert_contains "$LAST_OUT" "[x] #1 Blood を手で書く本" "list after done"

run_expect 0 "$CLI_DIR" "$LOG" remove 2
assert_contains "$LAST_OUT" "削除しました: #2" "remove first time"
run_expect 0 "$CLI_DIR" "$LOG" remove 2
assert_contains "$LAST_OUT" "見つかりません: #2" "remove second time"

run_expect 0 "$CLI_DIR" "$LOG" list
assert_contains "$LAST_OUT" "[x] #1 Blood を手で書く本" "list after remove"
assert_not_contains "$LAST_OUT" "小さな本" "list after remove"

JSON="$(cat "$CLI_DIR/reading-log.json")"
EXPECTED_JSON='{"entries":[{"id":1,"title":"Blood を手で書く本","done":true}]}'
if [[ "$JSON" != "$EXPECTED_JSON" ]]; then
    echo "FAIL: unexpected reading-log.json content" >&2
    printf 'expected: %s\nactual:   %s\n' "$EXPECTED_JSON" "$JSON" >&2
    exit 1
fi
echo "-> JSON file content checked"

run_expect 2 "$CLI_DIR" "$LOG" done abc
assert_contains "$LAST_ERR" "invalid value 'abc' for '<ID>': expected a number" "bad numeric argument"

printf '{not json' > "$CLI_DIR/reading-log.json"
run_expect 1 "$CLI_DIR" "$LOG" list
assert_contains "$LAST_ERR" "reading-log: JSON として読めません: reading-log.json" "broken JSON error"
if [[ -n "$LAST_OUT" ]]; then
    echo "FAIL: broken JSON error wrote to stdout as well: $LAST_OUT" >&2
    exit 1
fi
echo "-> bad argument and broken JSON diagnostics checked"

echo
echo "== summary =="
echo "tests:   $total passed across ${#PACKAGES[@]} packages"
echo "builds:  ch06_packages and ch10_reading_log executables built and checked"
echo "CLI:     help, add, list, done, remove, bad argument, broken JSON, JSON content"
echo "OK: verify-all passed"

if [[ "$CLEAN" -eq 1 ]]; then
    echo
    echo "== clean: removing .blood caches under examples/ =="
    while IFS= read -r -d '' cache; do
        rm -rf "$cache"
        echo "removed ${cache#"$ROOT"/}"
    done < <(find "$EXAMPLES" -mindepth 2 -maxdepth 2 -type d -name .blood -print0)
    echo "clean: done"
fi

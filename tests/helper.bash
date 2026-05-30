# Common test helper for lmux bats tests.
# Sets up PATH to use the mock tmux + lmux binaries from this repo.

_lmux_setup_common() {
  REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export REPO_ROOT

  # Put mocks first, then real bin/, on PATH.
  export PATH="$REPO_ROOT/tests/mocks:$REPO_ROOT/bin:$PATH"
  chmod +x "$REPO_ROOT/tests/mocks/tmux" 2>/dev/null || true
  for f in "$REPO_ROOT"/bin/*; do
    [ -f "$f" ] && chmod +x "$f" 2>/dev/null || true
  done

  # Pretend we are inside tmux.
  export TMUX="/tmp/mock-tmux-socket,1234,0"

  CALL_LOG="$(mktemp)"
  export CALL_LOG
}

_lmux_teardown_common() {
  [ -n "$CALL_LOG" ] && rm -f "$CALL_LOG"
}

# Assert that the call log contains a tmux invocation matching a regex.
assert_tmux_called_matching() {
  local pattern="$1"
  if ! grep -E -- "$pattern" "$CALL_LOG" >/dev/null; then
    echo "Expected tmux call matching: $pattern"
    echo "--- call log ---"
    cat "$CALL_LOG"
    echo "--- end ---"
    return 1
  fi
}

assert_success() {
  if [ "$status" -ne 0 ]; then
    echo "Expected success, got status=$status"
    echo "output: $output"
    return 1
  fi
}

assert_failure() {
  if [ "$status" -eq 0 ]; then
    echo "Expected failure, got status=0"
    echo "output: $output"
    return 1
  fi
}

assert_output_contains() {
  local needle="$1"
  if [[ "$output" != *"$needle"* ]]; then
    echo "Expected output to contain: $needle"
    echo "actual output: $output"
    return 1
  fi
}

#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "lmux send with trailing \\n sends text then Enter" {
  run lmux send --surface surface:1 'echo hello\n'
  assert_success
  # Expect: tmux send-keys -t 1 'echo hello' Enter
  assert_tmux_called_matching 'send-keys .*-t 1 .*echo hello.* Enter'
}

@test "lmux send without trailing newline does NOT append Enter" {
  run lmux send --surface surface:1 'echo hello'
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 echo hello'
  if grep -E 'send-keys .*echo hello.* Enter' "$CALL_LOG" >/dev/null; then
    echo "Unexpected Enter appended"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "lmux send rejects missing --surface" {
  run lmux send 'hello\n'
  assert_failure
}

@test "lmux send accepts session-qualified surface (main:1 -> pane 1)" {
  run lmux send --surface main:1 'echo hi\n'
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 .*echo hi.* Enter'
}

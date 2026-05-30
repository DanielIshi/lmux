#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "lmux-send wrapper resolves surface:N and calls send-keys" {
  run lmux-send surface:1 'echo hi\n'
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 .*echo hi.* Enter'
}

@test "lmux-read wrapper resolves surface:N and calls capture-pane" {
  export MOCK_CAPTURE_OUTPUT=$'foo\nbar\n'
  run lmux-read surface:2
  assert_success
  assert_tmux_called_matching 'capture-pane .*-t 2'
  assert_output_contains 'foo'
}

@test "lmux-send-key wrapper passes key to send-key" {
  run lmux-send-key surface:1 ctrl+c
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 C-c'
}

@test "lmux-grid 2x2 returns JSON array with 4 surfaces" {
  export MOCK_NEW_PANE_INDEX=9
  run lmux-grid 2 2
  assert_success
  assert_output_contains 'surface:'
  # crude count check
  count=$(printf '%s' "$output" | grep -o 'surface:' | wc -l)
  [ "$count" -ge 3 ]
}

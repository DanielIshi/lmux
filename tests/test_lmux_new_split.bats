#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "new-split right uses -h and prints surface:N" {
  export MOCK_NEW_PANE_INDEX=3
  run lmux new-split right
  assert_success
  assert_tmux_called_matching 'split-window .*-h'
  assert_output_contains 'surface:3'
}

@test "new-split down uses -v and prints surface:N" {
  export MOCK_NEW_PANE_INDEX=4
  run lmux new-split down
  assert_success
  assert_tmux_called_matching 'split-window .*-v'
  assert_output_contains 'surface:4'
}

@test "new-split rejects invalid direction" {
  run lmux new-split sideways
  assert_failure
}

@test "close-surface calls kill-pane -t N" {
  run lmux close-surface --surface surface:2
  assert_success
  assert_tmux_called_matching 'kill-pane .*-t 2'
}

#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "lmux read-screen calls tmux capture-pane -p" {
  export MOCK_CAPTURE_OUTPUT=$'alpha\nbeta\n'
  run lmux read-screen --surface surface:1
  assert_success
  assert_tmux_called_matching 'capture-pane .*-t 1.*-p'
  assert_output_contains 'alpha'
  assert_output_contains 'beta'
}

@test "lmux read-screen --scrollback uses -S -" {
  run lmux read-screen --surface surface:1 --scrollback
  assert_success
  assert_tmux_called_matching 'capture-pane .*-t 1.*-S -'
}

@test "lmux read-screen --lines N uses -S -N" {
  run lmux read-screen --surface surface:0 --lines 50
  assert_success
  assert_tmux_called_matching 'capture-pane .*-t 0.*-S -50'
}

@test "lmux read-screen rejects missing --surface" {
  run lmux read-screen
  assert_failure
}

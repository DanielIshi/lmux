#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "send-key return -> Enter" {
  run lmux send-key --surface surface:1 return
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 Enter'
}

@test "send-key enter alias -> Enter" {
  run lmux send-key --surface surface:1 enter
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 Enter'
}

@test "send-key ctrl+c -> C-c" {
  run lmux send-key --surface surface:1 ctrl+c
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 C-c'
}

@test "send-key ctrl+d -> C-d" {
  run lmux send-key --surface surface:2 ctrl+d
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 2 C-d'
}

@test "send-key escape -> Escape" {
  run lmux send-key --surface surface:1 escape
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 Escape'
}

@test "send-key tab -> Tab" {
  run lmux send-key --surface surface:1 tab
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 Tab'
}

@test "send-key rejects unknown key" {
  run lmux send-key --surface surface:1 banana
  assert_failure
}

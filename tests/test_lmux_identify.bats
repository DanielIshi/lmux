#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "identify exits 0 when TMUX is set" {
  export TMUX="/tmp/fake,1,0"
  run lmux identify
  assert_success
}

@test "identify exits non-zero when TMUX unset" {
  unset TMUX
  run lmux identify
  assert_failure
  assert_output_contains 'tmux'
}

@test "notify falls back to echo when notify-send missing" {
  # Ensure notify-send is not on PATH by sandboxing.
  PATH="$REPO_ROOT/bin:$REPO_ROOT/tests/mocks" run lmux notify --title T --body B
  assert_success
  assert_output_contains 'T'
  assert_output_contains 'B'
}

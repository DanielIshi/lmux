#!/usr/bin/env bats

load helper

setup()    { _lmux_setup_common; }
teardown() { _lmux_teardown_common; }

@test "tree --all --json calls list-panes -a and emits JSON" {
  export MOCK_LIST_PANES_OUTPUT=$'main:0:0:bash\nmain:0:1:agent\ndev:0:0:zsh\n'
  run lmux tree --all --json
  assert_success
  assert_tmux_called_matching 'list-panes .*-a'
  assert_output_contains '"surface"'
  assert_output_contains 'surface:1'
  assert_output_contains 'main'
  assert_output_contains 'agent'
}

@test "tree --all --json output is valid JSON (parseable by python)" {
  export MOCK_LIST_PANES_OUTPUT=$'main:0:0:bash\nmain:0:1:vim\n'
  run lmux tree --all --json
  assert_success
  python3 -c "import json,sys; json.loads(sys.argv[1])" "$output"
}

@test "list-workspaces calls list-windows" {
  run lmux list-workspaces
  assert_success
  assert_tmux_called_matching 'list-windows'
  assert_output_contains 'workspace:0'
}

#!/usr/bin/env bats
# Tests for lmux backend dispatch logic.
# Verifies that the correct backend binary is selected per OS detection result
# and that commands are forwarded with correct arguments.
#
# Strategy: override LMUX_BACKEND directly (bypasses OS detection) and mock
# all three backend binaries. This tests the dispatch forwarding independently
# of the OS uname check.

load helper

setup() {
  _lmux_setup_common
  # Make all three backend mocks executable
  chmod +x "$REPO_ROOT/tests/mocks/cmux"  2>/dev/null || true
  chmod +x "$REPO_ROOT/tests/mocks/wmux"  2>/dev/null || true
}

teardown() { _lmux_teardown_common; }

# ---------------------------------------------------------------------------
# Backend selection via LMUX_BACKEND override
# ---------------------------------------------------------------------------

@test "LMUX_BACKEND=cmux: send dispatches to cmux send-keys" {
  LMUX_BACKEND=cmux run lmux send --surface surface:1 'hello\n'
  assert_success
  if ! grep -E 'cmux send-keys' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux send-keys in call log"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "LMUX_BACKEND=tmux: send dispatches to tmux send-keys" {
  LMUX_BACKEND=tmux run lmux send --surface surface:1 'hello\n'
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1'
}

@test "LMUX_BACKEND=wmux: send dispatches to wmux send-keys" {
  LMUX_BACKEND=wmux run lmux send --surface surface:1 'hello\n'
  assert_success
  if ! grep -E 'wmux send-keys' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux send-keys in call log"
    cat "$CALL_LOG"
    return 1
  fi
}

# ---------------------------------------------------------------------------
# cmux backend — subcommand mapping
# ---------------------------------------------------------------------------

@test "cmux backend: send with \\n appends Enter" {
  LMUX_BACKEND=cmux run lmux send --surface surface:2 'echo test\n'
  assert_success
  if ! grep -E 'cmux send-keys .*-t 2 .*echo test.* Enter' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux send-keys with Enter"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: send without \\n does NOT append Enter" {
  LMUX_BACKEND=cmux run lmux send --surface surface:2 'echo test'
  assert_success
  if grep -E 'cmux.*Enter' "$CALL_LOG" >/dev/null; then
    echo "Unexpected Enter appended for cmux"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: send-key dispatches to cmux send-keys with mapped key" {
  LMUX_BACKEND=cmux run lmux send-key --surface surface:1 return
  assert_success
  if ! grep -E 'cmux send-keys .*-t 1 .*Enter' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux send-keys with Enter key"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: read-screen calls cmux capture-pane" {
  LMUX_BACKEND=cmux run lmux read-screen --surface surface:3
  assert_success
  if ! grep -E 'cmux capture-pane .*-t 3' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux capture-pane"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: new-split right calls cmux split-window -h" {
  LMUX_BACKEND=cmux run lmux new-split right
  assert_success
  if ! grep -E 'cmux split-window .*-h' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux split-window -h"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: new-split down calls cmux split-window -v" {
  LMUX_BACKEND=cmux run lmux new-split down
  assert_success
  if ! grep -E 'cmux split-window .*-v' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux split-window -v"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: close-surface calls cmux kill-pane" {
  LMUX_BACKEND=cmux run lmux close-surface --surface surface:4
  assert_success
  if ! grep -E 'cmux kill-pane .*-t 4' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux kill-pane"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "cmux backend: tree calls cmux list-panes -a" {
  export MOCK_LIST_PANES_OUTPUT=$'main:0:0:bash\nmain:0:1:agent\n'
  LMUX_BACKEND=cmux run lmux tree --all --json
  assert_success
  if ! grep -E 'cmux list-panes .*-a' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux list-panes -a"
    cat "$CALL_LOG"
    return 1
  fi
  assert_output_contains '"surface"'
}

@test "cmux backend: list-workspaces calls cmux list-windows" {
  LMUX_BACKEND=cmux run lmux list-workspaces
  assert_success
  if ! grep -E 'cmux list-windows' "$CALL_LOG" >/dev/null; then
    echo "Expected cmux list-windows"
    cat "$CALL_LOG"
    return 1
  fi
}

# ---------------------------------------------------------------------------
# tmux backend (legacy fallback) — regression: original behaviour preserved
# ---------------------------------------------------------------------------

@test "tmux backend: send with \\n sends Enter" {
  LMUX_BACKEND=tmux run lmux send --surface surface:1 'echo hello\n'
  assert_success
  assert_tmux_called_matching 'send-keys .*-t 1 .*echo hello.* Enter'
}

@test "tmux backend: new-split right uses -h flag" {
  LMUX_BACKEND=tmux run lmux new-split right
  assert_success
  assert_tmux_called_matching 'split-window .*-h'
}

@test "tmux backend: close-surface calls tmux kill-pane" {
  LMUX_BACKEND=tmux run lmux close-surface --surface surface:2
  assert_success
  assert_tmux_called_matching 'kill-pane .*-t 2'
}

@test "tmux backend: tree calls tmux list-panes -a" {
  export MOCK_LIST_PANES_OUTPUT=$'main:0:0:bash\n'
  LMUX_BACKEND=tmux run lmux tree --all --json
  assert_success
  assert_tmux_called_matching 'list-panes .*-a'
}

# ---------------------------------------------------------------------------
# wmux backend — subcommand mapping
# ---------------------------------------------------------------------------

@test "wmux backend: send dispatches to wmux send-keys --pane" {
  LMUX_BACKEND=wmux run lmux send --surface surface:1 'hello\n'
  assert_success
  if ! grep -E 'wmux send-keys .*--pane 1' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux send-keys --pane 1"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "wmux backend: send-key dispatches to wmux send-key --pane --key" {
  LMUX_BACKEND=wmux run lmux send-key --surface surface:1 return
  assert_success
  if ! grep -E 'wmux send-key .*--pane 1 .*--key return' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux send-key --pane 1 --key return"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "wmux backend: read-screen dispatches to wmux read-screen --pane" {
  LMUX_BACKEND=wmux run lmux read-screen --surface surface:2
  assert_success
  if ! grep -E 'wmux read-screen .*--pane 2' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux read-screen --pane 2"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "wmux backend: new-split right dispatches to wmux new-split --direction right" {
  LMUX_BACKEND=wmux run lmux new-split right
  assert_success
  if ! grep -E 'wmux new-split .*--direction right' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux new-split --direction right"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "wmux backend: close-surface dispatches to wmux close-pane --pane" {
  LMUX_BACKEND=wmux run lmux close-surface --surface surface:3
  assert_success
  if ! grep -E 'wmux close-pane .*--pane 3' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux close-pane --pane 3"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "wmux backend: tree dispatches to wmux tree --json" {
  LMUX_BACKEND=wmux run lmux tree --all --json
  assert_success
  if ! grep -E 'wmux tree .*--json' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux tree --json"
    cat "$CALL_LOG"
    return 1
  fi
}

@test "wmux backend: list-workspaces dispatches to wmux list-workspaces" {
  LMUX_BACKEND=wmux run lmux list-workspaces
  assert_success
  if ! grep -E 'wmux list-workspaces' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux list-workspaces"
    cat "$CALL_LOG"
    return 1
  fi
  assert_output_contains 'workspace:'
}

@test "wmux backend: notify dispatches to wmux notify --title --body" {
  LMUX_BACKEND=wmux run lmux notify --title "Alert" --body "Test"
  assert_success
  if ! grep -E 'wmux notify .*--title.*Alert.*--body.*Test|wmux notify .*--body.*Test.*--title.*Alert' "$CALL_LOG" >/dev/null; then
    echo "Expected wmux notify --title Alert --body Test"
    cat "$CALL_LOG"
    return 1
  fi
}

# ---------------------------------------------------------------------------
# Error cases
# ---------------------------------------------------------------------------

@test "missing --surface on send exits non-zero" {
  LMUX_BACKEND=tmux run lmux send 'hello'
  assert_failure
}

@test "unknown subcommand exits non-zero" {
  LMUX_BACKEND=tmux run lmux frobulate
  assert_failure
}

@test "new-split with invalid direction exits non-zero" {
  LMUX_BACKEND=tmux run lmux new-split diagonal
  assert_failure
}

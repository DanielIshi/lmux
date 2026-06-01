# Changelog

All notable changes to lmux are documented here.

## v0.2.0 — 2026-06-01

### Changed — BREAKING (Linux backend)
- Linux backend changed from tmux-only wrapper to **cmux-linux delegation**. When `cmux` is on `PATH`, lmux now uses it instead of tmux.
- tmux remains as **legacy fallback** for Linux: if cmux-linux is not installed, lmux falls back to tmux automatically. Existing tmux-based setups continue to work without any changes.

### Added
- **Meta-wrapper architecture**: lmux is now a dispatch layer over three native backends, one per OS. The same `lmux` binary and CLI surface work on all three platforms.
- **macOS support**: dispatches to `cmux` (Swift + AppKit, via Homebrew). macOS was previously out of scope; lmux was Linux-only.
- **Windows support**: dispatches to `wmux` (Electron + ConPTY). Requires Git Bash, WSL, or MSYS2 for bash.
- **`LMUX_BACKEND` env override**: force a specific backend (`cmux`, `tmux`, `wmux`) without changing the OS detection logic. Useful for testing and CI.
- `lmux identify` now reports the active backend name and OS, not just the raw `$TMUX` socket path.
- `lmux --help` output now shows the detected backend in the header line.
- README: platform table, per-OS install instructions, backend-specific notes, migration guide.
- CHANGELOG (this file).

### Subcommand compatibility matrix

| Subcommand | cmux (Linux + macOS) | tmux (fallback) | wmux (Windows) |
|---|---|---|---|
| `send` | `cmux send-keys -t N` | `tmux send-keys -t N` | `wmux send-keys --pane N` |
| `send-key` | `cmux send-keys -t N KEY` | `tmux send-keys -t N KEY` | `wmux send-key --pane N --key K` |
| `read-screen` | `cmux capture-pane -t N` | `tmux capture-pane -t N` | `wmux read-screen --pane N` |
| `new-split` | `cmux split-window -h/-v` | `tmux split-window -h/-v` | `wmux new-split --direction` |
| `close-surface` | `cmux kill-pane -t N` | `tmux kill-pane -t N` | `wmux close-pane --pane N` |
| `tree` | `cmux list-panes -a` | `tmux list-panes -a` | `wmux tree --json` |
| `identify` | `cmux identify` | `$TMUX` check | `wmux identify` |
| `list-workspaces` | `cmux list-windows` | `tmux list-windows` | `wmux list-workspaces` |
| `notify` | `notify-send` or echo | `notify-send` or echo | `wmux notify` (native Windows) |

### Fixed
- Tests: existing bats suite now tests against both `cmux` and `tmux` mock backends via `LMUX_BACKEND` env var.
- `package.json` `postinstall` hook now checks for `cmux` first, then tmux, matching the runtime detection order.

---

## v0.1.2 — 2025-06-01

- Switch npm package name to `@danielishi/lmux`.

## v0.1.1 — 2025-05-XX

- README fixes + P1 codefixes.

## v0.1.0 — 2025-05-XX

- Initial release: thin bash wrapper around tmux exposing a cmux/wmux-compatible CLI surface.

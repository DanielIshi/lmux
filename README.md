# lmux

**lmux — Meta-CLI that dispatches to the right native multiplexer on each OS. Same API everywhere.**

lmux v0.2.0 is no longer a Linux-only tmux wrapper. It is a thin dispatch layer: install it once, get the correct native backend automatically per operating system. The same orchestration code, agent skills, and Claude Code integrations work unchanged on Linux, macOS, and Windows.

## Platform backends

| Platform | Backend | Source | Install |
|---|---|---|---|
| Linux | [cmux-linux](https://github.com/bradwilson331/cmux-linux) (Rust + GTK4) | .deb / .rpm packages | `apt install cmux` or `dnf install cmux` |
| Linux (fallback) | tmux | System package | `apt install tmux` |
| macOS | [cmux](https://github.com/manaflow-ai/cmux) (Swift + AppKit) | Homebrew | `brew install cmux` |
| Windows | [wmux](https://github.com/openwong2kim/wmux) | Electron + ConPTY | Installer from GitHub Releases |

lmux detects the OS at runtime, picks the right backend, and forwards every command transparently. The caller never needs to know which backend is running.

## Migration note — v0.1.x → v0.2.0

v0.2.0 changes the Linux backend from the old "tmux-only wrapper" to "cmux-linux delegation, with tmux as legacy fallback". If you are on Linux and have cmux-linux installed, lmux will now use it automatically. If cmux-linux is not installed, lmux falls back to tmux — no change in behaviour for existing setups.

## Install lmux (all platforms)

```bash
npm install -g @danielishi/lmux
```

Then install the platform backend:

**Linux — cmux-linux (recommended):**
```bash
# Debian / Ubuntu
curl -sL https://github.com/bradwilson331/cmux-linux/releases/latest/download/cmux_amd64.deb -o cmux.deb
sudo dpkg -i cmux.deb

# Fedora / RHEL
sudo dnf install https://github.com/bradwilson331/cmux-linux/releases/latest/download/cmux.x86_64.rpm
```

**Linux — tmux (legacy fallback, no extra config needed):**
```bash
sudo apt install tmux   # or dnf install tmux
```

**macOS:**
```bash
brew install cmux
```

**Windows:**
Download and run the installer from [github.com/openwong2kim/wmux/releases](https://github.com/openwong2kim/wmux/releases).

## Alternative install (curl | bash, Linux only)

```bash
curl -sL https://raw.githubusercontent.com/DanielIshi/lmux/master/install.sh | bash
```

The installer symlinks `lmux*` into `/usr/local/bin/` and verifies the install with `lmux identify`.

## Quick start

```bash
# Linux with cmux-linux:
cmux new-session -d -s agents
lmux new-split right                        # → surface:2
lmux send --surface surface:1 "claude\n"   # launch claude in left pane
lmux send --surface surface:2 "claude\n"   # launch claude in right pane
lmux read-screen --surface surface:1        # read left pane output

# Linux tmux fallback (same commands):
tmux new-session -d -s agents
lmux new-split right
lmux send --surface surface:1 "claude\n"
```

## Command reference

| Command | Flags | Description |
|---|---|---|
| `lmux send` | `--surface surface:N "text"` | Send text to pane (append `\n` for Enter) |
| `lmux send-key` | `--surface surface:N <key>` | Send key: `return`, `ctrl+c`, `ctrl+d`, etc. |
| `lmux read-screen` | `--surface surface:N [--scrollback] [--lines N]` | Read pane output |
| `lmux new-split` | `right\|down` | Split pane, returns new `surface:N` |
| `lmux close-surface` | `--surface surface:N` | Kill pane |
| `lmux tree` | `--all --json` | JSON hierarchy of all panes |
| `lmux identify` | — | Verify lmux environment and active backend |
| `lmux list-workspaces` | — | List workspaces (windows) |
| `lmux notify` | `--title T --body B` | Desktop notification |
| `lmux-send` | `--surface surface:N "text"` | Wrapper: auto-resolves surface refs |
| `lmux-read` | `--surface surface:N [--scrollback]` | Wrapper: auto-resolves surface refs |
| `lmux-send-key` | `--surface surface:N <key>` | Wrapper: auto-resolves surface refs |
| `lmux-grid` | `<rows> <cols>` | Build a rows×cols grid of panes; returns JSON array of `surface:N` refs |

See [commands/lmux.md](commands/lmux.md) for full per-command documentation.

## Backend override

Force a specific backend by setting `LMUX_BACKEND` before calling lmux:

```bash
LMUX_BACKEND=tmux lmux send --surface surface:1 "hello\n"
```

Valid values: `cmux`, `tmux`, `wmux`.

## Wrapper scripts

`lmux-send`, `lmux-read`, `lmux-send-key`, and `lmux-grid` are thin convenience wrappers around the core commands. They:

- Auto-resolve surface references against the active workspace.
- Apply newline normalization automatically.
- Are the recommended entrypoints for agent skills and orchestration loops.

`lmux-grid <rows> <cols>` builds a rows×cols pane grid in the current workspace and prints a JSON array of the new `surface:N` references.

## Newline rules (critical)

Same semantics across all backends:

- **`lmux send "text"`** — sends literal text. No Enter is pressed.
- **`lmux send "text\n"`** — sends text *and* Enter. Use this to submit a prompt.
- **`lmux send-key return`** — presses Enter on its own.
- Multi-line input: embed `\n` between lines; the final `\n` submits.

## Backend-specific notes

### Linux — cmux-linux vs tmux fallback

cmux-linux (`cmux` binary) uses the same CLI flags as macOS cmux (`-t`, `split-window`, `capture-pane`, etc.). The fallback to tmux is seamless — lmux selects it automatically when cmux is not on `PATH`.

To check which backend is active:
```bash
lmux identify
# e.g.: "cmux (via lmux on Linux)" or "tmux: /tmp/tmux-1000/..."
```

### macOS — cmux only

macOS has no tmux fallback. If `cmux` is not found, lmux exits 127 with an install hint.

### Windows — wmux

wmux uses `--pane` and `--direction` flags rather than `-t` and `-h/-v`. lmux translates automatically.

`notify` on Windows delegates to wmux's native Windows notification API.

## Claude Code integration

lmux is designed to be driven by Claude Code agents. See the `using-lmux` skill at [`skills/using-lmux/SKILL.md`](skills/using-lmux/SKILL.md) for the canonical agent-side usage patterns.

## Requirements

| Platform | Requirement |
|---|---|
| All | Node.js >= 14 (for npm install), bash >= 4.0 |
| Linux | cmux-linux >= 1.0 OR tmux >= 3.0 |
| macOS | cmux (any version via Homebrew) |
| Windows | wmux (any version), bash via Git Bash / WSL / MSYS2 |

## Uninstall

```bash
npm rm -g @danielishi/lmux
# or, if installed via curl|bash:
sudo rm /usr/local/bin/lmux*
```

## Troubleshooting

- **`lmux: command not found`** — check that npm's global bin directory is on `PATH` (`npm config get prefix`/`bin`).
- **`lmux: neither cmux nor tmux found`** — install cmux-linux (.deb/.rpm) or fall back to `sudo apt install tmux`.
- **`lmux: cmux not found. Run: brew install cmux`** — macOS requires cmux; no tmux fallback on macOS.
- **`lmux: wmux not found`** — install wmux from [github.com/openwong2kim/wmux/releases](https://github.com/openwong2kim/wmux/releases).
- **`lmux: not inside a tmux session`** — every lmux command must run inside an active backend session. Start one first (`cmux new-session -s agents` / `tmux new -s agents`).

## License

MIT

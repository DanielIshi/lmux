# `lmux` command reference

`lmux` is a tmux-backed CLI for orchestrating Claude Code agents on Linux. It is API-compatible with `cmux` (macOS) and `wmux` (Windows) — the same flags, the same surface model, the same newline rules.

## Concepts

### Surface references

Every pane is addressed as `surface:N`, where `N` is a stable integer assigned by lmux when the pane is created. Surfaces are scoped to the active tmux session and survive splits, layout changes, and zoom toggles.

- The first/root pane of a session is `surface:1`.
- `lmux new-split` returns the new surface ID on stdout.
- `lmux tree --json` lists all surfaces with their parents, sizes, and TTY paths.

### Control key sequences

`lmux send-key` accepts symbolic names. The most common:

| Name | Effect |
|---|---|
| `return` / `enter` | Press Enter |
| `tab` | Press Tab |
| `escape` / `esc` | Press Escape |
| `space` | Press Space |
| `backspace` | Press Backspace |
| `up` / `down` / `left` / `right` | Arrow keys |
| `ctrl+c` | Interrupt (SIGINT) |
| `ctrl+d` | EOF / exit |
| `ctrl+l` | Clear screen |
| `ctrl+z` | Suspend |
| `pageup` / `pagedown` | Page navigation |

Compound modifiers use `+`: `ctrl+a`, `alt+f`, `shift+tab`.

### Newline handling

This is the single most common source of "agent hung" bugs. Internalize it.

- `lmux send "hello"` — types `hello`. **No Enter.**
- `lmux send "hello\n"` — types `hello` *and* presses Enter.
- `lmux send-key return` — presses Enter without typing anything.
- `lmux send "line1\nline2\n"` — types two lines and submits.

The wrappers (`lmux-send`, `lmux-read`, `lmux-send-key`) follow the same rules.

---

## Commands

### `lmux send`

Send literal text to a pane.

```
lmux send --surface surface:N "text"
```

- **Flags:**
  - `--surface surface:N` (required) — target pane
  - `"text"` (positional) — payload; `\n` is interpreted as Enter
- **Example:**
  ```
  lmux send --surface surface:2 "echo hello\n"
  ```
- **tmux equivalent:** `tmux send-keys -t <target> "echo hello" Enter`

### `lmux send-key`

Press a named key or key combo.

```
lmux send-key --surface surface:N <key>
```

- **Flags:**
  - `--surface surface:N` (required)
  - `<key>` (positional) — see Control key sequences above
- **Example:**
  ```
  lmux send-key --surface surface:1 ctrl+c
  ```
- **tmux equivalent:** `tmux send-keys -t <target> C-c`

### `lmux read-screen`

Read the current visible pane buffer.

```
lmux read-screen --surface surface:N [--scrollback] [--lines N]
```

- **Flags:**
  - `--surface surface:N` (required)
  - `--scrollback` — include history above the visible region
  - `--lines N` — limit output to the last N lines
- **Example:**
  ```
  lmux read-screen --surface surface:2 --lines 50
  ```
- **tmux equivalent:** `tmux capture-pane -p -t <target> [-S -]`

### `lmux new-split`

Split the current (or specified) pane and return the new surface ID.

```
lmux new-split right|down [--surface surface:N]
```

- **Args:**
  - `right` — vertical split (new pane on the right)
  - `down` — horizontal split (new pane below)
- **Output:** the new `surface:N` on stdout
- **Example:**
  ```
  NEW=$(lmux new-split right)
  lmux send --surface "$NEW" "claude\n"
  ```
- **tmux equivalent:** `tmux split-window -h` / `-v`

### `lmux close-surface`

Kill a pane.

```
lmux close-surface --surface surface:N
```

- **tmux equivalent:** `tmux kill-pane -t <target>`

### `lmux tree`

Dump the pane hierarchy.

```
lmux tree [--all] [--json]
```

- **Flags:**
  - `--all` — include every workspace (tmux window), not just the active one
  - `--json` — emit machine-readable JSON
- **Example:**
  ```
  lmux tree --all --json | jq '.workspaces[].surfaces[].id'
  ```

### `lmux identify`

Verify lmux is functional in the current environment. Prints the lmux version, tmux version, active session/window/pane, and exits non-zero if anything is off.

```
lmux identify
```

### `lmux list-workspaces`

List workspaces (tmux windows) in the active session.

```
lmux list-workspaces
```

- **tmux equivalent:** `tmux list-windows`

### `lmux notify`

Fire a desktop notification (best-effort; uses `notify-send` if available).

```
lmux notify --title "Build done" --body "All tests passed"
```

---

## Wrapper scripts

`lmux-send`, `lmux-read`, `lmux-send-key` are the recommended entrypoints for agents. They mirror the bare verbs but:

- Auto-resolve `surface:N` against the active workspace (no need to pass session/window).
- Normalize newlines.
- Emit the same exit codes as the underlying commands.

Use the wrappers in skills and orchestration loops; use the bare verbs only when you need precise control over a non-active workspace.

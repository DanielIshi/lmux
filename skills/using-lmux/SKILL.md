---
name: using-lmux
description: >
  Use lmux to orchestrate Claude Code agents in tmux panes on Linux.
  Trigger on: lmux operations, coordinating agents in tmux, Linux multi-agent
  sessions, lmux send/read/split commands.
allowed-tools:
  - Bash
---

# Using lmux

`lmux` is a thin tmux wrapper that mirrors the `cmux` CLI so Claude Code can drive panes on
Linux servers exactly the same way it drives them on macOS. Use this skill whenever you need
to spin up, talk to, or read from agents running in tmux.

## Prerequisites

- `tmux >= 3.2` installed on the host.
- `lmux` on `$PATH` (the `lmux`, `lmux-send`, `lmux-read`, `lmux-send-key` wrappers).
- Running inside a tmux session (`$TMUX` set) for surface refs to resolve.

If `$TMUX` is unset, start one first:
```bash
lmux new-session -s agents
```

## Surface References

A "surface" is a tmux pane addressed as `session:window.pane` or shorthand `session:N` (pane
index inside the active window). Discover them with:

```bash
lmux tree --all --json
```

Returns a JSON tree of sessions → windows → panes with their surface refs and current
command. Use this to pick a target before sending input.

## Core Commands

### List

```bash
lmux list-workspaces            # all tmux sessions
lmux tree --all --json          # full hierarchy as JSON
```

### Split / new pane

```bash
lmux new-split right            # split current pane to the right
lmux new-split down             # split downwards
lmux new-session -s mywork      # brand-new session
```

### Send a command

`lmux-send` writes literal text to a pane. **You must include the trailing `\n`** — without
it the shell will not execute the line.

```bash
lmux-send --surface agents:1 "ls -la\n"
lmux-send --surface agents:2 "claude --print 'summarize ./README.md'\n"
```

### Read pane output

```bash
lmux-read --surface agents:1            # current visible buffer
lmux-read --surface agents:1 --lines 200  # last 200 lines of scrollback
```

### Send a key

For control keys and special keys, use `lmux-send-key` (not `lmux-send`):

```bash
lmux-send-key --surface agents:1 return
lmux-send-key --surface agents:1 c-c       # Ctrl-C
lmux-send-key --surface agents:1 c-d       # Ctrl-D (EOF / exit)
```

## Orchestration Pattern

A typical multi-agent run looks like this:

1. **Bootstrap panes.** One `lmux new-split` per agent; label by setting the pane title:
   ```bash
   lmux-send --surface agents:2 $'printf "\\033]2;researcher\\007"\n'
   ```
2. **Dispatch.** Send each agent a one-shot Claude invocation wrapped in markers so output
   capture is deterministic:
   ```bash
   lmux-send --surface agents:2 \
     "echo '=== START r1 ===' && claude --print 'task A' && echo '=== END r1 ==='\n"
   ```
3. **Poll.** Loop on `lmux-read` every ~2 seconds; stop when `=== END r1 ===` appears or you
   hit a timeout.
4. **Collect.** Slice the buffer between the START/END markers, strip ANSI, hand the result
   back to the orchestrator.
5. **Aggregate.** Merge per-pane results into a single summary for the user.

## Newline & Quoting Rules

- `lmux-send` does **not** add a newline. Always end commands with `\n`.
- Use double quotes around the payload so `\n` is interpreted by the shell.
- For payloads that contain literal `$` or backticks, prefer single quotes and embed `\n` via
  `$'...\n'` (Bash ANSI-C quoting):
  ```bash
  lmux-send --surface agents:1 $'echo "$HOME"\n'
  ```
- `lmux-send-key` takes a key name (e.g. `return`, `c-c`, `tab`, `up`), not raw text.

## Examples

### Two parallel researchers

```bash
lmux new-split right
lmux new-split down
# pane indices are now agents:1 (orchestrator), agents:2, agents:3

lmux-send --surface agents:2 \
  "echo '=== START a ===' && claude --print 'summarize repo X' && echo '=== END a ==='\n"
lmux-send --surface agents:3 \
  "echo '=== START b ===' && claude --print 'summarize repo Y' && echo '=== END b ==='\n"

# Poll
for pane in agents:2 agents:3; do
  until lmux-read --surface "$pane" | grep -q "=== END "; do sleep 2; done
done

# Collect
lmux-read --surface agents:2 --lines 500 \
  | sed -n '/=== START a ===/,/=== END a ===/p'
```

### Cancel a runaway agent

```bash
lmux-send-key --surface agents:2 c-c
```

### Tear down a session

```bash
lmux-send-key --surface agents:1 c-d   # exit shell in pane 1
# or, kill the whole session:
tmux kill-session -t agents
```

## Tips

- Keep one orchestrator pane that runs `claude` interactively and lets it drive the rest via
  these commands. It scales much better than juggling sessions by hand.
- Always wrap fan-out work in START/END markers. Scrollback-based completion detection
  without markers is fragile.
- `lmux tree --all --json` is cheap — re-run it whenever pane indices might have shifted
  (e.g. after a `kill-pane`).
- For cross-server work, run lmux inside a tmux session on the remote host and drive it over
  SSH; the surface refs are local to that host's tmux server.

# `lmux-team` — Multi-agent orchestration with lmux

This guide shows how to drive multiple Claude Code agents from a single lead process using lmux. It assumes you've read [`lmux.md`](lmux.md) and understand surfaces, newline rules, and the wrapper scripts.

## Creating a 2-agent session

The canonical "lead + worker" layout: a left pane running the orchestrator, a right pane running a worker agent.

```bash
# 1. Start a dedicated tmux session (detached, so we can drive it from outside)
tmux new-session -d -s agents -x 200 -y 50

# 2. Confirm the root pane
lmux identify
# → session=agents, window=0, surface=surface:1

# 3. Split right to create the worker pane
WORKER=$(lmux new-split right)
# → surface:2

# 4. Launch claude in each pane
lmux send --surface surface:1 "claude\n"
lmux send --surface "$WORKER"  "claude\n"

# 5. Wait for both to settle, then dispatch
sleep 3
lmux send --surface "$WORKER" "Read README.md and summarize it in 3 bullets.\n"
```

The lead pane is now free to receive its own prompts, monitor the worker, or spawn more splits.

## The orchestration loop

This is the pattern you'll use 90% of the time: dispatch a task, poll for completion, collect the result, clean up.

```bash
dispatch() {
    local surface="$1" prompt="$2"
    lmux send --surface "$surface" "$prompt\n"
}

wait_for_idle() {
    # Poll until the pane stops changing for `stable_for` seconds,
    # or until `timeout` seconds elapse.
    local surface="$1" timeout="${2:-300}" stable_for="${3:-5}"
    local last="" now="" stable_since=$SECONDS deadline=$((SECONDS + timeout))

    while [ $SECONDS -lt $deadline ]; do
        now=$(lmux read-screen --surface "$surface" --lines 40)
        if [ "$now" = "$last" ]; then
            if [ $((SECONDS - stable_since)) -ge "$stable_for" ]; then
                return 0
            fi
        else
            last="$now"
            stable_since=$SECONDS
        fi
        sleep 1
    done
    return 1   # timed out
}

collect() {
    local surface="$1"
    lmux read-screen --surface "$surface" --scrollback
}

cleanup() {
    local surface="$1"
    lmux send-key --surface "$surface" ctrl+c   # interrupt
    sleep 1
    lmux send --surface "$surface" "/exit\n"    # graceful claude exit
    sleep 1
    lmux close-surface --surface "$surface"
}

# Usage
WORKER=$(lmux new-split right)
lmux send --surface "$WORKER" "claude\n"
sleep 3
dispatch       "$WORKER" "Summarize README.md in 3 bullets."
wait_for_idle  "$WORKER" 180 5 || echo "Worker timed out"
RESULT=$(collect "$WORKER")
cleanup        "$WORKER"
echo "$RESULT"
```

### Tuning the loop

- **`stable_for`** — raise it for agents that pause mid-thought (3–10 s typical).
- **`timeout`** — set generously; a Claude task that exceeds it is almost always stuck, not slow.
- **Polling cadence** — 1 s is the sweet spot. Faster wastes CPU on `capture-pane`; slower delays the next dispatch.
- **Idempotency** — always design tasks so re-dispatching is safe; transient network blips happen.

## Cross-server pattern (SSH pane + lmux)

To drive an agent on another machine, dedicate a pane to an SSH session and treat it like any other surface.

```bash
REMOTE=$(lmux new-split down)
lmux send --surface "$REMOTE" "ssh user@host\n"
sleep 2                                              # wait for login
lmux send --surface "$REMOTE" "cd /srv/app && claude\n"
sleep 3
lmux send --surface "$REMOTE" "Show me the last 20 log lines.\n"
```

Caveats:

- **Authentication** — use key-based SSH; don't expect the orchestrator to type passwords.
- **Liveness** — keepalives (`ServerAliveInterval 30` in `~/.ssh/config`) prevent silent disconnects from breaking the polling loop.
- **Detection** — `lmux read-screen` shows whatever the remote terminal renders. If the remote shell prompt looks identical to the local one, distinguish them with a unique `PS1` over SSH.
- **Cleanup** — exit the remote shell *before* closing the surface to avoid orphaned remote processes.

## Integration with the agent-mux skill

The `agent-mux` skill (shared across wmux/cmux/lmux) wraps this entire pattern in a stable, declarative interface:

- It picks the right backend (`wmux` / `cmux` / `lmux`) based on the host OS — your skill code doesn't change.
- It provides ready-made helpers for dispatch / wait / collect / cleanup with sane defaults.
- It coordinates multiple worker surfaces (fan-out / fan-in) and aggregates results.

See the `using-lmux` skill (`skills/using-lmux/SKILL.md`) for the Linux-specific notes, and the `agent-mux` skill for the cross-platform orchestration API. When writing a new orchestration skill, prefer `agent-mux` over driving `lmux` directly — it's what guarantees your skill works unchanged on macOS and Windows too.

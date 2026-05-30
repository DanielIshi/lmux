#!/usr/bin/env bash
# Install lmux — symlink bin/ scripts to /usr/local/bin/
set -euo pipefail

REPO_URL="https://github.com/DanielIshi/lmux.git"
INSTALL_DIR="${LMUX_INSTALL_DIR:-/usr/local/bin}"
SRC_DIR="${LMUX_SRC_DIR:-$HOME/.local/share/lmux}"

log()  { printf '\033[1;34m[lmux]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[lmux]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[lmux]\033[0m %s\n' "$*" >&2; exit 1; }

# 1. Check tmux
if ! command -v tmux >/dev/null 2>&1; then
    die "tmux is required but not installed. Install it first (e.g. 'sudo apt install tmux' or 'sudo dnf install tmux'), then re-run this script."
fi

TMUX_VERSION="$(tmux -V | awk '{print $2}')"
log "Found tmux $TMUX_VERSION"

# 2. Check bash
BASH_MAJOR="${BASH_VERSINFO[0]:-0}"
if [ "$BASH_MAJOR" -lt 4 ]; then
    die "bash >= 4.0 required (found $BASH_VERSION)"
fi

# 3. Acquire source
if [ -n "${LMUX_LOCAL_PATH:-}" ] && [ -d "$LMUX_LOCAL_PATH" ]; then
    log "Using local source at $LMUX_LOCAL_PATH"
    SRC_DIR="$LMUX_LOCAL_PATH"
elif [ -d "$SRC_DIR/.git" ]; then
    log "Updating existing checkout at $SRC_DIR"
    git -C "$SRC_DIR" pull --ff-only
else
    log "Cloning $REPO_URL into $SRC_DIR"
    mkdir -p "$(dirname "$SRC_DIR")"
    git clone --depth 1 "$REPO_URL" "$SRC_DIR"
fi

[ -d "$SRC_DIR/bin" ] || die "Expected $SRC_DIR/bin to exist"

# 4. Symlink bin/ entries
SUDO=""
if [ ! -w "$INSTALL_DIR" ]; then
    if command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
        log "$INSTALL_DIR is not writable — using sudo"
    else
        die "$INSTALL_DIR is not writable and sudo is unavailable. Re-run with LMUX_INSTALL_DIR=\$HOME/.local/bin"
    fi
fi

$SUDO mkdir -p "$INSTALL_DIR"
for src in "$SRC_DIR"/bin/lmux*; do
    [ -f "$src" ] || continue
    name="$(basename "$src")"
    target="$INSTALL_DIR/$name"
    $SUDO ln -sf "$src" "$target"
    $SUDO chmod +x "$src"
    log "Linked $name → $target"
done

# 5. Verify
if ! command -v lmux >/dev/null 2>&1; then
    warn "lmux not found on PATH. Add $INSTALL_DIR to your PATH and re-run 'lmux identify'."
    exit 1
fi

log "Verifying install …"
if lmux identify; then
    log "lmux installed successfully."
else
    die "'lmux identify' failed. Check your tmux setup and PATH."
fi

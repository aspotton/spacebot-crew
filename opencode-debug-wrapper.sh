#!/usr/bin/env bash
# ============================================================================
# OpenCode Debug Wrapper Script
# ============================================================================
# This script wraps the actual opencode binary to capture:
# - All command-line arguments
# - All environment variables
# - Working directory
# - Stdout/stderr output
# - Process lifecycle events
#
# The output is timestamped and prefixed for easy filtering in docker logs.
#
# Usage:
#   ./scripts/opencode-debug-wrapper.sh serve --port 12345
#
# Then in your config.toml, set:
#   [defaults.opencode]
#   path = "/full/path/to/scripts/opencode-debug-wrapper.sh"
# ============================================================================

set -uo pipefail

# Colors for terminal output (optional)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Timestamp format
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")

# Log function with color and timestamp
log() {
    local level="$1"
    local color="$2"
    shift 2
    echo -e "${color}[${TIMESTAMP}] [OPCODE-DBG] [${level}]${NC} $*"
}

# Determine log file location with fallback
LOG_FILE="/data/opencode-wrapper.log"
if [ ! -w "$(dirname "$LOG_FILE")" ] 2>/dev/null; then
    LOG_FILE="/tmp/opencode-wrapper.log"
fi

# Log to stderr for all output
log_stderr() {
    local level="$1"
    shift
    local msg="[${TIMESTAMP}] [OPCODE-DBG] [${level}] $*"
    echo -e "$msg" >&2
    # Also append to log file
    echo "$msg" >> "$LOG_FILE" 2>/dev/null
}

# ============================================================================
# SECTION 1: COMMAND LINE CAPTURE
# ============================================================================
log_stderr "INFO" "=========================================="
log_stderr "INFO" "OpenCode Debug Wrapper Started"
log_stderr "INFO" "=========================================="
log_stderr "INFO" "Wrapper script: $0"
log_stderr "INFO" "Original binary: $1"
log_stderr "INFO" "Full command: $*"

# Store the original binary path
OPCODE_BINARY="/usr/local/bin/opencode"

if [ -z "$OPCODE_BINARY" ]; then
    log_stderr "ERROR" "No binary path provided. Usage: $0 <opencode-binary> <args...>"
    exit 1
fi

if [ ! -f "$OPCODE_BINARY" ]; then
    log_stderr "ERROR" "Binary not found: $OPCODE_BINARY"
    exit 1
fi

if [ ! -x "$OPCODE_BINARY" ]; then
    log_stderr "ERROR" "Binary not executable: $OPCODE_BINARY"
    exit 1
fi

# ============================================================================
# SECTION 2: ENVIRONMENT VARIABLE DUMP
# ============================================================================
log_stderr "INFO" ""
log_stderr "INFO" "--- Environment Variables ---"
log_stderr "INFO" "Total env vars: $(env | wc -l)"

# Filter and log relevant environment variables
# Group by category for easier reading

# Node.js related
log_stderr "INFO" "[Node.js]"
env | grep -E '^(NODE_|npm_|npm_config_|YARN_|BUN_)' | sort | while read -r line; do
    log_stderr "INFO" "  $line"
done

# OpenCode specific
log_stderr "INFO" "[OpenCode]"
env | grep -E '^OPENCODE_' | sort | while read -r line; do
    log_stderr "INFO" "  $line"
done

# Path and home
log_stderr "INFO" "[Paths]"
env | grep -E '^(PATH|HOME|PWD|XDG_|TMP|TEMP|TMPDIR)' | sort | while read -r line; do
    log_stderr "INFO" "  $line"
done

# User/Shell
log_stderr "INFO" "[User/Shell]"
env | grep -E '^(USER|SHELL|LANG|LC_|TERM)' | sort | while read -r line; do
    log_stderr "INFO" "  $line"
done

# Spacebot specific
log_stderr "INFO" "[Spacebot]"
env | grep -E '^SPACEBOT_' | sort | while read -r line; do
    log_stderr "INFO" "  $line"
done

# Config content (may contain sensitive data - log length only)
if [ -n "${OPENCODE_CONFIG_CONTENT:-}" ]; then
    log_stderr "INFO" "[OpenCode Config]"
    log_stderr "INFO" "  OPENCODE_CONFIG_CONTENT length: ${#OPENCODE_CONFIG_CONTENT} bytes"
    log_stderr "INFO" "  OPENCODE_CONFIG_CONTENT (first 200 chars): ${OPENCODE_CONFIG_CONTENT:0:200}..."
    log_stderr "INFO" "  OPENCODE_CONFIG_CONTENT: ${OPENCODE_CONFIG_CONTENT}"
else
    log_stderr "INFO" "[OpenCode Config]"
    log_stderr "INFO" "  OPENCODE_CONFIG_CONTENT: not set"
fi

log_stderr "INFO" "----------------------------------------"

# ============================================================================
# SECTION 3: WORKING DIRECTORY AND PROCESS INFO
# ============================================================================
log_stderr "INFO" ""
log_stderr "INFO" "--- Process Context ---"
log_stderr "INFO" "Current directory: $(pwd)"
log_stderr "INFO" "Current user: $(whoami)"
log_stderr "INFO" "PID: $$"
log_stderr "INFO" "Parent PID: $PPID"
log_stderr "INFO" "Start time: $(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")"

# Check if binary exists and get its info
log_stderr "INFO" ""
log_stderr "INFO" "--- Binary Information ---"
log_stderr "INFO" "Binary path: $OPCODE_BINARY"
log_stderr "INFO" "Binary size: $(stat -c%s "$OPCODE_BINARY" 2>/dev/null || stat -f%z "$OPCODE_BINARY" 2>/dev/null || echo "unknown") bytes"
log_stderr "INFO" "Binary permissions: $(stat -c%a "$OPCODE_BINARY" 2>/dev/null || stat -f%Lp "$OPCODE_BINARY" 2>/dev/null || echo "unknown")"
log_stderr "INFO" "Binary type: $(file -b "$OPCODE_BINARY" 2>/dev/null || echo "unknown")"

# Check if it's a script or binary
if [ -x "$OPCODE_BINARY" ]; then
    if head -1 "$OPCODE_BINARY" 2>/dev/null | grep -q '^#!'; then
        log_stderr "INFO" "Shebang: $(head -1 "$OPCODE_BINARY")"
    fi
fi

# ============================================================================
# SECTION 4: ARGS DUMP
# ============================================================================
log_stderr "INFO" ""
log_stderr "INFO" "--- Command Line Arguments ---"
log_stderr "INFO" "Argument count: $#"
# Preserve original args before iterating - DO NOT shift positional args
ARGS=("$@")
ARG_NUM=1
for arg in "${ARGS[@]}"; do
    log_stderr "INFO" "  Arg $ARG_NUM: $arg"
    ARG_NUM=$((ARG_NUM + 1))
done
log_stderr "INFO" "----------------------------------------"

# ============================================================================
# SECTION 5: EXECUTE ORIGINAL COMMAND
# ============================================================================
log_stderr "INFO" ""
log_stderr "INFO" "--- Starting OpenCode Process ---"
log_stderr "INFO" "Executing: $OPCODE_BINARY $*"
log_stderr "INFO" ""

# Check if "serve" command is being used and --pure is not already present
# This ensures opencode runs in headless mode within Docker
HAS_SERVE=false
HAS_PURE=false
for arg in "$@"; do
    if [ "$arg" = "serve" ]; then
        HAS_SERVE=true
    fi
    if [ "$arg" = "--pure" ]; then
        HAS_PURE=true
    fi
done

# shortcut this for now
#HAS_PURE=true

# Add --pure flag automatically when serve is detected without it
if [ "$HAS_SERVE" = true ] && [ "$HAS_PURE" = false ]; then
    log_stderr "INFO" "Detected 'serve' command without '--pure' flag. Adding --pure for headless mode."
    exec "$OPCODE_BINARY" "$@" --pure
fi

# Execute the actual opencode command directly
# This allows proper stdin/stdout communication with Spacebot
# while still capturing all the debug info from sections 1-4
exec "$OPCODE_BINARY" "$@"

# ============================================================================
# SECTION 6: EXIT HANDLING
# ============================================================================
# exec replaces the current shell process, so this section never executes.
# Exit code is automatically propagated by exec.

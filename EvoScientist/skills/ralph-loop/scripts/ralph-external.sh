#!/usr/bin/env bash
# Ralph Loop — external driver for EvoScientist
#
# Repeatedly calls EvoSci with the same prompt across separate sessions.
# Each session sees previous work in workspace files.
#
# Usage:
#   bash ralph-external.sh "Your task prompt" [--max-iterations N] [--completion-promise TEXT]
#
# Example:
#   bash ralph-external.sh "Fix all lint errors in src/" --max-iterations 10 --completion-promise "LINT CLEAN"

set -euo pipefail

PROMPT=""
MAX_ITERATIONS=20
PROMISE=""

# Parse arguments
while [[ $# -gt 0 ]]; do
    case "$1" in
        --max-iterations)
            MAX_ITERATIONS="$2"
            shift 2
            ;;
        --completion-promise)
            PROMISE="$2"
            shift 2
            ;;
        *)
            if [[ -z "$PROMPT" ]]; then
                PROMPT="$1"
            fi
            shift
            ;;
    esac
done

if [[ -z "$PROMPT" ]]; then
    echo "Usage: ralph-external.sh \"prompt\" [--max-iterations N] [--completion-promise TEXT]"
    exit 1
fi

echo "=== Ralph Loop (External) ==="
echo "Prompt: $PROMPT"
echo "Max iterations: $MAX_ITERATIONS"
echo "Completion promise: ${PROMISE:-none}"
echo ""

for ((i = 1; i <= MAX_ITERATIONS; i++)); do
    echo "--- Iteration $i / $MAX_ITERATIONS ---"

    OUTPUT=$(EvoSci --prompt "$PROMPT" --auto-approve --no-thinking 2>&1) || true
    echo "$OUTPUT"

    # Check for completion promise
    if [[ -n "$PROMISE" ]] && echo "$OUTPUT" | grep -qi "$PROMISE"; then
        echo ""
        echo "=== Completion promise detected: $PROMISE ==="
        echo "=== Ralph Loop finished after $i iterations ==="
        exit 0
    fi

    echo ""
done

echo "=== Ralph Loop stopped: max iterations ($MAX_ITERATIONS) reached ==="
exit 0

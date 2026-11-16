#!/usr/bin/env bash

# Claude Code PreToolUse hook, called before a command.

# Detects whether the command runs Odoo tests. If it does, calls test-gate,
# which checks that enough memory is available. If it isn't, blocks the
# command right away instead of waiting: a hook shows nothing while it runs,
# so a long wait in it looks like a hang. Claude is told why and how to wait,
# and the wait then shows up as a tool call of its own.
# The lock is still waited for, briefly: the previous run keeps it for
# TEST_GATE_HOLD seconds while it starts up.

if ! cmd=$(jq --raw-output '.tool_input.command // ""'); then
    echo "test-gate-hook: can't read the command from the hook input;" \
        "the command runs without the memory check." >&2
    exit 1
fi

if grep --quiet --extended-regexp -- '--test-(enable|tags|file)' <<< "$cmd"; then
    # exit code 2 blocks the command and sends stderr to Claude
    # https://code.claude.com/docs/en/hooks#exit-code-2
    if ! TEST_GATE_MAX_WAIT=0 TEST_GATE_LOCK_WAIT=60 test-gate; then
        echo "test-gate-hook: the command was not run. Tell the user, then wait" \
            "for memory with 'TEST_GATE_HOLD=0 test-gate' run in the background" \
            "(it waits up to 14 minutes and exits 0 once enough memory is free)," \
            "and retry the command when it does." >&2
        exit 2
    fi
fi
exit 0

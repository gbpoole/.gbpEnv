#!/bin/bash

. .test/assert/assert.sh

# Sourcing the following files should return 0
# Note that .zshrc must be sourced (as zsh does at startup), not executed:
# zsh runs preexec hooks for each command of an executed script, which
# makes the prompt's terminal-title hook print spurious output.
assert_raises "zsh -c 'source ./.zshrc'" 0

# ... they should also output nothing ...
assert "zsh -c 'source ./.zshrc' 2>&1" ""

# end of test suite
assert_end zsh_config_tests

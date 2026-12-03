#!/bin/bash

. .test/assert/assert.sh

# Sourcing the following files should return 0
# Note that .zshrc needs executable permissions for this
assert_raises "./.zshrc" 0

# ... they should also output nothing ...
assert "./.zshrc 2>&1" ""

# end of test suite
assert_end zsh_config_tests

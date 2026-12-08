#!/bin/bash

. .test/assert/assert.sh

# The Migrations in .gbpEnv/migrate.sh, run against a scratch Install
# directory.  Each must act only when needed, be silent otherwise, and never
# change a file that already exists.  (A minimal PATH keeps this machine's
# juliaup out of it.)
tmp=$(mktemp -d)
migrate() { PATH=/usr/bin:/bin sh .gbpEnv/migrate.sh $tmp; }

# A fresh install gets a header-only .gbpenv-config.local, and is told so
assert "migrate | grep -c 'created $tmp/.gbpenv-config.local'" "1"
assert "grep -c -v '^#' $tmp/.gbpenv-config.local" "0"

# Running again changes nothing and says nothing
assert "migrate" ""

# An existing settings file is left alone
echo GBP_QUEUE_TYPE=SLURM > $tmp/.gbpenv-config.local
migrate > /dev/null
assert "cat $tmp/.gbpenv-config.local" "GBP_QUEUE_TYPE=SLURM"

# Installer lines that .profile now covers are pointed out, not removed
echo '. "$HOME/.cargo/env"' > $tmp/.zshenv.local
assert "migrate" "gbpEnv migrate: $tmp/.zshenv.local has cargo or juliaup lines that .profile now covers; remove them."
assert "cat $tmp/.zshenv.local" '. "$HOME/.cargo/env"'

rm -rf $tmp

# end of test suite
assert_end migrate_tests

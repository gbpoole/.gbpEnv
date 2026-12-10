#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh

# Interactive and login shells (on a pseudo-terminal, as in a real terminal)
# must start with exit status 0 and print nothing.  These read the installed
# startup files from $HOME, so run them after installing the packages.
#
# On Linux, interactive login shells attach to tmux unless they are already
# inside it; TMUX is set here to skip that (test_startup_env.sh tests it).
# The Login report is off too (test_login_report.sh tests it).
start() { on_tty "TMUX=gbpenv-test GBP_LOGIN_REPORT=false $(command -v $1) $2 -c true"; }

for sh in bash zsh; do
    for opts in -i -il; do
        assert_raises "start $sh $opts" 0
        assert "start $sh $opts" ""
    done
done

# end of test suite
assert_end interactive_startup_tests

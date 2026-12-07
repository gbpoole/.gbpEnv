#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh

# Interactive and login shells (on a pseudo-terminal, as in a real terminal)
# must start with exit status 0 and print nothing.  These read the installed
# startup files from $HOME, so run them after installing the packages.
#
# On Linux, .bashrc auto-attaches to tmux in interactive shells that aren't
# already inside tmux; TMUX is set here to skip that (the attach itself is
# not tested).
start() { on_tty "TMUX=gbpenv-test $(command -v $1) $2 -c true"; }

for sh in bash zsh; do
    for opts in -i -il; do
        assert_raises "start $sh $opts" 0
        assert "start $sh $opts" ""
    done
done

# end of test suite
assert_end interactive_startup_tests

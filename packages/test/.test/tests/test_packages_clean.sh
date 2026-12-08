#!/bin/bash

. .test/assert/assert.sh

# Packages must hold only tracked content.  Stow folds a directory that no
# other Package shares into a single link, so a tool that writes into such a
# directory in $GBP_HOME writes into the repo instead.  Untracked files there
# are machine content heading for a public repo, and git can't record empty
# directories, so both mean something was written through a folded link.
# Move the content out (e.g. to a *.local file), or add it to .gitignore if
# it belongs there.
repo=.gbpEnv

# Untracked files that .gitignore doesn't account for
untracked() {
    git -C $repo ls-files --others --exclude-standard packages
}

# Empty directories, outside submodules and ignored paths
empty_dirs() {
    local prune=() path
    for path in $(git -C $repo config -f .gitmodules --get-regexp '\.path$' | cut -d' ' -f2); do
        prune+=(-path "$path" -prune -o)
    done
    (cd $repo && find packages "${prune[@]}" -type d -empty -print) | while read -r path; do
        git -C $repo check-ignore -q "$path" || echo "$path"
    done
}

assert "untracked" ""
assert "empty_dirs" ""

# end of test suite
assert_end packages_clean

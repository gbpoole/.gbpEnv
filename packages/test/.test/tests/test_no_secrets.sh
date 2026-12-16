#!/bin/bash

. .test/assert/assert.sh

# Nothing secret or machine-specific in the tracked files (the repo and the
# Editor's fork are public): no private keys or tokens, and no IP addresses,
# institutional hostnames, home directories or email addresses but those
# allowed below.  It scans gbpEnv's files and the Editor's (the fork); the
# other submodules are third parties' own.  GitHub's push protection also
# rejects a push holding a known kind of token.
repo=.gbpEnv
files() {
    git -C $repo ls-files -s | awk '$1 != 160000 { print $4 }'
    git -C $repo/packages/vim/.config/nvim ls-files 2> /dev/null | sed 's|^|packages/vim/.config/nvim/|'
}

# What may appear, as an extended regex matched against what was found:
# test data, the netmask, the homepage the README links to, the test
# container's user and Homebrew's Linux home, GitHub's ssh address, and the
# author's address (in .gitconfig and the README, as in every commit), and the
# docs site's theme, pinned as owner/repo@version
allowed='^(10\.0\.0\.[12]|255\.255\.255\.255|www\.astronomy\.swin\.edu\.au/?|/home/(tester|linuxbrew)|git@github\.com|[A-Za-z0-9._%+-]+@users\.noreply\.github\.com|noreply@anthropic\.com|gbpoole@gmail\.com|just-the-docs@v[0-9.]+)$'

# Print '<file>:<line>:<match>' for each match of extended regex $1 that
# isn't allowed
scan() {
    files | while read -r f; do
        [ -f "$repo/$f" ] || continue
        grep -InoE "$1" "$repo/$f" 2> /dev/null | while IFS= read -r hit; do
            match=${hit#*:}
            match=${match#*:}
            match=$(printf '%s' "$match" | sed -E 's/^[^0-9A-Za-z/._%+-]+//; s/[^0-9A-Za-z/._%+-]+$//')
            [[ $match =~ $allowed ]] || printf '%s:%s\n' "$f" "$hit"
        done
    done
}

assert "scan 'BEGIN [A-Z ]*PRIVATE KEY'" ""
# GitHub, Anthropic, OpenAI, AWS, Slack and Google tokens, and UUIDs (a
# Codecov token was one)
assert "scan 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-ant-[A-Za-z0-9_-]{10,}|sk-[A-Za-z0-9]{32,}|AKIA[0-9A-Z]{16}|xox[abprs]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{35}|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'" ""
assert "scan '(^|[^0-9.])([0-9]{1,3}\.){3}[0-9]{1,3}([^0-9.]|$)'" ""
assert "scan '[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.(edu\.au|edu|ac\.[a-z]{2}|ca|org\.au)([^A-Za-z0-9.-]|$)'" ""
assert "scan '/(Users|home)/[a-z][a-z0-9_-]+'" ""
assert "scan '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+'" ""

# end of test suite
assert_end no_secrets_tests

#!/bin/bash

. .test/assert/assert.sh

# The Dependencies (bin/lib/deps.sh): each line well formed, each listed in
# docs/dependencies.md, and each make target that installs one there to
# run (a dry run fails for a target that doesn't exist)
. .gbpEnv/packages/bin/bin/lib/deps.sh
doc=.gbpEnv/docs/dependencies.md

malformed=
while read -r name tier os probe min target formula rest <&3; do
    [ -n "$name" ] || continue
    case $tier in required|core|optional|research) ;; *) malformed="$malformed $name" ;; esac
    case $os in any|mac|linux) ;; *) malformed="$malformed $name" ;; esac
    case $probe in cmd:?*|dir:?*|lib:?*) ;; *) malformed="$malformed $name" ;; esac
    case $min in -|[0-9]*) ;; *) malformed="$malformed $name" ;; esac
    case $target in -|3rd_Party/?*|gbpEnv/?*) ;; *) malformed="$malformed $name" ;; esac
    case $formula in -|[a-z]*) ;; *) malformed="$malformed $name" ;; esac
    [ -z "$rest" ] || malformed="$malformed $name"
    # A row of the docs' tables names it
    grep -qE "^\| ([^|]*[ ,])?$name([ ,][^|]*)? \|" $doc || malformed="$malformed $name(docs)"
    case $target in
        3rd_Party/*) assert_raises "make -n -C 3rd_Party ${target#*/} > /dev/null 2>&1" 0 ;;
        gbpEnv/*) assert_raises "make -n -f .gbpEnv/Makefile ${target#*/} > /dev/null 2>&1" 0 ;;
    esac
done 3<<EOF
$gbp_deps
EOF
assert "echo $malformed" ""

# Names are unique
assert "sed -n 's/^\([a-z][^ ]*\) .*/\1/p' <<< \"\$gbp_deps\" | sort | uniq -d" ""

# end of test suite
assert_end dependencies_tests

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

# The release builds' recorded SHA-256 hashes are those of their versions
# (so a version bump without 'make checksums' fails here, not on install).
# It downloads them (~200 MB), so it's skipped offline, and with
# GBPENV_SKIP_CHECKSUMS=1 (CI's runs for a PR or push that leaves
# 3rd_Party/Makefile alone).
if [ "${GBPENV_SKIP_CHECKSUMS:-0}" = 1 ]; then
    echo "test_dependencies.sh: GBPENV_SKIP_CHECKSUMS=1, so the release builds' hashes aren't checked" >&2
elif curl -fsI --max-time 10 https://github.com > /dev/null 2>&1; then
    assert "make -s -C 3rd_Party checksums 2>&1 | diff - <(grep '^SHA256-' 3rd_Party/Makefile)" ""
else
    echo "test_dependencies.sh: offline, so the release builds' hashes aren't checked" >&2
fi

# end of test suite
assert_end dependencies_tests

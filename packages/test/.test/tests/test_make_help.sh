#!/bin/bash

. .test/assert/assert.sh

# Targets are documented by '#> <usage> | <description>' lines, which
# 'make help' and the gbpenv command list.  Every documented target must
# exist, with a description, and 'make help' must list them all.
makefiles=".gbpEnv/Makefile .test/Makefile 3rd_Party/Makefile"

# The target named by each '#>' line of Makefile $1 ('<pkg>' as 'bash',
# '<test>' as this script)
documented() {
    sed -n 's/^#> \([^ |]*\).*/\1/p' $1 \
        | sed 's/^<pkg>/bash/; s/^<test>/test_make_help/'
}

# The '#>' lines of Makefile $1 without a usage and a description
undescribed() { grep '^#> ' $1 | grep -v '^#> [^|]* | ..*'; }

for mf in $makefiles; do
    for target in $(documented $mf); do
        # A dry run fails for a target that doesn't exist
        assert_raises "make -n -f $mf $target > /dev/null 2>&1" 0
    done
    # Each line has a usage and a description
    assert "undescribed $mf" ""
done

# make help lists every documented target of .gbpEnv/Makefile
assert "make -s -f .gbpEnv/Makefile help | tail -n +2 | wc -l | tr -d ' '" \
    "$(grep -c '^#> ' .gbpEnv/Makefile)"

# ... and so does 3rd_Party's
assert "make -s -C 3rd_Party help | tail -n +2 | wc -l | tr -d ' '" \
    "$(grep -c '^#> ' 3rd_Party/Makefile)"

# end of test suite
assert_end make_help_tests

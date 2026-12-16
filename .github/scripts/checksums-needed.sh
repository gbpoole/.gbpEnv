#!/bin/bash
# For CI (ci.yml): print GBPENV_SKIP_CHECKSUMS=1, for $GITHUB_ENV, when this
# run needn't download the release builds to check their hashes: a PR or
# push that leaves 3rd_Party/Makefile (their versions and hashes) alone.
# A cold run (COLD=true), a manual one, or one whose base can't be found
# checks them.
[ "$COLD" = true ] && exit 0
base=${PR_BASE:-$PUSH_BEFORE}
[ -n "$base" ] || exit 0
if git cat-file -e "$base^{commit}" 2> /dev/null \
    && git diff --quiet "$base" HEAD -- packages/3rd_Party/3rd_Party/Makefile; then
    echo GBPENV_SKIP_CHECKSUMS=1
fi

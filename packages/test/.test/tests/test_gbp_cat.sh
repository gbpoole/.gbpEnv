#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh

# Regression tests for the gbp_cat Shared function (aliased to 'cat').
# It must behave like cat for every kind of input, in both bash and zsh,
# and fall back to cat on a terminal when bat isn't installed or fails.
fn_dir=${GBPENV_FN_DIR:-bin/autoload}
tmp=$(mktemp -d)
echo "from-file" > $tmp/file.txt

# A PATH with cat but no bat, to exercise the fallback
mkdir $tmp/nobat
ln -s "$(command -v cat)" $tmp/nobat/cat
# ... and one whose bat fails before printing anything, as a stale theme
# cache makes it
mkdir $tmp/badbat
ln -s "$(command -v cat)" $tmp/badbat/cat
printf '#!/bin/sh\necho "[bat error]: cache" >&2\nexit 1\n' > $tmp/badbat/bat
chmod +x $tmp/badbat/bat

run_heredoc()  { $1 -c "source $fn_dir/gbp_cat; gbp_cat <<'EOF'
from-heredoc
EOF"; }
run_redirect() { $1 -c "source $fn_dir/gbp_cat; gbp_cat < $tmp/file.txt"; }
run_pipe()     { $1 -c "source $fn_dir/gbp_cat; echo from-pipe | gbp_cat"; }
run_file()     { $1 -c "source $fn_dir/gbp_cat; gbp_cat $tmp/file.txt"; }
run_missing()  { $1 -c "source $fn_dir/gbp_cat; gbp_cat $tmp/missing.txt"; }
run_tty_nobat() {
    on_tty "PATH=$tmp/nobat $(command -v $1) -c 'source $fn_dir/gbp_cat; gbp_cat $tmp/file.txt'"
}
run_tty_badbat() {
    on_tty "PATH=$tmp/badbat $(command -v $1) -c 'source $fn_dir/gbp_cat; gbp_cat $tmp/file.txt'"
}

for sh in bash zsh; do
    assert "run_heredoc $sh"   "from-heredoc"
    assert "run_redirect $sh"  "from-file"
    assert "run_pipe $sh"      "from-pipe"
    assert "run_file $sh"      "from-file"
    assert_raises "run_missing $sh" 1
    assert "run_tty_nobat $sh" "from-file"
    assert "run_tty_badbat $sh" "from-file"
done

# end of test suite
assert_end gbp_cat_tests
rm -rf $tmp

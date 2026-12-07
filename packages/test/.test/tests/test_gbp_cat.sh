#!/bin/bash

. .test/assert/assert.sh

# Regression tests for the gbp_cat Shared function (aliased to 'cat').
# It must behave like cat for every kind of input, in both bash and zsh,
# and fall back to cat on a terminal when bat isn't installed.
fn_dir=${GBPENV_FN_DIR:-bin/autoload}
tmp=$(mktemp -d)
echo "from-file" > $tmp/file.txt

# A PATH with cat but no bat, to exercise the fallback
mkdir $tmp/nobat
ln -s "$(command -v cat)" $tmp/nobat/cat

# Run a command with stdout on a pseudo-terminal (BSD and util-linux 'script' differ)
on_tty() {
    if script --version > /dev/null 2>&1; then
        script -qec "$1" /dev/null < /dev/null
    else
        script -q /dev/null sh -c "$1" < /dev/null
    fi | sed 's/^\^D//' | tr -d '\r\004\b'   # BSD script echoes "^D" plus two backspaces
}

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

for sh in bash zsh; do
    assert "run_heredoc $sh"   "from-heredoc"
    assert "run_redirect $sh"  "from-file"
    assert "run_pipe $sh"      "from-pipe"
    assert "run_file $sh"      "from-file"
    assert_raises "run_missing $sh" 1
    assert "run_tty_nobat $sh" "from-file"
done

# end of test suite
assert_end gbp_cat_tests
rm -rf $tmp

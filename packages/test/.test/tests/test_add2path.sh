#!/bin/bash

. .test/assert/assert.sh

# Regression tests for the add2path Shared function, in bash and zsh.
# Startup files re-run it in every nested shell, so adding a directory
# again must never duplicate it.
fn_dir=${GBPENV_FN_DIR:-bin/autoload}
tmp=$(cd -P $(mktemp -d) && pwd)
mkdir $tmp/a $tmp/b "$tmp/c[1]"
a=$tmp/a b=$tmp/b c="$tmp/c[1]"

# Run add2path commands $2 in shell $1, starting from VAR=$3, and print VAR
run() {
    env VAR="$3" $1 -c "source $fn_dir/add2path; $2; echo \"\$VAR\""
}
# The same, for PATH (keeping the system directories so the shell works)
run_path() {
    $1 -c "source $fn_dir/add2path; PATH=$3:/usr/bin:/bin; $2; echo \"\${PATH%:/usr/bin:/bin}\""
}

for sh in bash zsh; do
    # PATH: front by default, -b for the back, present dirs left alone
    assert "run_path $sh 'add2path $b' $a"               "$b:$a"
    assert "run_path $sh 'add2path -b $b' $a"            "$a:/usr/bin:/bin:$b"
    assert "run_path $sh 'add2path $a' $b:$a"            "$b:$a"
    assert "run_path $sh 'add2path -f $a' $b:$a"         "$a:$b"

    # -v: any colon-separated variable
    assert "run $sh 'add2path -v VAR $a' ''"            "$a"
    assert "run $sh 'add2path -v VAR $b' $a"            "$b:$a"
    assert "run $sh 'add2path -v VAR -b $b' $a"         "$a:$b"
    assert "run $sh 'add2path -v VAR $a' $a"            "$a"
    assert "run $sh 'add2path -v VAR -f $a' $a"         "$a"
    assert "run $sh 'add2path -v VAR -f $a' $b:$a:$a"   "$a:$b"
    assert "run $sh 'add2path -v VAR -f -b $a' $a:$b"   "$b:$a"
    assert "run $sh 'add2path -v VAR \"$c\"' $a"        "$c:$a"
    assert "run $sh 'add2path -v VAR -f $a' \"$c:$a\""  "$a:$c"

    # Repeating a sequence of forced adds changes nothing
    assert "run $sh 'add2path -v VAR -f $a; add2path -v VAR -f $b; add2path -v VAR -f $a; add2path -v VAR -f $b' ''" "$b:$a"

    # Exported, so programs see it
    assert "env -u VAR $sh -c 'source $fn_dir/add2path; add2path -v VAR $a; sh -c \"echo \\\$VAR\"'" "$a"

    # Missing directories: unchanged, with status 1 unless -n
    assert "run $sh 'add2path -q -v VAR $tmp/none' $a"               "$a"
    assert_raises "run $sh 'add2path -q -v VAR $tmp/none || exit 7' $a" 7
    assert_raises "run $sh 'add2path -q -n -v VAR $tmp/none || exit 7' $a" 0
done

rm -rf $tmp

# end of test suite
assert_end add2path_tests

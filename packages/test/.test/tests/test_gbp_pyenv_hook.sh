#!/bin/bash

. .test/assert/assert.sh

# Regression tests for the gbp_pyenv_hook Shared function, in bash and zsh.
# It must ask pyenv to (de)activate a virtualenv whenever anything that
# decides the version has changed, and otherwise leave pyenv alone, since
# each call costs a quarter of a second at every prompt.
fn_dir=$(cd ${GBPENV_FN_DIR:-bin/autoload} && pwd)
tmp=$(cd -P $(mktemp -d) && pwd)
mkdir -p $tmp/bin $tmp/root $tmp/proj/sub

# A fake pyenv that logs each call and prints the shell code in $tmp/out
command cat > $tmp/bin/pyenv << EOF
#!/bin/sh
echo "\$*" >> $tmp/log
cat $tmp/out 2> /dev/null || echo true
EOF
chmod +x $tmp/bin/pyenv

# Run commands $2 in shell $1 from $tmp, with none of pyenv's state set
# beyond any VAR=value in $3, and print what they print
run_out() {
    rm -f $tmp/log $tmp/out
    echo default > $tmp/root/version
    echo projenv > $tmp/proj/.python-version
    (cd $tmp && env -u VIRTUAL_ENV -u PYENV_VIRTUAL_ENV -u PYENV_VERSION -u PYENV_DIR \
        -u _GBP_PYENV_HOOK_KEY PATH=$tmp/bin:/usr/bin:/bin PYENV_ROOT=$tmp/root $3 \
        $1 -c "source $fn_dir/gbp_pyenv_hook; $2")
}
# The same, printing the number of pyenv calls instead
run() {
    run_out "$@" > /dev/null
    [ -f $tmp/log ] && wc -l < $tmp/log | tr -d ' ' || echo 0
}
h=gbp_pyenv_hook

for sh in bash zsh; do
    # The first prompt asks; later ones in the same state don't
    assert "run $sh '$h'"                                   1
    assert "run $sh '$h; $h; $h'"                           1

    # Anything that can change the choice asks again (a subdirectory
    # without its own version file uses its parent's)
    assert "run $sh '$h; cd proj; $h; cd sub; $h'"          2
    assert "run $sh '$h; cd proj; $h; cd ..; $h'"           3
    assert "run $sh 'cd proj; $h; echo other > .python-version; $h'"     2
    assert "run $sh '$h; echo 3.12 > root/version; $h'"     2
    assert "run $sh '$h; export PYENV_VERSION=x; $h'"       2
    assert "run $sh '$h; export VIRTUAL_ENV=/elsewhere; $h'"  2
    assert "run $sh '$h; export PYENV_DIR=$tmp/proj; $h'"   2

    # The (de)activation pyenv prints is applied, and doesn't itself
    # count as a change
    assert "run_out $sh 'echo \"export VIRTUAL_ENV=/v\" > out; $h; echo \$VIRTUAL_ENV'"   "/v"
    assert "run $sh 'echo \"export VIRTUAL_ENV=/v\" > out; $h; $h'"        1
    assert "run $sh 'export VIRTUAL_ENV=/v; $h'"            1
    assert "run_out $sh '$h; cat log' VIRTUAL_ENV=/v"       "sh-activate --quiet"

    # Child shells inherit the state, so they don't ask again
    assert "run $sh '$h; $sh -c \"source $fn_dir/gbp_pyenv_hook; $h\"'"  1

    # The status of the last command survives the hook
    assert_raises "run_out $sh '(exit 3); $h'" 3
done

# An ordinary virtualenv (pyenv-virtualenv's, linked from versions/) is
# activated without pyenv, as 'pyenv sh-activate' would: its real path in
# VIRTUAL_ENV and PYENV_VIRTUAL_ENV, the last one's saved state put back
for v in default projenv; do
    mkdir -p $tmp/root/versions/3.14/envs/$v
    touch $tmp/root/versions/3.14/envs/$v/pyvenv.cfg
    ln -s 3.14/envs/$v $tmp/root/versions/$v
done
mkdir -p $tmp/root/versions/3.13/bin
real=$tmp/root/versions/3.14/envs
for sh in bash zsh; do
    assert "run $sh '$h'"                                   0
    assert "run_out $sh '$h; echo \$VIRTUAL_ENV \$PYENV_VIRTUAL_ENV'"     "$real/default $real/default"
    assert "run_out $sh '$h; cd proj; $h; echo \$VIRTUAL_ENV'"            "$real/projenv"
    assert "run $sh '$h; cd proj; $h; cd ..; $h'"           0
    assert "run_out $sh '$h; echo \$PATH' _OLD_VIRTUAL_PATH=/old"         "/old"
    # ... and anything else asks pyenv: several versions, a plain Python
    assert "run $sh 'printf \"default\\nprojenv\\n\" > root/version; $h'" 1
    assert "run $sh 'echo 3.13 > root/version; $h'"         1
done

rm -rf $tmp

# end of test suite
assert_end gbp_pyenv_hook_tests

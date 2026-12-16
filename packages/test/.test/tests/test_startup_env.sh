#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh
. .test/lib/startup_env.sh

# What the startup files put in the environment, for each kind of shell.
# Shells start from an empty environment, as a fresh login would.  Like
# test_interactive_startup.sh, these read the installed files in $HOME.
#
# Assertions marked 'pending' describe planned behaviour, and are enabled by
# the change that implements it.  Run them anyway with GBPENV_RUN_PENDING=1.
tmp=$(mktemp -d)

has_bin()   { clean_shell $1 "$2" 'case :$PATH: in *:$HOME/bin:*) echo yes;; *) echo no;; esac' "$3"; }
has_alias() { clean_shell $1 "$2" 'alias gst > /dev/null 2>&1 && echo yes || echo no'; }

# A child shell inherits its environment and must not add to it again
nested_growth() {
    clean_shell $1 -il "env > $tmp/parent; $1 -i -c \"env > $tmp/child\"" > /dev/null
    diff <(raw_paths $tmp/parent) <(raw_paths $tmp/child)
}

# Compare a login environment with the saved baseline (when there is one)
baseline_diff() {
    dump_env $1 -il $tmp/env
    diff "$GBPENV_BASELINE_DIR/env-$1.txt" <(normalise_env $tmp/env)
}

for sh in bash zsh; do
    # Interactive shells get the environment and the aliases
    assert "has_bin $sh -il"   "yes"
    assert "has_bin $sh -i"    "yes"
    assert "has_alias $sh -il" "yes"
    assert "has_alias $sh -i"  "yes"

    # A plain non-interactive shell gets no aliases
    assert "has_alias $sh ''" "no"

    # An unknown TERM falls back to xterm-256color; a known one is kept
    assert "clean_shell $sh -i 'echo \$TERM' TERM=gbpenv-unknown | tail -n 1" "xterm-256color"
    assert "clean_shell $sh -i 'echo \$TERM' TERM=vt100 | tail -n 1" "vt100"

    # Re-running startup in a child shell leaves search paths unchanged
    assert "nested_growth $sh" ""

    # The login environment hasn't changed unexpectedly.  After an intended
    # change, review the diff and re-run 'make -f .test/Makefile env-baseline'.
    if [ -f "$GBPENV_BASELINE_DIR/env-$sh.txt" ]; then
        assert "baseline_diff $sh" ""
    fi
done

# On macOS, Homebrew comes before 3rd_Party on every search path
# (docs/dependencies.md): print each where it doesn't
if [ -d /opt/homebrew ]; then
    order=$(mktemp)
    printf '%s\n' 'for v in PATH LIBRARY_PATH LD_LIBRARY_PATH CPATH PKG_CONFIG_PATH; do' \
        '    eval "p=\$$v"; b=${p%%/opt/homebrew/*}; t=${p%%$HOME/3rd_Party/*}' \
        '    [ ${#b} -lt ${#t} ] || echo $v' 'done' > $order
    for sh in bash zsh; do
        assert "clean_shell $sh -l '. $order' | tr -d '\r'" ""
    done
    rm -f $order
fi

# Non-interactive login shells get the environment but not the aliases
assert "has_bin bash -l" "yes"
assert "has_bin zsh -l" "yes"
assert "has_alias bash -l" "no"
assert "has_alias zsh -l" "no"

# Remote commands ('ssh host cmd') start non-interactive, non-login shells.
# zsh reads only .zshenv, which must load the environment when it isn't
# inherited.  bash reads only .bashrc (when built with SSH_SOURCE_BASHRC, as
# Linux distributions do), which must load it before returning early.  Other
# scripts don't load it, so it can't override what their caller set.
assert "has_bin bash ''" "no"
assert "has_bin zsh ''" "no"
assert "has_bin zsh '' 'SSH_CONNECTION=\"10.0.0.1 22 10.0.0.2 22\"'" "yes"
has_bin_via_bashrc() { clean_shell bash '' ". \$HOME/.bashrc; ${1}"; }
assert "has_bin_via_bashrc 'case :\$PATH: in *:\$HOME/bin:*) echo yes;; *) echo no;; esac'" "yes"
assert "has_bin_via_bashrc 'alias gst > /dev/null 2>&1 && echo yes || echo no'" "no"

# GBP_HOME is the Install directory, wherever the shell starts and whatever
# it inherits (the last line of output, after any startup noise)
gbp_home() { clean_shell $1 "$2" 'echo $GBP_HOME' "$3" | tail -n 1; }
mkdir $tmp/decoy
touch $tmp/decoy/.bashrc $tmp/decoy/.zshrc
for sh in bash zsh; do
    assert "cd $tmp/decoy && gbp_home $sh -i" "$HOME"
    assert "gbp_home $sh -i GBP_HOME=$tmp/decoy" "$HOME"
done

# Shared-account install: the repo cloned into a directory other than $HOME,
# entered as docs/install.md describes.  GBP_HOME and the paths follow it.
shared=$(cd -P $tmp && pwd)/shared
mkdir -p $shared/.gbpEnv/packages
cp -R .gbpEnv/packages/bash .gbpEnv/packages/zsh .gbpEnv/packages/bin $shared/.gbpEnv/packages
stow -d $shared/.gbpEnv/packages -t $shared bash zsh bin
# (add2path stores physical paths, and Stow links the whole of bin/ here)
shared_env() { cd $shared && clean_shell $1 "$2" 'echo $GBP_HOME; case :$PATH: in *:$(cd -P $GBP_HOME/bin && pwd):*) echo yes;; *) echo no;; esac' "$3" | tail -n 2; }
assert "shared_env bash '--rcfile .bashrc -i'" "$shared\nyes"
assert "shared_env zsh -il ZDOTDIR=$shared" "$shared\nyes"

# Options (ADR 0004): a value in .gbpenv-config.local wins, then an inherited
# value, then the default in .gbpenv-config
option() { cd $shared && clean_shell bash '--rcfile .bashrc -i' "echo \$$1" "$2" | tail -n 1; }
assert "option GBP_QUEUE_TYPE" "NONE"
assert "option GBP_QUEUE_TYPE GBP_QUEUE_TYPE=PBS" "PBS"
assert "option GBP_CONDA_PATH" "$shared/miniconda3"
assert "option GBP_CONDA_PATH EBROOTANACONDA3=/apps/anaconda3" "/apps/anaconda3"
echo GBP_QUEUE_TYPE=SLURM > $shared/.gbpenv-config.local
assert "option GBP_QUEUE_TYPE" "SLURM"
assert "option GBP_QUEUE_TYPE GBP_QUEUE_TYPE=PBS" "SLURM"
rm $shared/.gbpenv-config.local

# conda is off unless a machine turns on the GBP_USE_CONDA Option; then
# interactive shells (only) activate its 'default' environment.  A stand-in
# installation records what was activated.
mkdir -p $tmp/conda/etc/profile.d $tmp/conda/bin
echo 'conda() { :; }' > $tmp/conda/etc/profile.d/conda.sh
echo 'export CONDA_DEFAULT_ENV=$1' > $tmp/conda/bin/activate
conda_env() { cd $shared && clean_shell $1 "$2" 'echo "conda:${CONDA_DEFAULT_ENV:-none}"' "$3" | tail -n 1; }
assert "conda_env bash '--rcfile .bashrc -i'" "conda:none"
printf 'GBP_USE_CONDA=true\nGBP_CONDA_PATH=%s\n' $tmp/conda > $shared/.gbpenv-config.local
assert "conda_env bash '--rcfile .bashrc -i'" "conda:default"
assert "conda_env zsh -il ZDOTDIR=$shared"    "conda:default"
assert "conda_env zsh -l ZDOTDIR=$shared"     "conda:none"
rm $shared/.gbpenv-config.local

# Interactive logins to Linux hosts attach to tmux (a Login action); other
# shells, and shells already inside tmux, don't.  'echo' stands in for tmux.
tmux_attach() { clean_shell $1 "$2" true "GBP_TMUX_CMD=echo $3" | grep -- '-session'; }
if [ "$(uname)" = Darwin ]; then attach=""; else attach="-2 new-session -A -s default"; fi
for sh in bash zsh; do
    assert "tmux_attach $sh -il TMUX=" "$attach"
    assert "tmux_attach $sh -i TMUX="  ""
    assert "tmux_attach $sh -l TMUX="  ""
    assert "tmux_attach $sh -il"       ""
done
# ... where GBP_HOME isn't HOME, with that install's .tmux.conf
if [ "$(uname)" = Darwin ]; then attach=""; else attach="-2 -f $shared/.tmux.conf new-session -A -s default"; fi
assert "tmux_attach zsh -il 'TMUX= ZDOTDIR=$shared'" "$attach"

# GBPENV_DEBUG=1 diagnoses startup, and stops once startup is over.  bash
# reports each failing command and carries on; zsh ignores ZERR traps while
# reading startup files, so it traces every line with its file:line instead.
echo false > $shared/.profile.local
debug_report() {
    cd $shared && clean_shell $1 "$2" 'false; echo started' "GBPENV_DEBUG=1 $3" \
        | grep -E 'from "false"|\.profile\.local:1> false$|^started'
}
assert "debug_report bash '--rcfile .bashrc -i'" \
    "gbpEnv: status 1 from \"false\" at $shared/.profile.local:1\nstarted"
zsh_trace="+$shared/.profile.local:1> false\nstarted"
assert "debug_report zsh -il ZDOTDIR=$shared" "$zsh_trace"
assert "debug_report zsh -i ZDOTDIR=$shared"  "$zsh_trace"
assert "debug_report zsh '' 'SSH_CONNECTION=x ZDOTDIR=$shared'" "$zsh_trace"
rm $shared/.profile.local

rm -rf $tmp

# end of test suite
assert_end startup_env_tests

#!/bin/bash

. .test/assert/assert.sh

# The Zsh plugins (ADR 0005): every plugin in plugins-list is a submodule
# and the other way round, and plugins.zsh loads what is there, skips what
# isn't, and never prints anything.  With Pure, prompt.zsh gives it
# gbpPrompt's look; without it, a plain prompt.
config=$(cd .zsh-config && pwd -P)
repo=$(cd .gbpEnv && pwd -P)
tmp=$(mktemp -d)

# Plugins named in plugins-list (not its 'compinit' line), and submodules
# under plugins/, sorted
listed() { sed 's/#.*//; s/[[:space:]]//g; /^$/d; /^compinit$/d' $config/plugins-list | sort; }
submodules() {
    git -C $repo config -f .gitmodules --get-regexp '\.path$' \
        | sed -n 's|.* packages/zsh/.zsh-config/plugins/||p' | sort
}
assert "listed" "$(submodules)"
assert_raises "test -n \"\$(listed)\""

# A stand-in plugin that prints whether completion is initialised when loaded
mkdir -p $tmp/fake/probe
echo 'print -n "probe:$+functions[compdef] "' > $tmp/fake/probe/probe.plugin.zsh

# Load plugins.zsh in zsh with a scratch ZSHCONFIG holding plugins-list (or
# list file $3) and the plugins named in $1 (links to the real ones, or to
# the stand-ins), then run $2
load() {
    rm -rf $tmp/config; mkdir -p $tmp/config/plugins
    cp $config/plugins.zsh $tmp/config/
    cp ${3:-$config/plugins-list} $tmp/config/plugins-list
    for p in $1; do
        if [ -d $tmp/fake/$p ]; then
            ln -s $tmp/fake/$p $tmp/config/plugins/$p
        else
            ln -s $config/plugins/$p $tmp/config/plugins/$p
        fi
    done
    zsh -f -c "GBP_HOME=$tmp ZSHCONFIG=$tmp/config; source $tmp/config/plugins.zsh; $2"
}
all=$(listed | tr '\n' ' ')

# Everything present: every plugin is loaded, in silence
assert "load '$all' ':'" ""
assert "load '$all' 'echo \$+functions[prompt_pure_setup] \$+functions[_zsh_highlight] \$+functions[enable-fzf-tab]'" "1 1 1"
assert "load '$all' 'print -l \$fpath | grep -c $tmp/config/plugins/'" "$(listed | wc -l | tr -d ' ')"

# Nothing present (submodules not initialised): nothing loaded, no error
assert "load '' ':'" ""
assert_raises "load '' ':'" 0
assert "load '' 'echo \$+functions[prompt_pure_setup]'" "0"

# Pure on its own sets the prompt, using its bundled async, and leaves the
# debug prompt (PS4) as it was
assert "load 'pure' 'echo \$+functions[prompt_pure_setup] \$+functions[async_job] \${PROMPT:+set}'" "1 1 set"
assert "load 'pure' 'print -r -- \$PS4'" '+%N:%i> '

# prompt.zsh gives Pure gbpPrompt's look, in the Palette's colours
assert "load 'pure' 'GBP_HOME=$PWD ZSHCONFIG=$config; source $config/scripts/prompt.zsh; echo \$+functions[prompt_gbpPrompt_precmd] \${\${PROMPT[1,5]}/\%/p}; zstyle -L :prompt:pure:path color'" \
    "1 p(27V\nzstyle :prompt:pure:path color '#7E9CD8'"

# Comments and blank lines in plugins-list are ignored
printf '# a comment\n\n  pure  # trailing\n' > $tmp/list
assert "load 'pure' 'echo \$+functions[prompt_pure_setup]' $tmp/list" "1"

# Completion is initialised at the 'compinit' line, or after every plugin
printf 'probe\ncompinit\n' > $tmp/list
assert "load 'probe' 'echo \$+functions[compdef]' $tmp/list" "probe:0 1"
printf 'compinit\nprobe\n' > $tmp/list
assert "load 'probe' ':' $tmp/list" "probe:1 "
printf 'probe\n' > $tmp/list
assert "load 'probe' 'echo \$+functions[compdef]' $tmp/list" "probe:0 1"
assert "load '' 'echo \$+functions[compdef]'" "1"

# The plain prompt, when Pure isn't loaded, in the Palette's colours
assert "GBP_HOME=$PWD zsh -f -c 'source $config/scripts/prompt.zsh; print -r -- \$PROMPT' 2>&1" \
    '%F{#7E9CD8}%~%f %(?.%F{#98BB6C}.%F{#E82424})%#%f '

rm -rf $tmp

# end of test suite
assert_end zsh_plugins_tests

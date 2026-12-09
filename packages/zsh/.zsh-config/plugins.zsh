#!/usr/bin/env zsh
# vim:syntax=sh
# vim:filetype=sh

# Initialise completion.
# https://gist.github.com/ctechols/ca1035271ad134841284
# https://carlosbecker.com/posts/speeding-up-zsh
# Do a full (checked) compinit at most once a day.  The glob qualifier
# (N.mh+24) matches the dump only if it is older than 24 hours; unlike
# 'stat', it is portable between macOS and Linux.
# compinit only rewrites the dump when it changes, so touch it after a
# full run; otherwise every startup after the first day would be a full run.
_gbp_compinit() {
    local dump=${GBP_HOME}/.zcompdump
    local -a stale=( ${dump}(N.mh+24) )
    autoload -Uz compinit
    if [[ ! -s $dump || -n $stale ]]; then
        compinit -d $dump
        touch $dump
    else
        compinit -C -d $dump
    fi
}

# Load the Zsh plugins (ADR 0005): git submodules in plugins/, named in
# plugins-list in load order.  Each plugin's directory goes on fpath and its
# <name>.plugin.zsh (or other *.plugin.zsh) is sourced.  A plugin that isn't
# there (its submodule not initialised) is skipped silently; nothing is
# downloaded here.  Completion is initialised at the list's 'compinit' line,
# or after the last plugin.
() {
    local name dir compinit_done=0
    local -a files
    for name in ${(f)"$(< ${ZSHCONFIG}/plugins-list)"}; do
        name=${${name%%\#*}//[[:space:]]/}
        [[ -n $name ]] || continue
        if [[ $name == compinit ]]; then
            _gbp_compinit
            compinit_done=1
            continue
        fi
        dir=${ZSHCONFIG}/plugins/$name
        files=($dir/$name.plugin.zsh(N) $dir/*.plugin.zsh(N))
        (( $#files )) || continue
        # gbpPrompt needs zsh-async's 'async' function
        if [[ $name == gbpPrompt ]] && (( ! $+functions[async] )); then
            continue
        fi
        fpath+=($dir)
        source $files[1]
    done
    (( compinit_done )) || _gbp_compinit
}
unfunction _gbp_compinit

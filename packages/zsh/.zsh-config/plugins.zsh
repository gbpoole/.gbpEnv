#!/usr/bin/env zsh
# vim:syntax=sh
# vim:filetype=sh

# Load the Zsh plugins (ADR 0005): git submodules in plugins/, named in
# plugins-list in load order.  Each plugin's directory goes on fpath and its
# <name>.plugin.zsh (or other *.plugin.zsh) is sourced.  A plugin that isn't
# there (its submodule not initialised) is skipped silently; nothing is
# downloaded here.
() {
    local name dir
    local -a files
    for name in ${(f)"$(< ${ZSHCONFIG}/plugins-list)"}; do
        name=${${name%%\#*}//[[:space:]]/}
        [[ -n $name ]] || continue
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
}

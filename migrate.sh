#!/bin/sh
# Migrations: bring an existing install up to date after a change to how the
# configuration is laid out (see GLOSSARY.md).  Run by 'make migrate', which
# 'init' and 'update' run for you:
#
#     cd "$GBP_HOME"; make -f .gbpEnv/Makefile migrate
#
# Usage: migrate.sh INSTALL_DIR
#
# Every step must be safe to run again and again: it acts, or prints a
# notice, only when it finds what it is looking for, and is silent
# otherwise.  Never delete or overwrite a file here; tell the user what to
# do instead, with notice_fix where a command does it, which 'gbpenv fix'
# then offers to run (asking first).  Add new steps at the end, headed with
# the date and the change (ADR or commit) they support.

set -u
dir=${1:?usage: migrate.sh INSTALL_DIR}

notice() { printf 'gbpEnv migrate: %s\n' "$*"; }

# A notice ($1) and its fix ($2): shell code, run from the Install
# directory, that deals with it.  It is shown on a line of its own, which
# 'gbpenv fix' reads from the Login report's record of the notices.
notice_fix() {
    notice "$1"
    notice "  fix: $2"
}

# $1 quoted for the shell
quote() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }

# 2026-12, ADR 0004: Machine settings live in .gbpenv-config.local.  Start
# one, and point out the Options a cluster used to get from its hostname.
if [ ! -e "$dir/.gbpenv-config.local" ]; then
    cat > "$dir/.gbpenv-config.local" << 'EOF'
# Machine settings for this machine (ADR 0004): values for the Options that
# .gbpenv-config lists, with their defaults.  Not tracked by gbpEnv.  e.g.
#
#     GBP_QUEUE_TYPE=SLURM
#
# Code to run at startup on this machine goes in .profile.local instead.
EOF
    notice "created $dir/.gbpenv-config.local for this machine's Options."
    notice "  Clusters usually need GBP_QUEUE_TYPE (e.g. SLURM), and GBP_USE_CONDA=true"
    notice "  where conda is wanted; see $dir/.gbpenv-config for every Option."
fi

# 2026-12, ADR 0003: .profile sets up cargo and juliaup itself, so their
# installers' lines in Local additions now run twice.
for f in .profile.local .zshenv.local; do
    if [ -f "$dir/$f" ] && grep -q -E '\.cargo/env|juliaup' "$dir/$f"; then
        notice "$dir/$f has cargo or juliaup lines that .profile now covers; remove them."
    fi
done

# 2026-12, ADR 0003: juliaup must not edit the startup files.
if command -v juliaup > /dev/null 2>&1 \
    && juliaup config modifypath 2> /dev/null | grep -q "'true'"; then
    notice_fix "juliaup still edits startup files." "juliaup config modifypath false"
fi

# 2026-12, ADR 0005: Zsh plugins are submodules; antidote, its generated
# plugin file and its cache of plugins are no longer used.  (antidote put
# its cache under $HOME, not the Install directory.)
for f in "$dir/.gbpEnv/packages/zsh/.zsh-config/antidote" \
         "$dir/.gbpEnv/packages/zsh/.zsh-config/plugins-list.zsh" \
         "$HOME/Library/Caches/antidote" "${XDG_CACHE_HOME:-$HOME/.cache}/antidote"; do
    if [ -e "$f" ]; then
        notice_fix "$f is left from antidote, which is no longer used." "rm -rf $(quote "$f")"
    fi
done

# 2026-12: gbpPrompt bundles the zsh-async it needs (it is now Pure with
# gbpPrompt's look), so the zsh-async plugin's submodule is gone.  git
# leaves its checkout behind.
f="$dir/.gbpEnv/packages/zsh/.zsh-config/plugins/zsh-async"
if [ -e "$f" ]; then
    notice_fix "$f is left from the zsh-async plugin, which is no longer used." "rm -rf $(quote "$f")"
fi

# 2026-12: Pure is the prompt's plugin, and gbpPrompt (its look) is now
# gbpEnv's own .zsh-config/gbpPrompt.zsh, so the gbpPrompt plugin's
# submodule is gone.  git leaves its checkout behind.
f="$dir/.gbpEnv/packages/zsh/.zsh-config/plugins/gbpPrompt"
if [ -e "$f" ]; then
    notice_fix "$f is left from the gbpPrompt plugin, which is now part of gbpEnv." "rm -rf $(quote "$f")"
fi

# 2026-12: Node.js goes on PATH from 3rd_Party/node, a link that 'gbpenv
# deps install node' makes, rather than from its versioned directory.
for f in "$dir"/3rd_Party/node-v*; do
    if [ -d "$f" ] && [ ! -e "$dir/3rd_Party/node" ]; then
        notice_fix "$f is no longer on PATH; it needs linking as 3rd_Party/node." "gbpenv deps install --force node"
        break
    fi
done

# 2026-12, ADR 0007: tmux's plugins are submodules in the tmux Package,
# without tpm, so tpm and the plugins it cloned are no longer used.  (tpm
# put them under $HOME, where tmux looks, not the Install directory.)  The
# sessionizer's projects, which were in a tracked file, are now the
# GBP_TMUX_SESSIONIZER_PATHS Option.
f="$HOME/.tmux/plugins"
if [ -e "$f/tpm" ]; then
    notice_fix "$f is left from tpm, which is no longer used (tmux's plugins come with gbpEnv); set the sessionizer's projects in GBP_TMUX_SESSIONIZER_PATHS (.gbpenv-config)." \
        "rm -rf $(quote "$f")"
fi
# ... and a link left to the sessionizer's old config (where the tmux
# Package was reinstalled after a pull by hand, not by 'gbpenv update')
f="$dir/.config/tmux-sessionizer"
if [ -L "$f" ] && [ ! -e "$f" ]; then
    notice_fix "$f is a link to the sessionizer's old config, which is gone." "rm $(quote "$f")"
fi

# 2026-12, ADR 0008: the Editor installs its plugins with vim.pack, so the
# plugins lazy.nvim and packer cloned are no longer used.  (Neovim fixes
# where they are, under $HOME, not the Install directory.)  packer's must
# go: Neovim loads everything under pack/*/start, so they would load too.
nvim_data="${XDG_DATA_HOME:-$HOME/.local/share}/nvim"
f="$nvim_data/site/pack/packer"
if [ -e "$f" ]; then
    notice_fix "$f is left from packer, and Neovim loads its plugins alongside the Editor's own." "rm -rf $(quote "$f")"
fi
f="$nvim_data/lazy"
if [ -e "$f" ]; then
    notice_fix "$f is left from lazy.nvim, which the Editor no longer uses." "rm -rf $(quote "$f")"
fi

# 2026-12, ADR 0008: the vim Package's config for plain Vim (.vim: vim-plug,
# coc, ale) is retired; 'vi' and 'vim' run the Editor.  git leaves the
# plugins vim-plug cloned into it, and then the link stow made to it.
f="$dir/.gbpEnv/packages/vim/.vim"
if [ -e "$f" ]; then
    notice_fix "$f is left from the retired config for plain Vim (the Editor is Neovim)." "rm -rf $(quote "$f")"
fi
f="$dir/.vim"
if [ -L "$f" ] && [ ! -e "$f" ]; then
    notice_fix "$f is a link to the retired config for plain Vim, which is gone." "rm $(quote "$f")"
fi

# 2026-12, ADR 0006: on macOS a Dependency with a Homebrew formula is
# Homebrew's, which comes first on PATH, so a copy 3rd_Party installed
# before that is unused, and only confuses (an old one was once checked in
# place of Homebrew's).  fzf's checkout goes with the files its installer
# wrote, as the shells now take its key bindings from Homebrew's fzf.
if [ "$(uname)" = Darwin ]; then
    brew_bin=${HOMEBREW_PREFIX:-/opt/homebrew}/bin
    sh -c '. "$1"; printf "%s\n" "$gbp_deps"' sh "$(dirname "$0")/packages/bin/bin/lib/deps.sh" |
    while read -r name tier os probe min target formula; do
        case $probe in cmd:*) ;; *) continue ;; esac
        [ "${formula:--}" != - ] && [ -x "$brew_bin/${probe#cmd:}" ] || continue
        f="$dir/3rd_Party/bin/${probe#cmd:}"
        if [ -e "$f" ]; then
            notice_fix "$f is unused: Homebrew's $name comes first on PATH." "rm $(quote "$f")"
        fi
    done
    if [ -d "$dir/.fzf" ] && [ -x "$brew_bin/fzf" ]; then
        notice_fix "$dir/.fzf (fzf's own install) is unused: Homebrew's fzf comes first on PATH." \
            "rm -rf $(quote "$dir/.fzf") $(quote "$dir/.fzf.bash") $(quote "$dir/.fzf.zsh")"
    fi
fi

# 2026-12: gbpEnv's opencode settings are the opencode Package's gbpenv.json,
# which .profile names in OPENCODE_CONFIG; opencode.json, which opencode
# writes itself, is each machine's own.  Links left to the old tracked
# opencode.json (stow's, or a backup opencode made of it) point nowhere now.
for f in "$dir"/.config/opencode/opencode.json*; do
    if [ -L "$f" ] && [ ! -e "$f" ]; then
        notice_fix "$f is a link to gbpEnv's old opencode.json, which is now gbpenv.json (opencode.json is this machine's own)." "rm $(quote "$f")"
    fi
done

# 2026-12, ADR 0009: gbpEnv and its submodules fetch from GitHub over https,
# which needs no key (the git Package sends pushes over ssh).  A clone made
# from an ssh URL can't update without its key loaded.
repo=$dir/.gbpEnv
if git -C "$repo" rev-parse --git-dir > /dev/null 2>&1; then
    { echo "$repo"; git -C "$repo" submodule foreach --quiet --recursive 'echo "$displaypath"' 2> /dev/null |
        sed "s|^|$repo/|"; } |
    while read -r d; do
        url=$(git -C "$d" remote get-url origin 2> /dev/null) || continue
        case $url in
            git@github.com:*)
                notice_fix "$d fetches over ssh, so updating it needs your key loaded; https needs none (pushes still go over ssh)." \
                    "git -C $(quote "$d") remote set-url origin $(quote "https://github.com/${url#git@github.com:}")" ;;
        esac
    done
fi

exit 0

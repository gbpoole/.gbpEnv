#!/bin/bash

. .test/assert/assert.sh

# The Migrations in .gbpEnv/migrate.sh, run against a scratch Install
# directory.  Each must act only when needed, be silent otherwise, and never
# change a file that already exists.  (A minimal PATH and HOME keep this
# machine's juliaup and caches out of it.)
tmp=$(mktemp -d)
migrate() { env -u XDG_CACHE_HOME HOME=$tmp PATH=/usr/bin:/bin sh .gbpEnv/migrate.sh $tmp; }

# A fresh install gets a header-only .gbpenv-config.local, and is told so
assert "migrate | grep -c 'created $tmp/.gbpenv-config.local'" "1"
assert "grep -c -v '^#' $tmp/.gbpenv-config.local" "0"

# Running again changes nothing and says nothing
assert "migrate" ""

# An existing settings file is left alone
echo GBP_QUEUE_TYPE=SLURM > $tmp/.gbpenv-config.local
migrate > /dev/null
assert "cat $tmp/.gbpenv-config.local" "GBP_QUEUE_TYPE=SLURM"

# Installer lines that .profile now covers are pointed out, not removed
echo '. "$HOME/.cargo/env"' > $tmp/.zshenv.local
assert "migrate" "gbpEnv migrate: $tmp/.zshenv.local has cargo or juliaup lines that .profile now covers; remove them."
assert "cat $tmp/.zshenv.local" '. "$HOME/.cargo/env"'

rm $tmp/.zshenv.local

# antidote's leftovers are pointed out, not removed, with the fix that
# 'gbpenv fix' offers
mkdir -p $tmp/.cache/antidote
assert "migrate" "gbpEnv migrate: $tmp/.cache/antidote is left from antidote, which is no longer used.
gbpEnv migrate:   fix: rm -rf '$tmp/.cache/antidote'"
assert_raises "test -d $tmp/.cache/antidote"
rm -rf $tmp/.cache/antidote

# ... and so is the zsh-async plugin's
mkdir -p $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/zsh-async
assert "migrate" "gbpEnv migrate: $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/zsh-async is left from the zsh-async plugin, which is no longer used.
gbpEnv migrate:   fix: rm -rf '$tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/zsh-async'"
assert_raises "test -d $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/zsh-async"
rm -rf $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/zsh-async

# ... and so is the gbpPrompt plugin's
mkdir -p $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/gbpPrompt
assert "migrate" "gbpEnv migrate: $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/gbpPrompt is left from the gbpPrompt plugin, which is now part of gbpEnv.
gbpEnv migrate:   fix: rm -rf '$tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/gbpPrompt'"
assert_raises "test -d $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/gbpPrompt"
rm -rf $tmp/.gbpEnv/packages/zsh/.zsh-config/plugins/gbpPrompt

# A Node.js in its versioned directory, not yet linked as 3rd_Party/node
mkdir -p $tmp/3rd_Party/node-v1.2.3-linux-x64
assert "migrate" "gbpEnv migrate: $tmp/3rd_Party/node-v1.2.3-linux-x64 is no longer on PATH; it needs linking as 3rd_Party/node.
gbpEnv migrate:   fix: gbpenv deps install --force node"
ln -s node-v1.2.3-linux-x64 $tmp/3rd_Party/node
assert "migrate" ""

# tpm and the tmux plugins it cloned (where tmux looks, under HOME)
mkdir -p $tmp/.tmux/plugins/tpm
assert "migrate | tail -n 1" "gbpEnv migrate:   fix: rm -rf '$tmp/.tmux/plugins'"
assert "migrate | grep -c GBP_TMUX_SESSIONIZER_PATHS" "1"
rm -rf $tmp/.tmux
assert "migrate" ""
mkdir -p $tmp/.config
ln -s ../gone $tmp/.config/tmux-sessionizer
assert "migrate | tail -n 1" "gbpEnv migrate:   fix: rm '$tmp/.config/tmux-sessionizer'"
rm $tmp/.config/tmux-sessionizer

# The plugins packer and lazy.nvim cloned (where Neovim keeps data, under HOME)
mkdir -p $tmp/.local/share/nvim/site/pack/packer/start $tmp/.local/share/nvim/lazy
assert "migrate | grep 'fix:'" "gbpEnv migrate:   fix: rm -rf '$tmp/.local/share/nvim/site/pack/packer'
gbpEnv migrate:   fix: rm -rf '$tmp/.local/share/nvim/lazy'"
rm -rf $tmp/.local
assert "migrate" ""

# What's left of the retired config for plain Vim: vim-plug's plugins, then
# the link to them
mkdir -p $tmp/.gbpEnv/packages/vim/.vim/plugged
ln -s .gbpEnv/packages/vim/.vim $tmp/.vim
assert "migrate" "gbpEnv migrate: $tmp/.gbpEnv/packages/vim/.vim is left from the retired config for plain Vim (the Editor is Neovim).
gbpEnv migrate:   fix: rm -rf '$tmp/.gbpEnv/packages/vim/.vim'"
rm -rf $tmp/.gbpEnv/packages/vim/.vim
assert "migrate | tail -n 1" "gbpEnv migrate:   fix: rm '$tmp/.vim'"
rm $tmp/.vim
assert "migrate" ""

# On macOS, copies 3rd_Party installed of what Homebrew has (a stand-in
# Homebrew here, with nvim and fzf), fzf's own install among them
if [ "$(uname)" = Darwin ]; then
    mkdir -p $tmp/brew/bin $tmp/3rd_Party/bin $tmp/.fzf/bin
    touch $tmp/brew/bin/nvim $tmp/brew/bin/fzf $tmp/3rd_Party/bin/nvim $tmp/3rd_Party/bin/rg $tmp/.fzf.zsh
    chmod +x $tmp/brew/bin/*
    assert "HOMEBREW_PREFIX=$tmp/brew migrate | grep 'fix:'" "gbpEnv migrate:   fix: rm '$tmp/3rd_Party/bin/nvim'
gbpEnv migrate:   fix: rm -rf '$tmp/.fzf' '$tmp/.fzf.bash' '$tmp/.fzf.zsh'"
    rm -rf $tmp/brew $tmp/3rd_Party $tmp/.fzf $tmp/.fzf.zsh
    assert "migrate" ""
fi

# Links left to gbpEnv's old opencode.json (now gbpenv.json)
mkdir -p $tmp/.config/opencode
ln -s ../../.gbpEnv/packages/opencode/.config/opencode/opencode.json $tmp/.config/opencode/opencode.json
ln -s ../../.gbpEnv/packages/opencode/.config/opencode/opencode.json $tmp/.config/opencode/opencode.json.tui-migration.bak
assert "migrate | grep 'fix:'" "gbpEnv migrate:   fix: rm '$tmp/.config/opencode/opencode.json'
gbpEnv migrate:   fix: rm '$tmp/.config/opencode/opencode.json.tui-migration.bak'"
rm $tmp/.config/opencode/opencode.json*
# ... and the machine's own opencode.json is left alone
echo '{}' > $tmp/.config/opencode/opencode.json
assert "migrate" ""

# A clone (or a submodule of it) fetching from GitHub over ssh is pointed
# out, with the https URL as its fix; after the fix it isn't
g() { git -c user.name=test -c user.email=test@test -c protocol.file.allow=always "$@"; }
rm -rf $tmp/.gbpEnv && g init -q $tmp/sub && g -C $tmp/sub commit -q --allow-empty -m sub
g init -q $tmp/.gbpEnv && g -C $tmp/.gbpEnv remote add origin git@github.com:owner/.gbpEnv.git
g -C $tmp/.gbpEnv submodule add -q $tmp/sub sub 2> /dev/null && g -C $tmp/.gbpEnv commit -q -m sub
g -C $tmp/.gbpEnv/sub remote set-url origin git@github.com:owner/sub.git
assert "migrate | grep 'fix:'" "gbpEnv migrate:   fix: git -C '$tmp/.gbpEnv' remote set-url origin 'https://github.com/owner/.gbpEnv.git'
gbpEnv migrate:   fix: git -C '$tmp/.gbpEnv/sub' remote set-url origin 'https://github.com/owner/sub.git'"
eval "$(migrate | sed -n 's/^gbpEnv migrate:   fix: //p')"
assert "migrate" ""
assert "git -C $tmp/.gbpEnv/sub remote get-url origin" "https://github.com/owner/sub.git"

rm -rf $tmp

# end of test suite
assert_end migrate_tests

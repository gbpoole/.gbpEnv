#!/bin/bash

. .test/assert/assert.sh
. .test/lib/timeout.sh

# The Editor (ADR 0008): a cold start installs every plugin at its locked
# revision, every Mason tool and every parser, without an error; then its
# config starts Neovim without a message, treesitter and the language
# servers attach, the Agents' plugins load, every leader map has a
# description, :help gbp opens, :checkhealth finds no errors but the
# environment's, and its Lua is formatted as its .stylua.toml asks.  Its plugins,
# parsers and tools go in a data directory of the test's own, kept between
# runs (the first run downloads and builds them all, and takes minutes), so
# the Editor's own is left alone.  The checks themselves are
# .test/lib/editor_checks.lua.

if ! command -v nvim > /dev/null 2>&1 || ! nvim --headless -c 'if !has("nvim-0.13") | cquit | endif' -c qa > /dev/null 2>&1; then
    echo "test_nvim.sh: no Neovim 0.13 here, so the Editor isn't tested" >&2
    # (a failure where the Editor must be tested: GBPENV_REQUIRE_EDITOR=1, in CI)
    [ "${GBPENV_REQUIRE_EDITOR:-0}" = 1 ] && exit 1
    assert_end nvim_tests
    exit 0
fi

base=$PWD/.cache/gbpenv-test/nvim
mkdir -p $base
export XDG_DATA_HOME=$base/data XDG_STATE_HOME=$base/state XDG_CACHE_HOME=$base/cache
tmp=$(cd -P $(mktemp -d) && pwd)
checks=$PWD/.test/lib/editor_checks.lua
config=$(nvim --headless -c 'lua io.stdout:write(vim.fn.stdpath("config"))' -c qa 2> /dev/null)

# First, let it install its plugins, parsers and tools (as on a new machine):
# vim.pack installs the plugins as it starts, then it builds the parsers in
# the background and, once they're in, installs the Mason tools; this waits
# for both, or until a tool fails to install
wait_installed="lua require('mason-registry'):on('package:install:failed', function() vim.g.gbp_failed = true end)
  vim.wait(900000, function()
    if vim.g.gbp_failed then return true end
    local parsers, registry = require('nvim-treesitter').get_installed 'parsers', require 'mason-registry'
    local to_package = require('mason-lspconfig').get_mappings().lspconfig_to_package
    for _, p in ipairs(vim.g.gbp_parsers) do if not vim.list_contains(parsers, p) then return false end end
    for _, t in ipairs(vim.g.gbp_mason_tools) do
      -- (a package's directory is there while it installs)
      local pkg = registry.get_package(to_package[t] or t)
      if not pkg:is_installed() or pkg:is_installing() then return false end
    end
    return true
  end, 1000)"
timeout 1200 nvim --headless -c "$wait_installed" -c qa > $tmp/install.log 2>&1

# ... without an error (the whole log shown if there is one, with Mason's)
assert "grep -i -E 'error|E[0-9]+:|failed' $tmp/install.log" ""
if grep -q -i -E 'error|E[0-9]+:|failed' $tmp/install.log; then
    { echo "test_nvim.sh: the install's log:"; cat $tmp/install.log
      echo "test_nvim.sh: Mason's log:"; cat $XDG_STATE_HOME/nvim/mason.log 2> /dev/null; } >&2
fi

# Then it starts without a message
assert "cd $tmp && nvim --headless +qa 2>&1" ""

# ... and passes the checks
(cd $tmp && CHECK_OUT=$tmp/checks timeout 300 nvim --headless -c "luafile $checks" > /dev/null 2>&1)
check() { awk -F '\t' -v k="$1" '$1 == k { print $2 }' $tmp/checks; }
assert "check 'treesitter py'" "true"
assert "check 'treesitter lua'" "true"
assert "check 'lsp py'" "basedpyright"
assert "check 'lsp lua'" "lua_ls"
assert "check 'plugins not at their locked revision'" "none"
assert "check 'Mason tools missing'" "none"
assert "check 'parsers missing'" "none"
assert "check 'agent plugins failing'" "none"
assert "check 'indentexpr py'" "v:lua.require'nvim-treesitter'.indentexpr()"
assert "check 'leader maps without desc'" "none"
assert "check 'help gbp'" "gbp.txt"
assert "check 'health errors'" "none"

# Its Lua is formatted (with the stylua Mason installed for it)
stylua=$XDG_DATA_HOME/nvim/mason/bin/stylua
assert "cd $config && $stylua --check . 2>&1" ""

# Its help's tags are up to date with the help
cp -R $config/doc $tmp/doc
nvim --headless -c "helptags $tmp/doc" -c qa > /dev/null 2>&1
assert "diff $config/doc/tags $tmp/doc/tags" ""

rm -rf $tmp

# end of test suite
assert_end nvim_tests

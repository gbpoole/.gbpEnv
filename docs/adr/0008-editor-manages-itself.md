# 0008: The Editor manages its own plugins with vim.pack, on Neovim 0.13

- Status: Accepted
- Date: 2026-12-13

## Context
The Editor is a fork of kickstart.nvim (`packages/vim/.config/nvim`, a submodule). Its May
2026 re-sync matched upstream just before upstream moved from lazy.nvim to `vim.pack`, the
plugin manager built into Neovim 0.12, and to nvim-treesitter's `main` branch (a rewrite
for 0.12 and later). The old treesitter setup left the Editor with no treesitter
highlighting, indenting or textobjects at all. gbpEnv's minimum Neovim was 0.11, and lazy.nvim
cloned itself and every plugin the first time the Editor started, which looked like a
breach of the rule that startup must not download anything. That rule is about shell
startup. Neovim 0.13 (2026-12-09) adds `:packupdate`/`:packdel` and lockfile support to
`vim.pack`.

## Decision
- The Editor follows upstream kickstart: `vim.pack`, with its lockfile tracked in the fork
  as the plugins' Pins, and nvim-treesitter `main`. Pins move with `vim.pack`'s own update
  command, with no gbpEnv target or check.
- The minimum Neovim is 0.13, and the 3rd_Party Pin moves to it.
- The Editor is an application, not shell startup. It may install missing plugins, mason
  tools and treesitter parsers when it starts. It may rely on gbpEnv (`$GBP_HOME` paths,
  its Dependencies). `tree-sitter` and node become Core Dependencies so that a new system
  gets a complete Editor. A mason tool whose runtime is missing is skipped silently.

## Consequences
- Positive:
  - Treesitter works again, and merging from upstream stays cheap.
  - There's one less plugin (lazy.nvim), and plugin Pins live in a file Neovim itself reads.
  - A new system gets the full Editor from `make init` and one start of `nvim`.
- Negative:
  - Machines with Neovim older than 0.13 can't run the Editor. Homebrew may lag a release.
  - lazy.nvim's lazy-loading and its UI are gone.
  - The first start on a new system downloads, and on a compute node without network
    access it gets as far as what is already installed.
  - node costs a few thousand files of an inode quota. A cluster can leave it out with
    `GBP_DEPS_UNWANTED=node`, and the Editor loses bashls and markdownlint there.

## Alternatives Considered
- Stay on lazy.nvim and fix treesitter by hand: it diverges from upstream, so every later
  re-sync costs more.
- Have `make init`/`gbpenv update` pre-install plugins headless: extra tooling for
  something `vim.pack` and mason already do.
- Keep 0.11 or 0.12 as the minimum: `vim.pack` needs 0.12, and its update and delete
  commands arrive in 0.13.

## References
- https://github.com/nvim-lua/kickstart.nvim (vim.pack, PR #2005)
- https://github.com/nvim-treesitter/nvim-treesitter (`main` branch)
- ADR 0006 (Dependencies).

# 0005: Install Zsh plugins as git submodules, not with antidote

- Status: Accepted (amended 2026-12-10: gbpPrompt is no longer a plugin; see Update)
- Date: 2026-12-09

## Context
antidote installed the Zsh plugins. Startup cloned antidote and any missing plugin into
antidote's cache whenever the generated `plugins-list.zsh` was older than the plugin list,
which breaks the rule that startup must not download anything and makes a Cold start depend
on the network. Neither antidote nor the plugins were pinned, so each machine ran whatever
was current when it last cloned or ran `antidote update`. gbpPrompt, the one plugin under
active development, had no working clone: only antidote's read-only, HTTPS copy.

The repo already uses submodules for other pinned dependencies (`kickstart.nvim`, assert.sh),
and `make` already initialises them.

## Decision
Each Zsh plugin, gbpPrompt included, is a git submodule under
`packages/zsh/.zsh-config/plugins/<name>`. A tracked list, `plugins-list`, names them in
load order; startup puts each present plugin's directory on `fpath` and sources its
`<name>.plugin.zsh` (or other `*.plugin.zsh`), skipping missing ones silently. antidote is
dropped. The submodule pointer is the Pin; updates are deliberate (`zsh-plugins-update` moves
the Pins and runs the tests; the commit is reviewed by hand), and `make update` moves other
installs to the pulled Pins. Make targets add and remove plugins.

## Consequences
- Positive:
  - One dependency mechanism for the repo; startup downloads and generates nothing.
  - Every machine runs the same, reviewed plugin versions, and an update is revertable.
  - A Cold start needs only `make` (or `git clone --recursive`), and works offline after that.
  - gbpPrompt is developed in place, as kickstart.nvim is: commit there, bump the pointer here.
- Negative:
  - Usual submodule hazards: detached HEAD in a submodule until a branch is checked out, and
    pushing a pointer before the submodule commit it names.
  - antidote features (deferred loading, Oh My Zsh path syntax) are gone; none were used.

## Update (2026-12-10)
gbpPrompt no longer changes any of Pure's files (Pure took its one fix, in 1.28.5), so it is
no longer a plugin of its own. Pure is the plugin, pinned to upstream like the others, and
moves with `zsh-plugins-update`; gbpPrompt's look is gbpEnv's own `.zsh-config/gbpPrompt.zsh`,
applied by `scripts/prompt.zsh`, so changing it is one commit here rather than a commit in a
submodule and a pointer bump. A fix Pure hasn't taken yet goes on a branch of the fork
`gbpoole/pure`, with the Pin pointed at it until Pure has the fix. `gbpoole/gbpPrompt` is
archived.

## Alternatives Considered
- Only gbpPrompt as a submodule, antidote (pinned) for the rest: two mechanisms to maintain.
- Everything in antidote, pinned: developing gbpPrompt needs a per-machine local path in the
  tracked plugin list, or a second clone that the shell doesn't load.

## References
- ADR 0003 (startup must not download), ADR 0004.

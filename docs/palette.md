---
title: Palette
nav_order: 6
---

# The Palette

Everything gbpEnv colours takes its colours from one Palette: the **wave** variant of the [Kanagawa](https://github.com/rebelot/kanagawa.nvim) theme, which Neovim uses here (`packages/vim/.config/nvim/init.lua`). Each colour is used through a **role** that says what it means, so that a warning looks the same wherever it appears.

The colours and roles are defined once, in `packages/bin/bin/lib/palette.sh` (valid in bash and zsh, and it starts no processes). Colour output through the roles there, never with raw colour codes or colour names of your own.

## Roles

| Role | Means | Kanagawa colour | Hex | 256-colour |
|---|---|---|---|---|
| `ok` | done, all well | springGreen | `#98BB6C` | 107 |
| `warning` | needs acting on now | roninYellow | `#FF9E3B` | 215 |
| `error` | something failed | samuraiRed | `#E82424` | 160 |
| `info` | worth knowing, act when convenient | dragonBlue | `#658594` | 66 |
| `accent` | a title or name to pick out | crystalBlue | `#7E9CD8` | 110 |
| `dim` | secondary text: hints, times | fujiGray | `#727169` | 242 |
| `rule` | lines and borders | sumiInk6 | `#54546D` | 240 |
| `text` | text drawn on `surface` | fujiWhite | `#DCD7BA` | 187 |
| `surface` | a raised background: tmux's messages | sumiInk4 | `#2A2A37` | 236 |
| `selection` | selected text (tmux's copy mode) | waveBlue2 | `#2D4F67` | 239 |
| `background` | the background of what is selected: tmux's selected pane, and Ghostty's windows | sumiInk0 | `#16161D` | 234 |
| `border` | tmux's pane borders (the selected pane's are `accent`) | fujiGray | `#727169` | 242 |
| `inactive` | the background of what isn't selected: tmux's other panes and their borders | sumiInk4 | `#2A2A37` | 236 |
| `bar` | tmux's status line, apart from both kinds of pane | waveBlue1 | `#223249` | 237 |
| `bar_raised` | the step between `bar` and `accent` at the status line's ends | waveBlue2 | `#2D4F67` | 239 |
| `notice` | a passing notice to catch the eye, as tmux's "Reloaded the tmux config" | carpYellow | `#E6C384` | 180 |

The prompt's segments have roles of their own:

| Role | Colours | Kanagawa colour | Hex | 256-colour |
|---|---|---|---|---|
| `prompt_path` | the directory | crystalBlue | `#7E9CD8` | 110 |
| `prompt_branch` | the git branch | oniViolet | `#957FB8` | 103 |
| `prompt_git_status` | git's dirty marker and arrows | carpYellow | `#E6C384` | 180 |
| `prompt_env` | a project's Python env | springGreen | `#98BB6C` | 107 |
| `prompt_env_global` | the global Python env | fujiGray | `#727169` | 242 |
| `prompt_conda` | the conda env | waveAqua2 | `#7AA89F` | 109 |
| `prompt_time` | the last command's run time | surimiOrange | `#FFA066` | 215 |
| `prompt_user`, `prompt_host` | user@host | springViolet2, springViolet1 | `#9CABCA`, `#938AA9` | 146, 103 |
| `prompt_vicmd` | the prompt symbol in vi command mode | oniViolet | `#957FB8` | 103 |
| `prompt_rule` | the rule above each prompt, and the `╰` before the symbol: quieter than tmux's pane borders, so the two can't be confused | sumiInk5 | `#363646` | 237 |

The prompt also uses `ok`/`error` for its symbol after a command that worked or failed, `dim` for a cached git branch, `warning` for a git action (rebase, merge) and `info` for the stash marker.

These are the colours Kanagawa wave itself gives the same meanings (its diagnostic, function and comment colours). Plain text stays in the terminal's own foreground colour. Add a role here and in `gbp_palette_roles` before using a new colour; `palette.sh` also holds the rest of wave's colours, by their Kanagawa names, to draw roles from.

## Using it

```sh
. "${GBP_HOME}/.gbpEnv/packages/bin/bin/lib/palette.sh"   # (gbpenv-checks.sh already does)
gbp_palette_colours          # sets _gbp_c_<role>, _gbp_c_bold, _gbp_c_reset
gbp_palette_glyphs           # sets _gbp_g_warning, _gbp_g_info, _gbp_g_ok, _gbp_g_error, _gbp_g_rule
printf '%s\n' "${_gbp_c_warning}${_gbp_g_warning} Disk nearly full${_gbp_c_reset}"
```

- `gbp_palette_colours [auto|always|never]`: with `auto` (the default) colour is on only when standard output is a terminal, `TERM` isn't `dumb` and `NO_COLOR` isn't set; otherwise every `_gbp_c_*` is empty, so the same code prints plain text. It uses 24-bit colour when `COLORTERM` is `truecolor` or `24bit`, and each colour's nearest xterm 256-colour otherwise (precomputed in `palette.sh`).
- `gbp_palette_hex <role>` sets `_gbp_hex` to the role's colour as `#RRGGBB`, for zsh prompts (`%F{#7E9CD8}`).
- `gbp_palette_glyphs`: `!`, `•`, `✓`, `✗` and `─` in a UTF-8 locale; `!`, `-`, `ok`, `x` and `-` otherwise. They are plain Unicode, not Nerd Font icons, so they show in any terminal, over SSH included.

tmux and Ghostty read no shell, so their colours are written out. `gbp_palette_tmux` prints tmux's look (status line, panes and borders, messages, copy-mode selection) in these roles, and `gbp_palette_ghostty` Ghostty's background, the same `background` as tmux's selected pane, so the two always match. `gbpenv make palette-files` writes them to `packages/tmux/.tmux-theme.conf`, which `.tmux.conf` reads, and `packages/ghostty/.config/ghostty/gbpenv-colours`, which Ghostty's own config (outside the repo) includes with a `config-file` line. `test_palette.sh` fails while either differs from the Palette.

`gbp_palette_fzf` is fzf's `--color` option in these colours (its own mapping of Kanagawa names to fzf's parts, as Kanagawa's fzf theme does).

## Where it's used

- The Login report, `gbpenv status` and `gbpenv fix` (`bin/lib/gbpenv-checks.sh`, `bin/gbpenv`). `GBPENV_COLOUR=always` or `never` overrides the terminal check there.
- The zsh prompt: `scripts/prompt.zsh` gives Pure, with gbpPrompt's look (`.zsh-config/gbpPrompt.zsh`), its colours from the roles (`zstyle :prompt:pure:<name> color`), and the plain prompt used without Pure. gbpPrompt's own defaults are the same Kanagawa colours.
- The bash prompt and its history timestamps (`.bashrc`).
- fzf (`FZF_DEFAULT_OPTS`, set in `.profile`), so the picker, `gbpenv`'s menu and fzf-tab completion match.

- tmux (`.tmux-theme.conf`, above) and Ghostty's background. tmux's status line also draws Powerline's arrows, which need a Nerd Font, where the client is UTF-8, and the gbpEnv item (`tmux-gbpenv.sh`) uses the report's glyphs.

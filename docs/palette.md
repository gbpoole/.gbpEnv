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

The prompt also uses `ok`/`error` for its symbol after a command that worked or failed, `rule` for the rule above it and the `╰` before the symbol, `dim` for a cached git branch, `warning` for a git action (rebase, merge) and `info` for the stash marker.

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

`gbp_palette_fzf` is fzf's `--color` option in these colours (its own mapping of Kanagawa names to fzf's parts, as Kanagawa's fzf theme does).

## Where it's used

- The Login report, `gbpenv status` and `gbpenv fix` (`bin/lib/gbpenv-checks.sh`, `bin/gbpenv`). `GBPENV_COLOUR=always` or `never` overrides the terminal check there.
- The zsh prompt: `scripts/prompt.zsh` gives Pure, with gbpPrompt's look (`.zsh-config/gbpPrompt.zsh`), its colours from the roles (`zstyle :prompt:pure:<name> color`), and the plain prompt used without Pure. gbpPrompt's own defaults are the same Kanagawa colours.
- The bash prompt and its history timestamps (`.bashrc`).
- fzf (`FZF_DEFAULT_OPTS`, set in `.profile`), so the picker, `gbpenv`'s menu and fzf-tab completion match.

Not yet on the Palette: tmux's status bar (see `HANDOFF.md`).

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

These are the colours Kanagawa wave itself gives the same meanings (its diagnostic, function and comment colours). Plain text stays in the terminal's own foreground colour. Add a role here and in `gbp_palette_roles` before using a new colour; `palette.sh` also holds the rest of wave's colours, by their Kanagawa names, to draw roles from.

## Using it

```sh
. "${GBP_HOME}/.gbpEnv/packages/bin/bin/lib/palette.sh"   # (gbpenv-checks.sh already does)
gbp_palette_colours          # sets _gbp_c_<role>, _gbp_c_bold, _gbp_c_reset
gbp_palette_glyphs           # sets _gbp_g_warning, _gbp_g_info, _gbp_g_ok, _gbp_g_rule
printf '%s\n' "${_gbp_c_warning}${_gbp_g_warning} Disk nearly full${_gbp_c_reset}"
```

- `gbp_palette_colours [auto|always|never]`: with `auto` (the default) colour is on only when standard output is a terminal, `TERM` isn't `dumb` and `NO_COLOR` isn't set; otherwise every `_gbp_c_*` is empty, so the same code prints plain text. It uses 24-bit colour when `COLORTERM` is `truecolor` or `24bit`, and each colour's nearest xterm 256-colour otherwise (precomputed in `palette.sh`).
- `gbp_palette_glyphs`: `!`, `•`, `✓` and `─` in a UTF-8 locale; `!`, `-`, `ok` and `-` otherwise. They are plain Unicode, not Nerd Font icons, so they show in any terminal, over SSH included.

zsh prompts can use the hex values directly (`%F{#FF9E3B}`).

## Where it's used

- The Login report, `gbpenv status` and `gbpenv fix` (`bin/lib/gbpenv-checks.sh`, `bin/gbpenv`). `GBPENV_COLOUR=always` or `never` overrides the terminal check there.

Not yet on the Palette (for the prompt's look revisit, see `HANDOFF.md`): gbpPrompt's colours, `scripts/prompt.zsh`'s underline and `RPROMPT`, the bash prompt, and fzf's colours.

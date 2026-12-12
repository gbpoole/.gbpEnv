#!/bin/bash

. .test/assert/assert.sh
. .test/lib/on_tty.sh

# The Palette (bin/lib/palette.sh, docs/palette.md), in bash and zsh: each
# role names a Kanagawa colour, drawn in 24-bit colour where the terminal
# has it and as the nearest 256-colour otherwise, and not at all off a
# terminal; glyphs fall back to ASCII without a UTF-8 locale.
palette=$(cd .gbpEnv/packages/bin/bin/lib && pwd -P)/palette.sh
esc=$(printf '\033')

for sh in bash zsh; do
    run() { env -i PATH=/usr/bin:/bin TERM=xterm-256color "$@" $(command -v $sh) -c ". $palette; $last"; }

    # Every role names a colour the palette defines
    last='[ -n "$ZSH_VERSION" ] && setopt sh_word_split; for e in $gbp_palette_roles; do eval "c=\${_gbp_kanagawa_${e#*:}:-}"; [ -n "$c" ] || echo "${e%%:*}"; done'
    assert "run" ""

    # The warning role is roninYellow, #FF9E3B (256-colour 215)
    last='gbp_palette_colours always; printf %s "$_gbp_c_warning$_gbp_c_reset"'
    assert "run COLORTERM=truecolor | od -An -c | tr -d ' \n'" "033[38;2;255;158;59m033[0m"
    assert "run COLORTERM= | od -An -c | tr -d ' \n'" "033[38;5;215m033[0m"

    # Off when asked, and by default when output isn't a terminal or
    # NO_COLOR is set
    last='gbp_palette_colours never; printf %s "$_gbp_c_warning$_gbp_c_bold"'
    assert "run" ""
    last='gbp_palette_colours; printf %s "$_gbp_c_warning$_gbp_c_bold"'
    assert "run" ""
    assert "on_tty \"env -i PATH=/usr/bin:/bin TERM=xterm-256color $(command -v $sh) -c '. $palette; gbp_palette_colours; printf %s \\\$_gbp_c_ok'\" | od -An -c | tr -d ' \n'" "033[38;5;107m"
    assert "on_tty \"env -i PATH=/usr/bin:/bin TERM=xterm-256color NO_COLOR=1 $(command -v $sh) -c '. $palette; gbp_palette_colours; printf %s \\\$_gbp_c_ok'\"" ""

    # Glyphs
    last='gbp_palette_glyphs; echo "$_gbp_g_warning $_gbp_g_info $_gbp_g_ok $_gbp_g_error $_gbp_g_rule"'
    assert "run LANG=en_AU.UTF-8" "! • ✓ ✗ ─"
    assert "run LANG=C" "! - ok x -"
done

# tmux's and Ghostty's colours, written out from the Palette, are in step
# with it ('gbpenv make palette-files' brings them up to date), and tmux's
# selected pane has Ghostty's background
theme=.gbpEnv/packages/tmux/.tmux-theme.conf
ghostty=.gbpEnv/packages/ghostty/.config/ghostty/gbpenv-colours
assert "bash -c '. $palette; gbp_palette_tmux' | diff - $theme" ""
assert "bash -c '. $palette; gbp_palette_ghostty' | diff - $ghostty" ""
# (tmux's in lower case: see gbp_palette_tmux)
assert "grep -ci 'window-active-style \"bg=$(sed -n 's/^background = //p' $ghostty)\"' $theme" "1"

# end of test suite
assert_end palette_tests

# vim:syntax=sh
# vim:filetype=sh

# The Palette (see docs/palette.md): the colours gbpEnv draws everything it
# colours from, those of the Kanagawa theme's 'wave' variant that Neovim
# uses (rebelot/kanagawa.nvim), each with its nearest xterm 256-colour.
# Colour output through the roles below, never raw colour codes.  Sourced by
# bash and zsh, so valid in both; it starts no processes.

# Kanagawa wave: '<hex> <256-colour>' for each colour, by its Kanagawa name
_gbp_kanagawa_sumiInk0='16161D 234'
_gbp_kanagawa_sumiInk1='181820 234'
_gbp_kanagawa_sumiInk2='1A1A22 234'
_gbp_kanagawa_sumiInk3='1F1F28 235'
_gbp_kanagawa_sumiInk4='2A2A37 236'
_gbp_kanagawa_sumiInk5='363646 237'
_gbp_kanagawa_sumiInk6='54546D 240'
_gbp_kanagawa_waveBlue1='223249 237'
_gbp_kanagawa_waveBlue2='2D4F67 239'
_gbp_kanagawa_winterGreen='2B3328 236'
_gbp_kanagawa_winterYellow='49443C 238'
_gbp_kanagawa_winterRed='43242B 236'
_gbp_kanagawa_winterBlue='252535 235'
_gbp_kanagawa_autumnGreen='76946A 101'
_gbp_kanagawa_autumnRed='C34043 167'
_gbp_kanagawa_autumnYellow='DCA561 179'
_gbp_kanagawa_samuraiRed='E82424 160'
_gbp_kanagawa_roninYellow='FF9E3B 215'
_gbp_kanagawa_waveAqua1='6A9589 66'
_gbp_kanagawa_dragonBlue='658594 66'
_gbp_kanagawa_oldWhite='C8C093 180'
_gbp_kanagawa_fujiWhite='DCD7BA 187'
_gbp_kanagawa_fujiGray='727169 242'
_gbp_kanagawa_oniViolet='957FB8 103'
_gbp_kanagawa_oniViolet2='B8B4D0 146'
_gbp_kanagawa_crystalBlue='7E9CD8 110'
_gbp_kanagawa_springViolet1='938AA9 103'
_gbp_kanagawa_springViolet2='9CABCA 146'
_gbp_kanagawa_springBlue='7FB4CA 110'
_gbp_kanagawa_lightBlue='A3D4D5 152'
_gbp_kanagawa_waveAqua2='7AA89F 109'
_gbp_kanagawa_springGreen='98BB6C 107'
_gbp_kanagawa_boatYellow1='938056 101'
_gbp_kanagawa_boatYellow2='C0A36E 143'
_gbp_kanagawa_carpYellow='E6C384 180'
_gbp_kanagawa_sakuraPink='D27E99 174'
_gbp_kanagawa_waveRed='E46876 168'
_gbp_kanagawa_peachRed='FF5D62 203'
_gbp_kanagawa_surimiOrange='FFA066 215'
_gbp_kanagawa_katanaGray='717C7C 243'

# The roles, '<role>:<Kanagawa name>', as Kanagawa wave itself uses them
# (its diagnostic, comment and function colours)
gbp_palette_roles="ok:springGreen warning:roninYellow error:samuraiRed info:dragonBlue \
accent:crystalBlue dim:fujiGray rule:sumiInk6 \
prompt_path:crystalBlue prompt_branch:oniViolet prompt_git_status:carpYellow \
prompt_env:springGreen prompt_env_global:fujiGray prompt_conda:waveAqua2 \
prompt_time:surimiOrange prompt_user:springViolet2 prompt_host:springViolet1 \
prompt_vicmd:oniViolet"

# Set _gbp_hex to role $1's colour as '#RRGGBB' (e.g. for zsh's %F{...});
# fails for an unknown role
gbp_palette_hex() {
    local name hexn
    case " $gbp_palette_roles " in
        *" $1:"*) name=${gbp_palette_roles#*"$1:"} name=${name%%[!A-Za-z0-9]*} ;;
        *) return 1 ;;
    esac
    eval "hexn=\$_gbp_kanagawa_$name"
    _gbp_hex="#${hexn%% *}"
}

# Kanagawa's colours for fzf, as its --color option (24-bit colours).  The
# background stays the terminal's own.
gbp_palette_fzf="--color=fg:#DCD7BA,bg:-1,hl:#7E9CD8,fg+:#DCD7BA,bg+:#2A2A37,hl+:#7FB4CA\
,info:#727169,prompt:#957FB8,pointer:#98BB6C,marker:#E6C384,spinner:#957FB8\
,header:#727169,border:#54546D,gutter:-1,query:#DCD7BA"

# Set _gbp_c_<role> to the escape sequence that starts each role's colour,
# and _gbp_c_bold and _gbp_c_reset; all empty when colour is off.  $1 is
# 'auto' (the default: colour when standard output is a terminal, TERM
# isn't 'dumb' and NO_COLOR isn't set), 'always' or 'never'.  24-bit
# colour where COLORTERM says the terminal has it, else the 256-colour.
gbp_palette_colours() {
    [ -n "$ZSH_VERSION" ] && setopt local_options sh_word_split
    local on=1 entry role name hexn hex n g code
    case ${1:-auto} in
        never) on= ;;
        auto)
            if [ ! -t 1 ] || [ -n "${NO_COLOR:-}" ] || [ "${TERM:-dumb}" = dumb ]; then
                on=
            fi ;;
    esac
    _gbp_c_bold= _gbp_c_reset=
    if [ -n "$on" ]; then
        _gbp_c_bold=$'\033[1m' _gbp_c_reset=$'\033[0m'
    fi
    for entry in $gbp_palette_roles; do
        role=${entry%%:*} name=${entry#*:}
        code=
        if [ -n "$on" ]; then
            eval "hexn=\$_gbp_kanagawa_$name"
            hex=${hexn%% *} n=${hexn#* }
            case ${COLORTERM:-} in
                truecolor|24bit)
                    g=${hex#??}
                    code="38;2;$((16#${hex%????}));$((16#${g%??}));$((16#${hex#????}))" ;;
                *) code="38;5;$n" ;;
            esac
        fi
        if [ -n "$code" ]; then
            eval "_gbp_c_$role=\$'\\033[${code}m'"
        else
            eval "_gbp_c_$role="
        fi
    done
}

# Set the glyphs: _gbp_g_warning (!), _gbp_g_info (a bullet), _gbp_g_ok (a
# tick), _gbp_g_error (a cross) and _gbp_g_rule (a horizontal line), in
# ASCII where the locale isn't UTF-8
gbp_palette_glyphs() {
    case ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} in
        *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*)
            _gbp_g_warning='!' _gbp_g_info='•' _gbp_g_ok='✓' _gbp_g_error='✗' _gbp_g_rule='─' ;;
        *)
            _gbp_g_warning='!' _gbp_g_info='-' _gbp_g_ok='ok' _gbp_g_error='x' _gbp_g_rule='-' ;;
    esac
}

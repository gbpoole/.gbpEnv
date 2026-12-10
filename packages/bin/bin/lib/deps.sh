# vim:syntax=sh
# vim:filetype=sh

# The Dependencies (docs/dependencies.md): the tools and libraries gbpEnv
# uses but doesn't ship, and how to tell whether each is there.  'gbpenv
# deps' lists them and installs them; the Login report checks them.
# Sourced by bash and zsh, so valid in both; it starts no processes.
#
# One line each: <name> <tier> <os> <probe> <minimum> <target> <formula>
#   tier     required: gbpEnv doesn't work without it
#            core:     the setup is built around it; gbpEnv installs it
#            optional: one feature needs it
#            research: libraries for research code
#            Optional and research ones are installed when asked for, or
#            when named in the GBP_DEPS_WANTED Option, and are then checked
#            like core ones.
#   os       any, mac or linux
#   probe    cmd:<command>, dir:<path> (starting with $HOME, $GBP_HOME or
#            $PYENV_ROOT), or lib:<name> (lib<name> in a library directory)
#   minimum  the lowest version that works (of a cmd: probe), or -
#   target   the make target that installs it: 3rd_Party/<target> (in
#            3rd_Party/Makefile) or gbpEnv/<target> (in .gbpEnv/Makefile);
#            - for one that comes from the system's package manager
#   formula  its Homebrew formula, which 'gbpenv deps install' installs on
#            macOS when Homebrew is there (Homebrew comes before 3rd_Party
#            on every search path there; see .profile), or - to use the
#            target there too.  Homebrew isn't used on Linux (ADR 0006).
gbp_deps='
git             required any   cmd:git                            -     -                       git
make            required any   cmd:make                           -     -                       make
perl            required any   cmd:perl                           -     -                       perl
curl            required any   cmd:curl                           -     -                       curl
unzip           required any   cmd:unzip                          -     -                       unzip
cc              required any   cmd:cc                             -     -                       -
bash            required any   cmd:bash                           -     -                       bash
zsh             required any   cmd:zsh                            5.8   3rd_Party/zsh           zsh
stow            required any   cmd:stow                           -     gbpEnv/stow             stow
fzf             core     any   cmd:fzf                            -     3rd_Party/fzf           fzf
nvim            core     any   cmd:nvim                           0.11  3rd_Party/neovim        neovim
rg              core     any   cmd:rg                             -     3rd_Party/ripgrep       ripgrep
tmux            core     any   cmd:tmux                           3.2   3rd_Party/tmux          tmux
tpm             core     any   dir:$HOME/.tmux/plugins/tpm        -     3rd_Party/tpm           -
pyenv           core     any   dir:$PYENV_ROOT/bin                -     3rd_Party/pyenv         -
pyenv-default   core     any   dir:$PYENV_ROOT/versions/default   -     3rd_Party/pyenv-default -
bat             optional any   cmd:bat                            -     3rd_Party/bat           bat
fd              optional any   cmd:fd                             -     3rd_Party/fd            fd
coreutils       optional mac   cmd:gls                            -     -                       coreutils
gsed            optional mac   cmd:gsed                           -     -                       gnu-sed
xclip           optional linux cmd:xclip                          -     -                       -
node            optional any   cmd:node                           -     3rd_Party/node          node
rust            optional any   cmd:cargo                          -     3rd_Party/rust          rust
tree-sitter     optional any   cmd:tree-sitter                    -     3rd_Party/tree-sitter   tree-sitter-cli
lua             optional any   cmd:lua                            -     3rd_Party/lua           lua
luarocks        optional any   cmd:luarocks                       -     3rd_Party/luarocks      luarocks
poetry          optional any   cmd:poetry                         -     3rd_Party/poetry        poetry
uv              optional any   cmd:uv                             -     3rd_Party/uv            uv
imgcat          optional any   cmd:imgcat                         -     3rd_Party/imgcat        -
imagemagick     optional any   cmd:montage                        -     -                       imagemagick
gcc             optional any   cmd:gcc                            -     3rd_Party/gcc           gcc
cmake           optional any   cmd:cmake                          -     3rd_Party/cmake         cmake
conda           optional any   dir:$GBP_CONDA_PATH/bin            -     -                       -
juliaup         optional any   cmd:juliaup                        -     -                       juliaup
colordiff       optional any   cmd:colordiff                      -     -                       colordiff
htop            optional any   cmd:htop                           -     -                       htop
ranger          optional any   cmd:ranger                         -     -                       ranger
sshfs           optional any   cmd:sshfs                          -     -                       -
ghostscript     optional any   cmd:gs                             -     -                       ghostscript
markdownlint    optional any   cmd:markdownlint                   -     -                       markdownlint-cli
docker          optional any   cmd:docker                         -     -                       -
mpich           research any   cmd:mpicc                          -     3rd_Party/mpich         mpich
gsl             research any   cmd:gsl-config                     -     3rd_Party/gsl           gsl
cfitsio         research any   lib:cfitsio                        -     3rd_Party/cfitsio       cfitsio
gd              research any   lib:gd                             -     3rd_Party/gd            gd
fftw2           research any   lib:dfftw                          -     3rd_Party/fftw2         -
fftw3           research any   lib:fftw3                          -     3rd_Party/fftw3         fftw
'
# (the tests give their own list)
[ -n "${GBPENV_DEPS:-}" ] && gbp_deps=$GBPENV_DEPS

# Whether dependency $1 (of tier $2, for os $3) is wanted on this machine:
# required and core ones are, on their os, unless GBP_DEPS_UNWANTED names
# them, and any GBP_DEPS_WANTED names
gbp_deps_wanted() {
    case " ${GBP_DEPS_UNWANTED:-} " in *" $1 "*) return 1 ;; esac
    case $3 in
        mac) [ "${GBP_OS:-}" = Mac ] || return 1 ;;
        linux) [ "${GBP_OS:-}" = linux ] || return 1 ;;
    esac
    case $2 in required|core) return 0 ;; esac
    case " ${GBP_DEPS_WANTED:-} " in *" $1 "*) return 0 ;; esac
    return 1
}

# Whether 'gbpenv deps install' can install a dependency with make target
# $1 and Homebrew formula $2: by Homebrew on macOS when it's there, else by
# the target
gbp_deps_installable() {
    if [ "${GBP_OS:-}" = Mac ] && [ "${2:--}" != - ] && command -v brew > /dev/null 2>&1; then
        return 0
    fi
    [ "${1:--}" != - ]
}

# Whether probe $1 finds its dependency
gbp_deps_present() {
    # (not 'path', which in zsh is PATH)
    local where var dir ext
    case $1 in
        cmd:*) command -v "${1#cmd:}" > /dev/null 2>&1 ;;
        dir:*)
            where=${1#dir:}
            case $where in
                '$'*)
                    var=${where#?} var=${var%%/*}
                    case $var in *[!A-Z_]*|'') return 1 ;; esac
                    eval "dir=\${$var:-}"
                    [ -n "$dir" ] || return 1
                    where=$dir/${where#*/} ;;
            esac
            [ -d "$where" ] ;;
        lib:*)
            for dir in "${GBP_HOME}/3rd_Party/lib" /opt/homebrew/lib /usr/local/lib /usr/lib64 /usr/lib \
                    /usr/lib/x86_64-linux-gnu /usr/lib/aarch64-linux-gnu; do
                for ext in a so dylib; do
                    [ -e "$dir/lib${1#lib:}.$ext" ] && return 0
                done
            done
            return 1 ;;
        *) return 1 ;;
    esac
}

# Whether version $1 is lower than version $2 (each dot-separated numbers;
# anything after the digits of a part, as in '3.8a', is ignored)
gbp_deps_version_lt() {
    local a=$1 b=$2 x y
    while [ -n "$a$b" ]; do
        x=${a%%.*} y=${b%%.*}
        x=${x%%[!0-9]*} y=${y%%[!0-9]*}
        [ "${x:-0}" -lt "${y:-0}" ] && return 0
        [ "${x:-0}" -gt "${y:-0}" ] && return 1
        case $a in *.*) a=${a#*.} ;; *) a= ;; esac
        case $b in *.*) b=${b#*.} ;; *) b= ;; esac
    done
    return 1
}

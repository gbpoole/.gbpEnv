# vim:syntax=sh
# vim:filetype=sh

# The Dependencies (docs/dependencies.md): the tools and libraries gbpEnv
# uses but doesn't ship, and how to tell whether each is there.  'gbpenv
# deps' lists them and installs them; the Login report checks them.
# Sourced by bash and zsh, so valid in both; it starts no processes.
#
# One line each: <name> <tier> <os> <probe> <minimum> <target>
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
gbp_deps='
git             required any   cmd:git                            -     -
make            required any   cmd:make                           -     -
perl            required any   cmd:perl                           -     -
curl            required any   cmd:curl                           -     -
unzip           required any   cmd:unzip                          -     -
cc              required any   cmd:cc                             -     -
bash            required any   cmd:bash                           -     -
zsh             required any   cmd:zsh                            5.8   3rd_Party/zsh
stow            required any   cmd:stow                           -     gbpEnv/stow
fzf             core     any   cmd:fzf                            -     3rd_Party/fzf
nvim            core     any   cmd:nvim                           0.11  3rd_Party/neovim
rg              core     any   cmd:rg                             -     3rd_Party/ripgrep
tmux            core     any   cmd:tmux                           3.2   3rd_Party/tmux
tpm             core     any   dir:$HOME/.tmux/plugins/tpm        -     3rd_Party/tpm
pyenv           core     any   dir:$PYENV_ROOT/bin                -     3rd_Party/pyenv
pyenv-default   core     any   dir:$PYENV_ROOT/versions/default   -     3rd_Party/pyenv-default
bat             optional any   cmd:bat                            -     3rd_Party/bat
fd              optional any   cmd:fd                             -     3rd_Party/fd
coreutils       optional mac   cmd:gls                            -     -
gsed            optional mac   cmd:gsed                           -     -
xclip           optional linux cmd:xclip                          -     -
node            optional any   cmd:node                           -     3rd_Party/node
rust            optional any   cmd:cargo                          -     3rd_Party/rust
tree-sitter     optional any   cmd:tree-sitter                    -     3rd_Party/tree-sitter
lua             optional any   cmd:lua                            -     3rd_Party/lua
luarocks        optional any   cmd:luarocks                       -     3rd_Party/luarocks
poetry          optional any   cmd:poetry                         -     3rd_Party/poetry
uv              optional any   cmd:uv                             -     3rd_Party/uv
imgcat          optional any   cmd:imgcat                         -     3rd_Party/imgcat
imagemagick     optional any   cmd:montage                        -     -
gcc             optional any   cmd:gcc                            -     3rd_Party/gcc
cmake           optional any   cmd:cmake                          -     3rd_Party/cmake
conda           optional any   dir:$GBP_CONDA_PATH/bin            -     -
juliaup         optional any   cmd:juliaup                        -     -
colordiff       optional any   cmd:colordiff                      -     -
htop            optional any   cmd:htop                           -     -
ranger          optional any   cmd:ranger                         -     -
sshfs           optional any   cmd:sshfs                          -     -
ghostscript     optional any   cmd:gs                             -     -
markdownlint    optional any   cmd:markdownlint                   -     -
docker          optional any   cmd:docker                         -     -
mpich           research any   cmd:mpicc                          -     3rd_Party/mpich
gsl             research any   cmd:gsl-config                     -     3rd_Party/gsl
cfitsio         research any   lib:cfitsio                        -     3rd_Party/cfitsio
gd              research any   lib:gd                             -     3rd_Party/gd
fftw2           research any   lib:dfftw                          -     3rd_Party/fftw2
fftw3           research any   lib:fftw3                          -     3rd_Party/fftw3
'
# (the tests give their own list)
[ -n "${GBPENV_DEPS:-}" ] && gbp_deps=$GBPENV_DEPS

# Whether dependency $1 (of tier $2, for os $3) is wanted on this machine:
# required and core ones are, on their os, and any named in GBP_DEPS_WANTED
gbp_deps_wanted() {
    case $3 in
        mac) [ "${GBP_OS:-}" = Mac ] || return 1 ;;
        linux) [ "${GBP_OS:-}" = linux ] || return 1 ;;
    esac
    case $2 in required|core) return 0 ;; esac
    case " ${GBP_DEPS_WANTED:-} " in *" $1 "*) return 0 ;; esac
    return 1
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

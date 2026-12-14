# vim:syntax=sh
# vim:filetype=sh

# The Environment file (see ADR 0003): exported variables and search paths,
# run once per login and inherited from there.  Sourced by .bash_profile and
# .zprofile, and by .bashrc / .zshenv when a shell didn't inherit it.  It may
# run again in nested login shells, so search paths are changed only with
# 'add2path -f' (see CLAUDE.md).

# The Shared functions this needs run only in bash and zsh; other shells
# that read this file (sh login shells) get just the machine-local additions
if [ -z "$BASH_VERSION" ] && [ -z "$ZSH_VERSION" ]; then
    [ -f "${GBP_HOME:-$HOME}/.profile.local" ] && . "${GBP_HOME:-$HOME}/.profile.local"
    return 0
fi

# Set-up some generic UNIX stuff
umask 22
ulimit -c 0
unset autologout

# Find the Install directory: keep an inherited GBP_HOME if it is one,
# otherwise use the parent of the repo this file is linked from.  This lets
# gbpEnv be installed somewhere other than $HOME on a shared account.
# (zsh sets GBP_HOME in .zshenv.)
if [ -n "$BASH_VERSION" ] && { [ -z "$GBP_HOME" ] || [ ! -d "$GBP_HOME/.gbpEnv" ]; }; then
    _gbp_file=${BASH_SOURCE[0]}
    while [ -L "$_gbp_file" ]; do
        _gbp_link=$(readlink "$_gbp_file")
        case $_gbp_link in
            /*) _gbp_file=$_gbp_link ;;
            *)  _gbp_file=$(dirname "$_gbp_file")/$_gbp_link ;;
        esac
    done
    GBP_HOME=$(cd -P "$(dirname "$_gbp_file")/../../.." 2> /dev/null && pwd) || GBP_HOME=
    [ -d "$GBP_HOME/.gbpEnv" ] || GBP_HOME=$HOME
    unset _gbp_file _gbp_link
fi
export GBP_HOME=${GBP_HOME:-$HOME}

# Options (ADR 0004): this machine's settings, then the defaults for the rest
if [ -f "${GBP_HOME}/.gbpenv-config.local" ]; then
    . "${GBP_HOME}/.gbpenv-config.local"
fi
. "${GBP_HOME}/.gbpenv-config"

# Source .env file
if [ -f "${GBP_HOME}/.env" ]; then
    set -o allexport
    source ${GBP_HOME}/.env
    set +o allexport
fi

# Set autoloaded functions
my_autoload_path=${GBP_HOME}/bin/autoload
fpath=($my_autoload_path $fpath)
if [[ -d "$my_autoload_path" ]]; then
    for func in $my_autoload_path/*; do
        # zsh does things this way
        if [ -n "$ZSH_VERSION" ]; then
            autoload -Uz ${func:t}
        # autoload is not available under bash.  Do this instead.
        else
            func_filename=${func##*/}
            . $func
            export -f $func_filename
        fi
    done
fi
unset my_autoload_path

# Make sure /usr/local/bin is in the PATH
add2path -q -f /usr/local/bin

#----------------------------------------------------------------------
# System-specific settings

# Decide what sort of system we're on
if [ -f /bin/uname ] || [ -f /usr/bin/uname ]; then
  export GBP_OS=`uname`
  if [ "$GBP_OS" = 'Darwin' ]; then
     export GBP_OS='Mac'
  elif [ "$GBP_OS" = 'Linux' ]; then
     export GBP_OS='linux'
  fi
else
  echo Unknown OS type: ${GBP_OS}.
  export GBP_OS='unknown'
fi

# Set UTF encoding locale.  Needed by 'Click' for instance.
# Use en_AU where it's installed (Linux lists it as 'en_AU.utf8'); otherwise
# fall back to C.UTF-8, since an unknown locale makes every shell warn.
if locale -a 2> /dev/null | grep -qiE '^en_AU\.utf-?8$'; then
    gbp_locale='en_AU.UTF-8'
else
    gbp_locale='C.UTF-8'
fi
# LANG alone sets every category.  Drop the overrides, including any
# forwarded by ssh that this host may not have.
export LANG=$gbp_locale
export LANGUAGE=$gbp_locale
unset gbp_locale LC_ALL LC_COLLATE LC_CTYPE LC_MESSAGES LC_MONETARY LC_NUMERIC LC_TIME
export LESSCHARSET=utf-8

# Colour grep's matches (GREP_COLOR, singular, is obsolete in GNU grep 3.8+)
export GREP_COLORS='mt=0;33'

# macOS.  (Per-machine settings are Options; see .gbpenv-config.)
if [ "$GBP_OS" = 'Mac' ]; then
    # Make sure ._* files don't get added to tar files, etc.
    export COPYFILE_DISABLE=1

    # Homebrew, here so that the tool checks below (e.g. luarocks) find
    # what it installs.  It is put back in front of everything, 3rd_Party
    # included, near the end of this file.
    add2path -q -f /usr/local/bin
    add2path -q -f /usr/local/sbin
    add2path -q -f /opt/homebrew/bin
    add2path -q -f /opt/homebrew/opt/llvm/bin

    # Library and header search paths.  Each dir is added to the front, so
    # they are listed here in reverse order of preference; Homebrew's go
    # back in front near the end of this file.
    for _gbp_dir in /opt/homebrew/opt /opt/homebrew/lib ${GBP_HOME}/3rd_Party/lib ${GBP_HOME}/my_code/lib; do
        add2path -q -f -v LIBRARY_PATH $_gbp_dir
        add2path -q -f -v LD_LIBRARY_PATH $_gbp_dir
    done
    for _gbp_dir in /opt/homebrew/include ${GBP_HOME}/3rd_Party/include ${GBP_HOME}/my_code/include; do
        add2path -q -f -v CPATH $_gbp_dir
        add2path -q -f -v INCLUDE $_gbp_dir
    done
    unset _gbp_dir

    # Set Docker to use AMD64 architecture by default (M1 Macs create
    # problems when you try to deploy ARM64 images on AMD64 systems)
    export DOCKER_DEFAULT_PLATFORM=linux/amd64
fi


#----------------------------------------------------------------------

# Add '3rd_Party' and 'my_code' directories to paths
add2path -q -f ${GBP_HOME}/my_code/bin
add2path -q -f ${GBP_HOME}/3rd_Party/bin
add2path -q -f -v LD_LIBRARY_PATH ${GBP_HOME}/3rd_Party/lib
add2path -q -f -v LD_LIBRARY_PATH ${GBP_HOME}/my_code/lib
for _gbp_var in INCLUDE CPATH; do
    add2path -q -f -v $_gbp_var ${GBP_HOME}/3rd_Party/include
    add2path -q -f -v $_gbp_var ${GBP_HOME}/my_code/include
done
unset _gbp_var
add2path -q -f -v PKG_CONFIG_PATH ${GBP_HOME}/3rd_Party/lib/pkgconfig

# If using a custom-installed gcc, then 3rd party libraries will end-up in the following
# path ... prepend it to make sure it is preferred over a system install
add2path -q -f -v LD_LIBRARY_PATH ${GBP_HOME}/3rd_Party/lib64

# Add ~/bin to PATH
add2path -q -f ${GBP_HOME}/bin

# Set default editor
  export EDITOR=$(command -v nvim || command -v vim || command -v vi)

# Add scripts to the executable to the PATH
  add2path -q -f ${GBP_HOME}/bin/scripts

# Add 3rd_Party binary directory to the PATH
  add2path -q -f ${GBP_HOME}/3rd_Party/bin

# Add my_code binary directory to the PATH
  add2path -q -f ${GBP_HOME}/my_code/bin

# Configure Perl
  export PERL_LOCAL_LIB_ROOT=${GBP_HOME}/.perl5
  add2path -q -f ${PERL_LOCAL_LIB_ROOT}/bin
  add2path -q -f -v PERL5LIB ${PERL_LOCAL_LIB_ROOT}/lib/perl5
  export PERL_MB_OPT="--install_base \"${PERL_LOCAL_LIB_ROOT}\""
  export PERL_MM_OPT="INSTALL_BASE=${PERL_LOCAL_LIB_ROOT}"

## Configure Python - Start ##

# pyenv: the search paths here, the shell integration in .shrc (which
# leaves PATH alone).  The virtualenv shims go in front of pyenv's own.
export PYENV_ROOT="${GBP_HOME}/.pyenv"
add2path -q -f ${PYENV_ROOT}/bin
add2path -q -f ${PYENV_ROOT}/shims
add2path -q -f ${PYENV_ROOT}/plugins/pyenv-virtualenv/shims
if type pyenv > /dev/null 2>&1; then
   export GBP_PYENV_DEFAULT_ENV=default
   export PYENV_HOOK_PATH=${GBP_HOME}/.config/pyenv/pyenv.d/
   export PYENV_VIRTUALENV_DISABLE_PROMPT=1
fi

# cache pip-installed packages to avoid re-downloading
export PIP_DOWNLOAD_CACHE=$GBP_HOME/.pip/cache

# Add path for Poetry
add2path -q -f ${GBP_HOME}/.local/bin/

## Configure Python - End ##

# Rust set-up
# cargo and rustup keep their tools and toolchains where the 3rd_Party rust
# target put them, in the Install directory (they'd default to $HOME, which
# on a shared account isn't ours)
if [ -d "${GBP_HOME}/.cargo" ]; then
    export CARGO_HOME="${GBP_HOME}/.cargo" RUSTUP_HOME="${GBP_HOME}/.rustup"
fi
if [ -f "${GBP_HOME}/.cargo/env" ]; then
   . $GBP_HOME/.cargo/env
fi

# Set the filename for the global Matplotlib config
export MATPLOTLIBRC=${GBP_HOME}/.config/matplotlib/matplotlibrc

# Node.js, where 'gbpenv deps install node' puts it (3rd_Party/Makefile
# holds its version)
add2path -q -f ${GBP_HOME}/3rd_Party/node/bin

# Configure Luarocks (Lua package installer)
if command -v luarocks &> /dev/null; then
    # What 'luarocks path' sets, less its bin dir: luarocks only adds that
    # when missing, which reorders PATH in nested shells, so add it with
    # add2path instead.  Its search paths are Lua's defaults (';;') plus
    # the user tree, so build them here: running it takes ~200 ms.
    # (${HOME}, not ${GBP_HOME}: luarocks itself puts its user tree there.)
    gbp_lua_version=$(lua -e 'io.write((_VERSION:gsub("^Lua ", "")))' 2> /dev/null)
    if [ -n "$gbp_lua_version" ]; then
        export LUA_PATH=";;${HOME}/.luarocks/share/lua/${gbp_lua_version}/?.lua;${HOME}/.luarocks/share/lua/${gbp_lua_version}/?/init.lua"
        export LUA_CPATH=";;${HOME}/.luarocks/lib/lua/${gbp_lua_version}/?.so"
    fi
    unset gbp_lua_version
    add2path -q -f ${HOME}/.luarocks/bin
fi

# On macOS, Homebrew comes before everything else, 3rd_Party included, on
# every search path: it is how the Dependencies are installed and updated
# there, and 3rd_Party only fills in what it doesn't have
# (docs/dependencies.md).  So this stays after everything above that adds
# to these paths.
if [ "$GBP_OS" = 'Mac' ]; then
    add2path -q -f /usr/local/sbin
    add2path -q -f /usr/local/bin
    add2path -q -f /opt/homebrew/sbin
    add2path -q -f /opt/homebrew/bin
    for _gbp_dir in /opt/homebrew/opt /opt/homebrew/lib; do
        add2path -q -f -v LIBRARY_PATH $_gbp_dir
        add2path -q -f -v LD_LIBRARY_PATH $_gbp_dir
    done
    add2path -q -f -v CPATH /opt/homebrew/include
    add2path -q -f -v INCLUDE /opt/homebrew/include
    add2path -q -f -v PKG_CONFIG_PATH /opt/homebrew/lib/pkgconfig
    unset _gbp_dir
fi


# Julia (juliaup).  Configured here rather than by juliaup's own managed
# block, which only adds its bin dir when missing and so reorders PATH in
# nested shells; install with 'juliaup ... --no-modify-path'.
add2path -q -f ${GBP_HOME}/.juliaup/bin

# opencode: gbpEnv's shared settings (the opencode Package's gbpenv.json),
# which opencode merges over its global config, ~/.config/opencode/opencode.json.
# That one is each machine's own (its MCP servers, local providers): opencode
# writes it, so it isn't tracked.
if [ -f "${GBP_HOME}/.config/opencode/gbpenv.json" ]; then
    export OPENCODE_CONFIG="${GBP_HOME}/.config/opencode/gbpenv.json"
fi

# fzf, when installed from source by the 3rd_Party Makefile (its shell
# integration is loaded by .bashrc and .zshrc).  Appended, as fzf's own
# setup does.
add2path -q -b ${GBP_HOME}/.fzf/bin
# ... in the Palette's colours (docs/palette.md), ahead of any options the
# environment already gives it
if [ -f "${GBP_HOME}/bin/lib/palette.sh" ]; then
    . "${GBP_HOME}/bin/lib/palette.sh"
    case " ${FZF_DEFAULT_OPTS:-} " in
        *" $gbp_palette_fzf "*) ;;
        *) export FZF_DEFAULT_OPTS="$gbp_palette_fzf${FZF_DEFAULT_OPTS:+ $FZF_DEFAULT_OPTS}" ;;
    esac
fi

# Eliminate duplicates in paths
if [ -n "$ZSH_VERSION" ]; then
   typeset -gU cdpath fpath path
fi

# Machine-local additions (e.g. from an installer), kept out of the repo
if [ -f "${GBP_HOME}/.profile.local" ]; then
    . "${GBP_HOME}/.profile.local"
fi

# Tells .bashrc and .zshenv that a shell inherited this environment
export GBP_ENV_LOADED=1

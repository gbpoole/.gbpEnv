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
            func_filename=`basename $func`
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
  if [ $GBP_OS = 'Darwin' ]; then
     export GBP_OS='Mac'
  elif [ $GBP_OS = 'Linux' ]; then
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
if [[ -z "$LANG" ]]; then
    export LANG=$gbp_locale
    export LANGUAGE=$gbp_locale
fi
export LC_COLLATE=$gbp_locale
export LC_CTYPE=$gbp_locale
export LC_MESSAGES=$gbp_locale
export LC_MONETARY=$gbp_locale
export LC_NUMERIC=$gbp_locale
export LC_TIME=$gbp_locale
export LC_ALL=$gbp_locale
unset gbp_locale
export LESSCHARSET=utf-8

# Set system-specific stuff, first based on HOSTNAME
export GBP_HOSTNAME=`hostname`
export GBP_QUEUE_TYPE='NONE'
export GBP_CUDA_ENABLED='NO'
if [ -n $GBP_HOSTNAME ]; then
  if [ $GBP_OS = 'Mac' ]; then
    export GBP_QUEUE_TYPE='NONE'

    # Make sure ._* files don't get added to tar files, etc.
    export COPYFILE_DISABLE=1
    if [ -f "/usr/local/modules-tcl/init/sh" ]; then
      source /usr/local/modules-tcl/init/sh
    fi

    # Add LLVM/Clang to the path
    add2path -q -f /usr/local/opt/llvm/bin

    # Add MacTex to the path
    add2path -q -f /usr/local/texlive/latest/bin/x86_64-darwin

    # Add mySQL to the path
    export MYSQL_PATH=/usr/local/Cellar/mysql/5.7.19
    add2path -b -q $MYSQL_PATH/bin

    # Homebrew, here so that the tool checks below (e.g. luarocks) find
    # what it installs.  Its bin dirs are put back in front of everything
    # near the end of this file.
    add2path -q -f /usr/local/bin
    add2path -q -f /usr/local/sbin
    add2path -q -f /opt/homebrew/bin
    add2path -q -f /opt/homebrew/opt/llvm/bin

    # Library and header search paths.  Each dir is added to the front, so
    # they are listed here in reverse order of preference.
    for _gbp_dir in /opt/homebrew/opt /opt/homebrew/lib ${GBP_HOME}/3rd_Party/lib ${GBP_HOME}/my_code/lib; do
        add2path -q -f -v LIBRARY_PATH $_gbp_dir
        add2path -q -f -v LD_LIBRARY_PATH $_gbp_dir
    done
    for _gbp_dir in /opt/homebrew/include ${GBP_HOME}/3rd_Party/include ${GBP_HOME}/my_code/include; do
        add2path -q -f -v CPATH $_gbp_dir
        add2path -q -f -v INCLUDE $_gbp_dir
    done
    unset _gbp_dir

    # Set installation dir of Ananaconda
    export GBP_CONDA_PATH=${GBP_HOME}/miniconda3/

    # Set Docker to use AMD64 architecture by default (M1 Macs create
    # problems when you try to deploy ARM64 images on AMD64 systems)
    export DOCKER_DEFAULT_PLATFORM=linux/amd64

  elif [[ $GBP_HOSTNAME = farnarkle* ]] || [[ $GBP_HOSTNAME = data-mover* ]] || [[ $GBP_HOSTNAME = john* ]] || [[ $GBP_HOSTNAME = bryan* ]] ; then
    export GBP_QUEUE_TYPE='SLURM'
    export GBP_CUDA_ENABLED='YES'
    if [ ! -z ${EBROOTANACONDA3+x} ];then
       export GBP_CONDA_PATH=${EBROOTANACONDA3}
    fi
  elif [ $GBP_HOSTNAME = 'g2.hpc.swin.edu.au' ]; then
    export GBP_QUEUE_TYPE='PBS'
  elif [[ $GBP_HOSTNAME = sstar* ]]; then
    export GBP_QUEUE_TYPE='NONE'
  fi
  # Unrecognised hosts silently keep the defaults set above
  # (shell startup must stay quiet; see .test/tests)
fi

# macOS specific
if [ $GBP_OS = 'Mac' ]; then

    # /etc/zprofile is loaded and invokes
    # /usr/libexec/path_helper that might slow down start-up.
    # Better enter directly the content of /etc/paths.d here

    # /etc/paths.d/40-XQuartz
    add2path -b -q /opt/X11/bin

    # /etc/paths.d/MacGPG2
    add2path -b -q /usr/local/MacGPG2/bin

    # GNU Core Utils
    # brew info coreutils
    # Add this to the end to prevent the following error when
    # calling 'stty -g' in the autoloaded functions
    #add2path -b -q /usr/local/opt/coreutils/libexec/gnubin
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

# Set-up Anaconda
GBP_USE_CONDA=false
if [ "$GBP_USE_CONDA" = true ] && [ -f ${GBP_CONDA_PATH}/etc/profile.d/conda.sh ]; then
    source ${GBP_CONDA_PATH}/etc/profile.d/conda.sh

    # Set-up some scripts so that Tox can find all the versions of
    # python we have installed under Anaconda.  This assumes that there is
    # a conda environment named pythonX.Y for every X.Y version of python
    # we may want to run tox against.
    #
    # To create a new conda environment for python version X.Y, run this:
    #    conda create --name pythonX.Y python=X.Y
    #
    # Also, you might have to install the Anaconda version of virtualenv like this:
    #    conda install virtualenv
    #
    # See here for more info and for directions for how to do this under windows:
    #    https://deparkes.co.uk/2018/06/04/use-tox-with-anaconda/
    if [ -n "$ZSH_VERSION" ]; then
        unsetopt nomatch
    fi
    GBP_CONDA_SCRIPTS_PATH=$GBP_HOME/bin/anaconda
    if [ ! -d $GBP_CONDA_SCRIPTS_PATH ];then
        mkdir $GBP_CONDA_SCRIPTS_PATH
    fi
    if [ -d $GBP_CONDA_PATH/envs ]; then
        export GBP_CONDA_ENVS_PATH=$GBP_CONDA_PATH/envs
        GBP_CONDA_ENVS_PATH_LIST=`find $GBP_CONDA_ENVS_PATH/python?.?/bin -name "python?.?" 2> /dev/null`
        fi
      if [ -z "$GBP_CONDA_ENVS_PATH_LIST" ]; then
          export GBP_CONDA_ENVS_PATH=${GBP_HOME}/.conda/envs
          GBP_CONDA_ENVS_PATH_LIST=`find $GBP_CONDA_ENVS_PATH/python?.?/bin -name "python?.?" 2> /dev/null`
      fi
      if [ -z "$GBP_CONDA_ENVS_PATH_LIST" ]; then
          unset GBP_CONDA_ENVS_PATH
      else
          # For some reason, I need to redo the find because it doesn't iterate over items if I use $GBP_CONDA_ENVS_PATH_LIST
          for path_i in `find $GBP_CONDA_ENVS_PATH/python?.?/bin -name "python?.?"`; do
              version_i=`basename $path_i`
              exec_i=$GBP_CONDA_SCRIPTS_PATH/$version_i
              if [ ! -x $exec_i ]; then
                  echo "#!/bin/bash" > $exec_i
                  echo $path_i '"$@"' >> $exec_i
                  chmod uo+x $exec_i
              fi
          done
      fi
      add2path -q -f $GBP_CONDA_SCRIPTS_PATH
      if [ -n "$ZSH_VERSION" ]; then
          setopt nomatch
      fi
  fi

# Set default editor
  export EDITOR=$(command -v vim || command -v vi)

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

# Set 'default' Anaconda environment
# This needs to be after the autoload functions are loaded
  if [ "$GBP_USE_CONDA" = true ] && type conda.load > /dev/null 2>&1; then
    conda.load default
  fi

# pyenv: the search paths here, the shell integration in .bashrc (which
# leaves PATH alone).  The virtualenv shims go in front of pyenv's own.
export PYENV_ROOT="${GBP_HOME}/.pyenv"
add2path -q -f ${PYENV_ROOT}/bin
add2path -q -f ${PYENV_ROOT}/shims
add2path -q -f ${PYENV_ROOT}/plugins/pyenv-virtualenv/shims
if type pyenv > /dev/null 2>&1; then
   export GBP_PYENV_DEFAULT_VERSION=3.14.3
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
if [ -f "${GBP_HOME}/.cargo/env" ]; then
   . $GBP_HOME/.cargo/env
fi

# Set the filename for the global Matplotlib config
export MATPLOTLIBRC=${GBP_HOME}/.config/matplotlib/matplotlibrc

# Set the verion of Node.js that we will use and add it to the path
# n.b.: If you change this, then node needs to be updated - not just here - but
#       on any other extant install of .gbpEnv that will pull this change.
# TODO: Find a better way to manage this
export GBP_NODE_VERSION=25.4.0
if [ $GBP_OS = 'Mac' ]; then
    export GBP_NODE_PLATFORM=darwin-x64
else
    export GBP_NODE_PLATFORM=linux-x64
fi
export NODEJS_HOME=${GBP_HOME}/3rd_Party/node-v${GBP_NODE_VERSION}-${GBP_NODE_PLATFORM}
add2path -q -f $NODEJS_HOME/bin

# Configure Luarocks (Lua package installer)
if command -v luarocks &> /dev/null; then
    # luarocks only adds its bin dir when missing, which reorders PATH in
    # nested shells; add it with add2path instead
    eval "$(luarocks path --no-bin)"
    add2path -q -f ${HOME}/.luarocks/bin
fi

# Keep Homebrew ahead of everything else on macOS
if [ "$GBP_OS" = 'Mac' ]; then
    add2path -q -f /usr/local/sbin
    add2path -q -f /usr/local/bin
    add2path -q -f /opt/homebrew/sbin
    add2path -q -f /opt/homebrew/bin
fi

add2path -q -f ${HOME}/.poetry/bin

# Julia (juliaup).  Configured here rather than by juliaup's own managed
# block, which only adds its bin dir when missing and so reorders PATH in
# nested shells; install with 'juliaup ... --no-modify-path'.
add2path -q -f ${GBP_HOME}/.juliaup/bin

# fzf, when installed from source by the 3rd_Party Makefile (its shell
# integration is loaded by .bashrc and .zshrc).  Appended, as fzf's own
# setup does.
add2path -q -b ${GBP_HOME}/.fzf/bin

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

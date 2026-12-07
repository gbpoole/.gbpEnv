#!/bin/bash
# vim:syntax=sh
# vim:filetype=sh

# If we're running tests, then exit with failure upon any error
if [ -n "$GBPENV_TEST" ] ; then
    set -e
fi

# Set-up some generic UNIX stuff
umask 22
ulimit -c 0
unset autologout

# Find the Install directory: keep an inherited GBP_HOME if it is one,
# otherwise use the parent of the repo this file is linked from.  This lets
# gbpEnv be installed somewhere other than $HOME on a shared account.
# (zsh sets GBP_HOME in .zshenv before sourcing this file.)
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
export GBP_HOME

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

# Set all system-specific stuff
source ${GBP_HOME}/.bashrc.system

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

# Run all remote interactive shells in tmux
  if [[ ! $GBP_OS = 'Mac' ]]; then
      TMUX_CMD="tmux"
      TMUX_DEFAULT_SESSION="default"
      if command -v tmux &> /dev/null && [ -n "$PS1" ] && [[ ! "$TERM" =~ screen ]] && [[ ! "$TERM" =~ tmux ]] && [ -z "$TMUX" ]; then
          if tmux has-session -t $TMUX_DEFAULT_SESSION 2>/dev/null; then
              ${TMUX_CMD} -2 attach-session -t $TMUX_DEFAULT_SESSION
          else
              ${TMUX_CMD} -2 new-session -s $TMUX_DEFAULT_SESSION
          fi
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

# Init pyenv
export PYENV_ROOT="${GBP_HOME}/.pyenv"
add2path -q -f ${PYENV_ROOT}/bin
add2path -q -f ${PYENV_ROOT}/shims
if type pyenv > /dev/null 2>&1; then
   export GBP_PYENV_DEFAULT_VERSION=3.14.3
   export GBP_PYENV_DEFAULT_ENV=default
   default_pyenv_env_link="${PYENV_ROOT}/versions/${GBP_PYENV_DEFAULT_ENV}"
   export PYENV_HOOK_PATH=${GBP_HOME}/.config/pyenv/pyenv.d/
   export PYENV_VIRTUALENV_DISABLE_PROMPT=1
   eval "$(pyenv init -)"
   eval "$(pyenv virtualenv-init -)"
   # virtualenv-init prepends its shims even when present; collapse repeats
   add2path -q -f ${PYENV_ROOT}/plugins/pyenv-virtualenv/shims
   if ! pyenv prefix ${GBP_PYENV_DEFAULT_ENV} >/dev/null 2>&1; then
      echo "Default Python environment ("${GBP_PYENV_DEFAULT_ENV}") not found ... initializing ..."
      pyenv install -s ${GBP_PYENV_DEFAULT_VERSION}
      pyenv virtualenv ${GBP_PYENV_DEFAULT_VERSION} ${GBP_PYENV_DEFAULT_ENV}
      if ! pyenv prefix ${GBP_PYENV_DEFAULT_ENV} >/dev/null 2>&1; then
         if [[ -L "${default_pyenv_env_link}" && ! -e "${default_pyenv_env_link}" ]]; then
            rm "${default_pyenv_env_link}"
            pyenv virtualenv ${GBP_PYENV_DEFAULT_VERSION} ${GBP_PYENV_DEFAULT_ENV}
         fi
      fi
      pyenv global ${GBP_PYENV_DEFAULT_ENV}
   fi
   pyenv activate ${GBP_PYENV_DEFAULT_ENV} 2>/dev/null
fi
unset PYENV_VERSION
unset default_pyenv_env_link

# cache pip-installed packages to avoid re-downloading
export PIP_DOWNLOAD_CACHE=$GBP_HOME/.pip/cache

# Add path for Poetry
add2path -q -f ${GBP_HOME}/.local/bin/

## Configure Python - End ##

# Create aliases
source ${GBP_HOME}/.alias.bash

# Rust set-up
if [ -f "${GBP_HOME}/.cargo/env" ]; then
   . $GBP_HOME/.cargo/env
fi

# Set the filename for the global Matplotlib config
export MATPLOTLIBRC=${GBP_HOME}/.config/matplotlib/matplotlibrc

# Set the prompt (if setprompt is defined; generally not if we're not in zsh)
# 'setprompt' is set as an alias in .alias.bash
if [ -n "$ZSH_VERSION" ]; then
    if [ ! `alias | grep "setprompt" | wc -l` = 0 ]; then
        setprompt
    fi
else
    if [ `type -t setprompt` ]; then
        setprompt
    fi
fi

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

# Configure Fuzzy Finder (fzf)
if [ -n "$ZSH_VERSION" ]; then
    [ -f ${GBP_HOME}/.fzf.zsh ] && source ${GBP_HOME}/.fzf.zsh
else
    [ -f ${GBP_HOME}/.fzf.bash ] && source ${GBP_HOME}/.fzf.bash
fi

# Source the Rust environment (if there is one)
if [ -e "$GBP_HOME/.cargo/env" ]; then
   . "$GBP_HOME/.cargo/env"
fi

# Eliminate duplicates in paths
if [ -n "$ZSH_VERSION" ]; then
   typeset -aU cdpath fpath path
else
   typeset -a cdpath fpath path
fi

# The "-f test" above sets $? to 1 if .fzf.X is not installed.  This breaks the
# CI tests.  To deal with this, true sets $? to zero and leads to a '0' return.
# This is safe to do because 'set -e' is set above and if we get to here, then the
# return should be zero.
true

# Julia (juliaup).  Configured here rather than by juliaup's own managed
# block, which only adds its bin dir when missing and so reorders PATH in
# nested shells; install with 'juliaup ... --no-modify-path'.
add2path -q -f ${GBP_HOME}/.juliaup/bin
if [ -n "${BASH_VERSION:-}" ] && [ -f "${GBP_HOME}/.julia/juliaup/completions/bash.sh" ]; then
    source "${GBP_HOME}/.julia/juliaup/completions/bash.sh"
fi

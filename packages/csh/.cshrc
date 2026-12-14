
# Set-up some generic UNIX stuff
umask 22
limit coredumpsize 0
unset autologout

# The Install directory: GBP_HOME, when it's inherited (an install
# somewhere other than the home directory), else the home directory.
# (Never the current directory, which is only the home directory at login.)
if ( ! $?GBP_HOME ) setenv GBP_HOME ${HOME}

# Set all system-specific stuff
source ${GBP_HOME}/.system.csh

# These lines set-up gbpCode
setenv GBP_SRC  ${GBP_HOME}'/gbpCode/'
if ( -f ${GBP_SRC}/.cshrc.myCode ) then
  source ${GBP_SRC}/.cshrc.myCode
else if ( -f ${GBP_SRC}/.cshrc.gbpCode ) then
  source ${GBP_SRC}/.cshrc.gbpCode
endif
setenv PATH  "${GBP_SRC}/my_code/bin/:${PATH}"

# Add 3rd_Party binary directory to the PATH
setenv PATH "${GBP_HOME}/3rd_Party/bin/:${PATH}"

# Create all my aliases
source ${GBP_HOME}/.alias.csh

# Set the prompt
setprompt


# Julia (juliaup).  Set here rather than in juliaup's own managed block,
# which juliaup rewrites (to $HOME, not GBP_HOME); see .profile.
set path = (${GBP_HOME}/.juliaup/bin $path)

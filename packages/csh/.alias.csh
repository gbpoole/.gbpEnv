#!/bin/tcsh -f

# Generic UNIX aliases
alias setprompt  'set prompt = "\n%{\033[31m%}[`hostname -s`: %c] >%{\033[0m%} "'
alias cd         'chdir \!* && setprompt'
if ( $GBP_OS == 'Mac' ) then
   alias ls         'ls -CG'
   alias lsl        'ls -CGlhrt'
else
   alias ls         'ls -CG --color=auto'
   alias lsl        'ls -CGlhrt --color=auto'
endif

alias top 'htop'

# Useful commands to remember
alias compress_ps 'gs -q -dLEVEL3 -dASCII -- ~/bin/encode.ps $1 $2'

# Mac aliases
if ( $GBP_OS == 'Mac' ) then
   alias runz            /Applications/runz/runz
   alias rz_completeness /Applications/runz/rz_completeness.pl
endif

# Some stuff particular to having PBS
if ( $GBP_QUEUE_TYPE == 'PBS' ) then
  alias qstat_me 'qstat -n1 -u '$USER
  alias qsm      qstat_me
endif

# This machine's own aliases (hosts to log in to, say), which the repo,
# being public, mustn't hold: in the untracked .alias.csh.local
if ( -f ${GBP_HOME}/.alias.csh.local ) source ${GBP_HOME}/.alias.csh.local

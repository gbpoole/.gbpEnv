
# Decide what sort of system we're on
if ( -f /bin/uname ||  -f /usr/bin/uname ) then
  setenv GBP_OS `uname`
  if ( $GBP_OS == 'Darwin') then
     setenv GBP_OS 'Mac'
  else if ($GBP_OS == 'Linux') then
     setenv GBP_OS 'linux'
  else
     setenv GBP_OS 'unknown'
  endif
else
  setenv GBP_OS 'unknown'
endif

# The queue type: the GBP_QUEUE_TYPE Option where it's set (in
# .gbpenv-config.local, as bash and zsh read it), else none.  (Per-host
# settings, which named machines in this public repo, are gone; a machine's
# own go in .alias.csh.local.)
if ( ! $?GBP_QUEUE_TYPE ) setenv GBP_QUEUE_TYPE 'SERIAL'
if ( $GBP_OS == 'Mac' ) then
  # Make sure ._* files don't get added to tar files, etc.
  setenv COPYFILE_DISABLE 1
  if ( -d /opt/local/bin ) setenv PATH "/opt/local/bin:/opt/local/sbin:${PATH}"
endif

# runz (RUNZ_PROJECT=2 is LRG mode) and PGPLOT, where they're installed
if ( -d /Applications/runz ) then
  setenv RUNZ         '/Applications/runz/'
  setenv RUNZ_PROJECT 2
endif
if ( -d ${GBP_HOME}/3rd_Party/pgplot/lib ) then
  setenv PGPLOT_DIR   ${GBP_HOME}/3rd_Party/pgplot/lib
  setenv PGPLOT_FONT  ${GBP_HOME}/3rd_Party/pgplot/lib/grfont.dat
endif

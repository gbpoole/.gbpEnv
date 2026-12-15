#!/usr/bin/env zsh
# vim:syntax=zsh
# vim:filetype=zsh

# gbpPrompt: gbpEnv's look for Pure (https://github.com/sindresorhus/pure),
# the plugin that draws the prompt.  scripts/prompt.zsh sources this once
# plugins.zsh has loaded Pure, which has set itself up by then; Pure's
# files are upstream's, unchanged.  It adds:
#
# - the preprompt's segments, in this order: the path; user@host (over SSH,
#   in a container, or as root); git: an icon and the branch, then the dirty
#   marker and the arrows; the Python env; the conda env; the run time
# - the Python env: an active virtualenv that pyenv didn't make, by its
#   name, or else the pyenv version, found the way pyenv finds it but
#   without running pyenv, and coloured differently when it comes from the
#   global version file
# - the colours of the Kanagawa theme (wave), as defaults that
#   scripts/prompt.zsh sets from the Palette; 24-bit, or the nearest
#   256-colour (zsh/nearcolor) where COLORTERM doesn't say the terminal has
#   24-bit colour
# - a symbol before the prompt symbol (GBPPROMPT_PROMPT_PRESYMBOL), and the
#   prompt symbol in the prompt:vicmd colour in vi command mode
# - a rule across the terminal above each prompt, if asked for:
#   zstyle :prompt:gbpPrompt:rule show yes
#
# Pure's options (the PURE_* variables and zstyle :prompt:pure:...) all
# apply, colours included, e.g. zstyle :prompt:pure:pyenv:global color red.
# gbpPrompt's own colour names are pyenv, pyenv:global, conda, prompt:vicmd
# and rule; prompt:preprompt is the presymbol's.

# Set psvar[24] to the Python env: an active virtualenv that pyenv didn't
# make, by its name, or else the pyenv version, as 'pyenv version-name' names
# it.  Set prompt_gbpPrompt_pyenv_color to the colour for where it came from:
# a virtualenv, the PYENV_VERSION variable or the nearest .python-version
# (pyenv), or the global version file (pyenv:global).  Empty where neither
# is in use.
prompt_gbpPrompt_pyenv() {
	setopt localoptions noshwordsplit
	psvar[24]=
	typeset -g prompt_gbpPrompt_pyenv_color=pyenv

	# A virtualenv not made by pyenv (python -m venv, virtualenv), by name
	if [[ -n $VIRTUAL_ENV && $VIRTUAL_ENV != ${PYENV_ROOT:-$HOME/.pyenv}/* ]]; then
		psvar[24]=${VIRTUAL_ENV_PROMPT:-${VIRTUAL_ENV:t}}
		# Python 3.11 and 3.12 venvs set it to '(name) '
		[[ $psvar[24] == \(*\)\  ]] && psvar[24]=${psvar[24][2,-3]}
		return
	fi
	(( $+functions[pyenv] || $+commands[pyenv] )) || return

	local version=$PYENV_VERSION file= dir line
	local -a versions words
	if [[ -z $version ]]; then
		# The nearest .python-version above PYENV_DIR, then above PWD
		for dir in ${PYENV_DIR:-$PWD} $PWD; do
			while :; do
				if [[ -f $dir/.python-version ]]; then
					file=$dir/.python-version
					break 2
				fi
				[[ -n $dir ]] || break
				dir=${dir%/*}
			done
		done
		if [[ -z $file ]]; then
			file=${PYENV_ROOT:-$HOME/.pyenv}/version
			prompt_gbpPrompt_pyenv_color=pyenv:global
		fi
		# The first word of each line, skipping blank lines and comments
		if [[ -r $file ]]; then
			for line in ${(f)"$(<$file)"}; do
				words=(${=line//$'\r'/ })
				[[ -n $words[1] && $words[1] != \#* ]] && versions+=($words[1])
			done
		fi
		version=${(j.:.)versions}
	fi
	versions=(${(s.:.)version})
	psvar[24]=${(j.:.)versions#python-}
	[[ -n $psvar[24] ]] || psvar[24]=system
}

# Set psvar[26] while in vi command mode (Pure itself changes the symbol)
prompt_gbpPrompt_keymap_widget() {
	case $KEYMAP in
		vicmd|visual) psvar[26]=1 ;;
		*) psvar[26]= ;;
	esac
	prompt_pure_reset_prompt
}

prompt_gbpPrompt_precmd() {
	psvar[27]=
	zstyle -t :prompt:gbpPrompt:rule show && psvar[27]=1
	prompt_gbpPrompt_pyenv
	psvar[25]=${CONDA_DEFAULT_ENV//[$'\t\r\n']}
}

prompt_gbpPrompt_setup() {
	# Pure, set up already by its plugin
	(( $+functions[prompt_pure_setup] )) || return 1

	# The colours of the Kanagawa theme (wave); where the terminal has no
	# 24-bit colour, zsh/nearcolor picks the nearest of its 256
	[[ $COLORTERM == (truecolor|24bit) ]] || zmodload zsh/nearcolor 2>/dev/null
	typeset -gA prompt_pure_colors_default prompt_pure_colors
	prompt_pure_colors_default+=(
		conda                '#7AA89F'
		custom:prefix        '#727169'
		custom:suffix        '#727169'
		execution_time       '#FFA066'
		git:action           '#FF9E3B'
		git:arrow            '#E6C384'
		git:branch           '#957FB8'
		git:branch:cached    '#727169'
		git:dirty            '#E6C384'
		git:stash            '#7FB4CA'
		host                 '#938AA9'
		node_version         '#98BB6C'
		path                 '#7E9CD8'
		prompt:continuation  '#727169'
		prompt:error         '#E82424'
		prompt:preprompt     '#54546D'
		prompt:success       '#98BB6C'
		prompt:vicmd         '#957FB8'
		pyenv                '#98BB6C'
		pyenv:global         '#727169'
		rule                 '#54546D'
		suspended_jobs       '#E82424'
		user                 '#9CABCA'
		user:root            '#E82424'
		virtualenv           '#727169'
	)
	prompt_pure_colors=("${(@kv)prompt_pure_colors_default}")
	prompt_pure_set_path_separator

	# Vi command mode (psvar[26]) colours the prompt symbol.  It's cleared
	# when a line finishes in Pure's own zle-line-finish widget, not one of
	# gbpPrompt's: before zsh 5.9, a third zle-line-finish hook (after
	# zsh-syntax-highlighting's and Pure's) sets zsh-autosuggestions
	# recursing at every prompt ("maximum nested function level reached").
	zle -N prompt_gbpPrompt_keymap_widget
	if (( $+functions[add-zle-hook-widget] )); then
		add-zle-hook-widget zle-keymap-select prompt_gbpPrompt_keymap_widget
	fi
	if (( $+functions[prompt_pure_reset_vim_prompt_widget] && ! $+functions[prompt_gbpPrompt_pure_reset_vim] )); then
		functions[prompt_gbpPrompt_pure_reset_vim]=$functions[prompt_pure_reset_vim_prompt_widget]
		prompt_pure_reset_vim_prompt_widget() {
			psvar[26]=
			prompt_gbpPrompt_pure_reset_vim "$@"
		}
	fi

	# The pyenv version and conda env (psvar[24] and [25]), set before
	# Pure's precmd draws the preprompt
	typeset -ga precmd_functions
	precmd_functions=(${precmd_functions:#prompt_gbpPrompt_precmd})
	local i=${precmd_functions[(ie)prompt_pure_precmd]}
	precmd_functions[i,i-1]=(prompt_gbpPrompt_precmd)

	# Pure's PROMPT (see prompt_pure_setup for the psvar entries it uses),
	# with the segments in gbpPrompt's order
	local hostname_part=''
	if (( prompt_pure_state[show_host] )); then
		hostname_part='%F{$prompt_pure_colors[host]}@%m%f'
	fi
	# A rule across the terminal above the rest, if asked for (psvar[27])
	PROMPT='%(27V.%F{$prompt_pure_colors[rule]}${(l:COLUMNS-1::─:):-}%f${prompt_newline}.)'
	PROMPT+='%(22V.%F{$prompt_pure_colors[custom:prefix]}%22v%f .)'
	PROMPT+='%(12V.%F{$prompt_pure_colors[suspended_jobs]}%12v%f .)'
	PROMPT+='${${prompt_pure_path_separator_dimmed:+$(prompt_pure_render_dimmed_path)}:-${prompt_pure_path_segment}}'
	PROMPT+='%(13V. %F{$prompt_pure_colors['"${prompt_pure_state[user_color]:-user}"']}%n%f'"${hostname_part}"'.)'
	PROMPT+='%(14V. %F{${prompt_pure_git_branch_color}}'$'''%14v%f%(15V.%F{$prompt_pure_colors[git:dirty]}%15v%f.)%(17V.%F{$prompt_pure_colors[git:arrow]}%17v%f.).)'
	PROMPT+='%(16V. %F{$prompt_pure_colors[git:action]}%16v%f.)'
	PROMPT+='%(18V. %F{$prompt_pure_colors[git:stash]}%18v%f.)'
	PROMPT+='%(24V. %F{$prompt_pure_colors[$prompt_gbpPrompt_pyenv_color]}'$'''%24v%f.)'
	PROMPT+='%(25V. %F{$prompt_pure_colors[conda]}'$'''%25v%f.)'
	PROMPT+='%(21V. %F{$prompt_pure_colors[node_version]}%21v%f.)'
	PROMPT+='%(19V. %F{$prompt_pure_colors[execution_time]}%19v%f.)'
	PROMPT+='%(23V. %F{$prompt_pure_colors[custom:suffix]}%23v%f.)'
	PROMPT+='${prompt_newline}'

	# The prompt line: the presymbol, then the prompt symbol, coloured for
	# vi command mode, else red after a failed command
	local prompt_indicator='%F{$prompt_pure_colors[prompt:preprompt]}${GBPPROMPT_PROMPT_PRESYMBOL//\%/%%}%f'
	prompt_indicator+='%(26V.%F{$prompt_pure_colors[prompt:vicmd]}.%(?.%F{$prompt_pure_colors[prompt:success]}.%F{$prompt_pure_colors[prompt:error]}))${prompt_pure_state[prompt]}%f '
	PROMPT+=$prompt_indicator
	PROMPT2='%F{$prompt_pure_colors[prompt:continuation]}... %(1_.%_ .%_)%f'$prompt_indicator
}

prompt_gbpPrompt_setup

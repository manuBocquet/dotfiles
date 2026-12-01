# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# Functions divers

function search {
    # Récursif, insensible à la casse, ignore les fichiers binaires (-I)
    command grep -rIin --color=auto -- "$1" .
}

function term_title {
    echo -ne "\033]0;"$*"\007"
}

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [[ -f /usr/share/bash-completion/bash_completion ]]; then
    . /usr/share/bash-completion/bash_completion
  elif [[ -f /etc/bash_completion ]]; then
    . /etc/bash_completion
  fi
fi

# Source global definitions
if [[ -f /etc/bashrc ]]; then
    . /etc/bashrc
fi

# Alias definitions.
if [[ -f ~/.bash_aliases ]]; then
    . ~/.bash_aliases
fi

# Some settings ...
# Propriétaire du terminal = vrai utilisateur, même après `sudo su -`
# (historique séparé par personne pour root). Sans terminal : $USER.
export TTY=$(tty 2>/dev/null)
export REAL_USER=$(stat -c %U "$TTY" 2>/dev/null || stat -f %Su "$TTY" 2>/dev/null)
export REAL_USER=${REAL_USER:-${USER:-$(id -un)}}
export EDITOR=vim

# https://geoff.greer.fm/lscolors/
export LSCOLORS='exfxcxdxcxexexcxcxdxdx'
export LS_COLORS='di=34:ln=35:so=32:pi=33:ex=32:bd=34:cd=34:su=32:sg=32:tw=33:ow=33'

# History - don't put duplicate lines or lines starting with space in the history.
# Ne pas écraser l'historique à la fermeture
shopt -s histappend
# ignoreboth = ignorespace + ignoredups ; erasedups supprime aussi les anciens doublons
export HISTCONTROL=ignoreboth:erasedups
export HISTSIZE=10000
export HISTFILESIZE=2000
export HISTFILE=~/.history_${REAL_USER}
export HISTIGNORE='ls -l:ls -la:ls:pwd:date:'
# Ajouter la date et l'heure aux commandes
export HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S  "

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# Specific bashrc definitions
if [[ -f ~/.bashrc_local ]]; then
    . ~/.bashrc_local
fi

if [[ -n "${ENV}" ]]; then
    term_title "${ENV}"
fi

# My python prompt
if [[ -f ~/dotfiles/prompt.sh ]]; then
    . ~/dotfiles/prompt.sh
fi

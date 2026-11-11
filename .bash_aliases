

alias grep='grep -d skip'

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    alias grep='grep -d skip --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias ldf='df -hl'
alias ldfx='df -hTlt xfs'
alias diff='diff --color'
alias nodash="sed '/^\ *#/d'"
alias ssh2="ssh -o ClearAllForwardings=yes"
alias lost="lsof +L1"
alias ldu="du -xhd 1"

if [ -x /usr/bin/bat ]; then
    alias cat='bat -n'
fi

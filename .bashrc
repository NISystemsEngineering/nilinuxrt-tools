# --- Locale ---
# nilinuxrt has no locale-gen tooling; set a safe built-in locale.
# C.UTF-8 is compiled into glibc and requires no generated locale data.
# Fall back to plain C (ASCII-safe, always present) if unavailable.
if locale -a 2>/dev/null | grep -q '^C\.UTF-8$'; then
    export LANG=C.UTF-8
    export LC_ALL=C.UTF-8
else
    export LANG=C
    export LC_ALL=C
fi

# --- XDG runtime dir (only create once per user, not on every subshell) ---
export XDG_RUNTIME_DIR=/tmp/runtime-$USER
if [ ! -d "$XDG_RUNTIME_DIR" ]; then
    mkdir -p "$XDG_RUNTIME_DIR"
    chmod 700 "$XDG_RUNTIME_DIR"
fi

# Nothing below this guard runs in non-interactive shells (e.g. scp, rsync).
# This prevents bind/complete errors when .bashrc is sourced by scripts.
[[ $- == *i* ]] || return

# --- Colored prompt - shows user@host:directory in green/blue ---
export PS1='\[\e[1;32m\]\u@\h\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]\$ '

# --- Colored output ---
alias ls='ls --color=auto'
alias ll='ls -lah --color=auto'
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'

# --- Handy aliases ---
alias ..='cd ..'
alias ...='cd ../..'

# --- Bash completion ---
if [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
fi

# --- Readline / tab completion behaviour ---
bind 'set completion-ignore-case on'
bind 'set show-all-if-ambiguous on'
bind 'set mark-directories on'
bind 'set colored-stats on'
bind 'set expand-tilde off'
bind 'set colored-completion-prefix on'

# --- Custom completions ---
complete -A hostname ssh scp ping
complete -v export unset

# --- History ---
# Arrow keys search history based on current typed prefix
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'

export HISTSIZE=5000
export HISTFILESIZE=10000
export HISTCONTROL=ignoredups:erasedups

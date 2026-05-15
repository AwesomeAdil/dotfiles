# Locale + editor
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export EDITOR=nvim
export VISUAL=nvim

# Suppress oh-my-zsh's insecure-completion-fix warnings
ZSH_DISABLE_COMPFIX=true

# Completion cache (fixed: $HOME expands; tilde in single quotes did not)
export ZSH_COMPDUMP="$HOME/.cache/zsh/zcompdump"

# Force a 256-color terminal so older programs render colors
export TERM=xterm-256color

# FZF defaults — preserved from prior config
export FZF_DEFAULT_OPTS="--multi --height=50% --margin=5%,2%,2%,5% --layout=reverse-list --border=double --info=inline --prompt='$>' --pointer='→' --marker='♡' --header='CTRL-c or ESC to quit' --color='dark,fg:magenta'"

# Source secrets if present (NOT in repo; lives at ~/.config/zsh/secrets.zsh)
[ -f "$HOME/.config/zsh/secrets.zsh" ] && source "$HOME/.config/zsh/secrets.zsh"

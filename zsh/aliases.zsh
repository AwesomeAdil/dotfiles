# Listing (uses lsd — already installed)
alias ls='lsd'
alias l='ls -l'
alias la='ls -a'
alias ll='ls -lah'
alias lla='ls -la'
alias lt='ls --tree'

# Git
alias gs='git status'
alias gd='git diff'
alias gco='git checkout'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'

# Convenience
alias reload='source ~/.zshrc'
alias dots='cd ~/dotfiles'
alias wmkeys='cat ~/dotfiles/docs/keymap.md'

# Kitten icat (kitty image viewer — still useful even off kitty)
alias icat='kitten icat'

# Display rotation — for the user's external monitor
alias rot9='displayplacer "id:88F2C0FE-E8C4-4CB5-800A-C2C520BEC6F5 degree:90 res:1080x1920 scaling:on"'
alias rot0='displayplacer "id:88F2C0FE-E8C4-4CB5-800A-C2C520BEC6F5 degree:0 res:1920x1080 scaling:on"'

# Processing language runner
alias pjava='processing-java --sketch=$PWD --run'

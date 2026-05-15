export ZSH="$HOME/.oh-my-zsh"

# Plugin list — preserved from prior config
plugins=(
  git
  zsh-autosuggestions
  emoji-clock
  sudo
  emoji
  zsh-syntax-highlighting
  colored-man-pages
  python
  fzf
  web-search
  z
)

# Load oh-my-zsh (note: ZSH_THEME is intentionally unset — Starship handles the prompt)
source "$ZSH/oh-my-zsh.sh"

# FZF zsh integration (Ctrl-R history search, Ctrl-T file finder, Alt-C cd)
command -v fzf >/dev/null && eval "$(fzf --zsh)"

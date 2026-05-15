# Starship prompt — replaces ZSH_THEME from oh-my-zsh.
# Initialized last so it overrides oh-my-zsh's default prompt rendering.
command -v starship >/dev/null && eval "$(starship init zsh)"

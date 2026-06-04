# Keybindings — zsh emacs keymap (sourced after plugins so these win).
#
# Word navigation moved from ⌥←/→ to ⌃←/→. AeroSpace now grabs ⌥←/→ globally
# to cycle workspaces (see aerospace/aerospace.toml), so the terminal never
# sees them anymore. The native macOS "Move a space" shortcuts that used to sit
# on ⌃←/→ are disabled (bin/native-mission-control), freeing them for the shell.
# Ghostty sends CSI 1;5 C/D for ctrl-arrows (xterm default).
bindkey '^[[1;5C' forward-word    # ⌃→  jump word right
bindkey '^[[1;5D' backward-word   # ⌃←  jump word left

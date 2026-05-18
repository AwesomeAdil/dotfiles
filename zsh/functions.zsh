# Make a directory and cd into it
mkcd() { mkdir -p "$1" && cd "$1"; }

# Ghostty per-session background tint via OSC 11.
# Empty arg → reset to configured default.
_ghostty_tint() {
  if [[ -n "$1" ]]; then
    printf '\033]11;%s\007' "$1"
  else
    printf '\033]111\007'
  fi
}

# Deterministic Macchiato-adjacent tint keyed by a string (role + project).
# Same key → same color, forever. Edit palette to taste.
_claude_tint_for() {
  local palette=("#1e2030" "#2d1d27" "#1d2e26" "#2e2a1d" "#241d2e" "#1d262e")
  local hash idx
  hash=$(printf '%s' "$1" | cksum | awk '{print $1}')
  idx=$(( hash % ${#palette[@]} + 1 ))   # zsh arrays are 1-indexed
  print -r -- "${palette[$idx]}"
}

# Claude Code profile switcher — each (role, project) gets its own tint so
# multiple `claude` windows in different dirs are visually distinct at a
# glance. `always` resets the tint even on Ctrl-C / crash.
claude() {
  _ghostty_tint "$(_claude_tint_for "personal:${PWD:t}")"
  { CLAUDE_CONFIG_DIR="$HOME/.claude-personal" command claude "$@" } always { _ghostty_tint }
}
claude-work() {
  _ghostty_tint "$(_claude_tint_for "work:${PWD:t}")"
  { CLAUDE_CONFIG_DIR="$HOME/.claude-work" command claude "$@" } always { _ghostty_tint }
}

# Enable named colors ($fg[red], etc.) for any scripts that need them
autoload -U colors && colors

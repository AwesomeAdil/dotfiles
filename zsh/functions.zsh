# Make a directory and cd into it
mkcd() { mkdir -p "$1" && cd "$1"; }

# Claude Code profile switcher
# personal = default config dir, work = ATDS/opentug config dir
claude() { CLAUDE_CONFIG_DIR="$HOME/.claude-personal" command claude "$@"; }
claude-work() { CLAUDE_CONFIG_DIR="$HOME/.claude-work" command claude "$@"; }

# Enable named colors ($fg[red], etc.) for any scripts that need them
autoload -U colors && colors

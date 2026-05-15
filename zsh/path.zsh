# Homebrew shellenv — sets up PATH for /opt/homebrew/{bin,sbin}, MANPATH, etc.
eval "$(/opt/homebrew/bin/brew shellenv)"

# Python 3.11 from brew
export PATH="/opt/homebrew/opt/python@3.11/bin:$PATH"

# User local bin
export PATH="$HOME/.local/bin:$PATH"

# Antigravity (only if installed)
[ -d "$HOME/.antigravity/antigravity/bin" ] && \
  export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# uv environment shim (only if installed)
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

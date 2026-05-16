# Random Pokémon ASCII on shell startup. Tweak knobs below.
# Disable: comment the source line in ~/.zshrc.
[[ -o interactive && -t 1 ]] || return                # only interactive TTYs
command -v pokemon-colorscripts >/dev/null || return  # silent if uninstalled

# Knobs
local _shiny=()
(( RANDOM < 512 )) && _shiny=(--shiny)                # ~1 in 64

pokemon-colorscripts --random --no-title "${_shiny[@]}" 2>/dev/null

# Next session — Pokémon colorscripts

Paste the block below into a fresh Claude session started from `~/dotfiles`
(run `dots && claude`). The `CLAUDE.md` in the repo will auto-load and give
Claude the rest of the context it needs.

---

I'm in my ~/dotfiles repo. CLAUDE.md should be auto-loaded.

I want to add pokemon-colorscripts to my terminal: https://gitlab.com/phoneybadger/pokemon-colorscripts

Pure fun — a random Pokémon ASCII shows when I open a new terminal.

Brainstorm first, then implement once I approve:
1. Install via brew if available, otherwise git clone (check both)
2. Where to wire it in — straight into zsh/prompt.zsh? a new zsh/welcome.zsh module? aliases?
3. Behavior options to consider: random every startup vs occasional, full ASCII vs small, generation filter (gen 1 only? all?), shiny ratio
4. Measure shell startup time before/after — must not feel laggy
5. After it's in and I like it, use the tag-look skill to snapshot

Document the choice in CHANGELOG.md and add a one-line note to CHEATSHEET.md
under "This repo" so future-me knows where to tweak it.

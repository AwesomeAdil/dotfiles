---
name: swap-theme
description: Use when the user wants to try or change the Ghostty terminal theme. Previews available themes and applies the chosen one to the repo's ghostty/config.
---

# Swapping the Ghostty theme

1. Show available themes:
   `ghostty +list-themes | less`
   (Ghostty ships with hundreds; the user can also point Ghostty Settings →
   Appearance → Theme and preview live.)
2. Once decided, edit `<repo>/ghostty/config`: change the `theme = X` line.
   IMPORTANT: theme names with spaces need quotes (e.g., `theme = "Catppuccin Mocha"`).
3. Tell the user to reload Ghostty: `⌘⇧,` (or quit/reopen).
4. If keeping multiple themes around for swapping, store them in
   `<repo>/ghostty/themes/` and reference by path (`theme = /path/to/theme`).
5. If the swap implies a deeper preference shift (dark → light, or warm →
   cool), suggest updating `CLAUDE.md` so future sessions know.
6. Commit the change with a clear message: `style(ghostty): swap to <theme>`.
7. If the user is happy with the result, suggest tagging the new look with
   the `tag-look` skill.

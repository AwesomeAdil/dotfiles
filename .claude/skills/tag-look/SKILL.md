---
name: tag-look
description: Use when the user is happy with current state and wants to snapshot it as a named look they can return to. Writes a CHANGELOG entry, commits any pending changes, and creates a git tag.
---

# Tagging a look

When the user wants to snapshot their current dotfiles state:

1. Ask the user for a short look name (kebab-case, e.g. `cozy-warm`).
2. Ask for a one-line description of what makes this look distinct.
3. Check for uncommitted changes: `git status`. If any, commit them first
   with a meaningful message before tagging — tags should sit on a clean
   tree.
4. Append an entry to `CHANGELOG.md` under today's date with:
   - the tag name (`look/<name>`)
   - the one-line description
   - bullet list of notable settings (theme, font, opacity, prompt style,
     wallpaper). Capture the wallpaper with `set-wallpaper --current`
     (record its basename + palette folder).
5. Commit the CHANGELOG update with message:
   `docs: changelog entry for look/<name>`
6. Create the tag: `git tag look/<name>`
7. Tell the user how to revert here later:
   `git checkout look/<name> -- . && ./install.sh`

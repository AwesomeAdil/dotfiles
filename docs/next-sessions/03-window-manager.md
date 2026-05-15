# Next session — Window manager (AeroSpace vs yabai)

Paste the block below into a fresh Claude session started from `~/dotfiles`
(run `dots && claude`). The `CLAUDE.md` in the repo will auto-load and give
Claude the rest of the context it needs.

This session involves a real decision about SIP (System Integrity Protection)
on macOS — read carefully before installing anything.

---

I'm in my ~/dotfiles repo. CLAUDE.md should be auto-loaded.

I want to replace Amethyst with a real tiling WM. My honest preference is Hyprland-style
visuals (animations, smooth transitions) — I know Hyprland is Linux-only.

The macOS options I know about:
- AeroSpace — i3-inspired, TOML config, NO animations (design choice for speed), no
  SIP changes needed (safer)
- yabai (vanilla) — powerful tiling, no animations by default, partial SIP disable
  needed for advanced features (spaces, focus events)
- yabai-with-animations forks (e.g. nstickney/yabai, FelixKratz/yabai) — animations
  added on top of yabai, still need SIP work

Brainstorm — don't install anything yet:
1. SIP partial disable — what does it actually mean for my Mac's security and what
   features unlock? What's the rollback path?
2. AeroSpace-first strategy: live with it for 2 weeks, see if I miss animations
   enough to take the SIP step later
3. yabai-with-animations honesty check: how mature are the animation forks? Are they
   maintained? Will I be fighting updates?
4. How does this pair with the status bar from the related project (sketchybar +
   yabai is a well-known combo; AeroSpace has its own bar integration)
5. Keybindings — i3-style (mod + h/j/k/l) or something else? skhd vs built-in?
6. Migrating off Amethyst safely — uninstall after the new WM is solid

Help me settle on a path and ONLY THEN move to a plan + implementation. This needs a
clear decision because rolling back a SIP change is annoying.

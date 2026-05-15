# Next session — Status bar (Spaceman vs sketchybar)

Paste the block below into a fresh Claude session started from `~/dotfiles`
(run `dots && claude`). The `CLAUDE.md` in the repo will auto-load and give
Claude the rest of the context it needs.

---

I'm in my ~/dotfiles repo. CLAUDE.md should be auto-loaded.

I want a custom macOS status bar. Two candidates on my radar:
- Spaceman (https://github.com/ruittenb/Spaceman) — ONLY shows current Space. Tiny scope.
- Sketchybar (already on BACKLOG.md as Stage 2) — full menu bar replacement.

I'm pretty sure the "really cool centered bar" I saw online was sketchybar, not Spaceman.
Spaceman is just a space indicator.

Important context: I tried sketchybar on an old Mac before and it tanked performance
because the community preset I used had heavy polling scripts running every second.
This time we go MINIMAL and use sketchybar's built-in events, not polling.

Brainstorm first, then plan, then implement:
1. What do I actually want shown? Spaces, battery, wifi, time, active app, music, weather, brew updates? Pick a tight list — start with 4 items max.
2. Spaceman vs sketchybar — if I really only care about Spaces, Spaceman might be enough.
   But if I want more, sketchybar is the right tool.
3. If sketchybar: minimal config, event-driven, NO polling scripts
4. Add an Activity Monitor check after install — must be near-0% CPU at idle
5. Catppuccin Mocha colors to match the terminal
6. Add to BACKLOG: keep Spaceman around as a fallback if sketchybar feels heavy

Tag a look/<name> after it's in and I'm happy.

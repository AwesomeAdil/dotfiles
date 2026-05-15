---
name: add-secret
description: Use when the user needs to add a new API key, token, or other credential to their shell environment. Routes secrets to the gitignored secrets.zsh, updates the .example, never commits the real value.
---

# Adding a secret safely

When the user wants to add a credential (API key, token, OAuth secret):

1. Confirm the variable name with the user (e.g. `FOO_API_KEY`).
2. Tell the user to add the real value to `~/.config/zsh/secrets.zsh`
   themselves, in their own terminal — do NOT have them paste the value into
   the Claude conversation. Suggested edit format:
   `export FOO_API_KEY="<actual-value>"`
3. Add a placeholder line to `<repo>/zsh/secrets.zsh.example`:
   `export FOO_API_KEY=""  # <one-line description, where to obtain it>`
4. Commit the example update.
5. Verify `~/.config/zsh/secrets.zsh` is matched by the repo's `.gitignore`
   (pattern: `**/secrets.zsh`).
6. Tell the user to run `reload` (= `source ~/.zshrc`).
7. Remind: if the secret was previously exposed (chat, screenshot, public
   repo, plaintext `.zshrc`), rotate it via the issuing service.

NEVER:
- Paste a real credential into the repo, README, or commit message
- Echo a real credential into a log or terminal screenshot
- Suggest committing `secrets.zsh` "just this once"

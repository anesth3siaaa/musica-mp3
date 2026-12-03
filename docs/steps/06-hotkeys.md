# Step 06 — Hotkeys

Options › hotkeys. Figma has no design for this tab ("im too lazy to do this
rn"), so it reuses the options language: 36px labels, a `#d9d9d9` pill per
shortcut, "reset all" in the `#595959` popup-button style.

- Click a pill, press the new keys; Esc cancels. A lone modifier waits for the
  rest of the combination.
- Keys already used by another action move to the new one, and a message says
  which action lost them.
- "reset" per changed row, "remove" to leave an action without a shortcut,
  "reset all" at the bottom.
- Saved in QSettings as `hotkeys/<id>` (only changed ones).
- Shortcuts are paused while a new key is being recorded.

| action | default |
|---|---|
| play / pause | Space |
| next song / previous song | Ctrl+→ / Ctrl+← |
| skip forward / back 5s | → / ← |
| volume up / down | Ctrl+↑ / Ctrl+↓ |
| mute | M |
| show / hide queue | Q |
| options | Ctrl+, |
| go back | Esc |

These work while the Musica window has focus. System-wide media keys belong to
the platform integration step (`platform/`).

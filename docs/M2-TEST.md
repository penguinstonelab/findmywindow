# FindMyWindow v0.1 — M2 Hands-On Test Checklist

Run this on the M2 before tagging `v0.1.0`.

## Quick checklist (6 checks)

1. **Install & permissions:** Build/install via `make install` (or the DMG), then grant **Accessibility** and **Screen Recording** in System Settings (reopen FindMyWindow if macOS asks after Screen Recording).
2. **Command-Tab across every window:** Open at least 2 apps, including 2 separate windows of the same app (e.g. 2 Safari or Finder windows). Hold **Command** and press **Tab**:
   - The floating switcher appears showing each window separately.
   - Pressing **Tab** steps forward; **Shift-Tab** (and Left/Right arrows) steps backward; **Escape** cancels without switching.
   - Releasing **Command** brings the highlighted window to the front.
3. **Live previews:** Each open window shows a live thumbnail of its contents (not a blank box).
4. **Minimized windows:** Minimize one window (yellow button or `Cmd+M`), then press **Command-Tab**:
   - The minimized window still appears in the switcher with a **Minimized** badge and its last captured preview (or the app icon if it was already minimized before FindMyWindow launched).
   - Selecting it and releasing **Command** un-minimizes it and brings it to the front.
5. **Menu-bar off switch:** Click the FindMyWindow menu-bar icon and uncheck **Take Over Command-Tab**. Press **Command-Tab** — macOS's built-in app switcher appears immediately. Turn it back on and confirm FindMyWindow takes over again.
6. **Quit restores macOS Command-Tab:** Click **Quit FindMyWindow** in the menu bar. Press **Command-Tab** — macOS's built-in app switcher works normally.

---

## Copy-paste prompt for an M2 agent

```text
Help me test FindMyWindow v0.1 on this M2 Mac.

1. Clone or pull `penguinstonelab/findmywindow` into `~/Projects/findmywindow` (on `main`).
2. Run `make test` and verify all 44 tests pass.
3. Run `make install` to build `FindMyWindow.app`, install it to `/Applications`, reset stale ad-hoc TCC permissions, and launch it.
4. Walk me through granting **Accessibility** and **Screen Recording** in System Settings (and restarting FindMyWindow once Screen Recording is enabled if macOS prompts).
5. Then walk me one by one through these 6 checks and record my pass/fail notes:
   - Command-Tab shows every window (including 2 windows of the same app); Shift-Tab goes back; Escape cancels; releasing Command switches to the selected window.
   - Live window previews appear on the cards.
   - A minimized window still appears (marked Minimized, with its last preview or app icon) and un-minimizes to the front when selected.
   - Unchecking "Take Over Command-Tab" in the menu bar immediately restores macOS's own Command-Tab switcher; re-checking turns FindMyWindow back on.
   - Quitting FindMyWindow from the menu bar immediately restores macOS's own Command-Tab switcher.
   - Optional: toggle "Launch at Login" to verify it registers cleanly.
6. Do NOT push a release tag or make the repo public — just report back whether all 6 checks passed or note anything that felt off.
```

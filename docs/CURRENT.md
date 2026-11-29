# FindMyWindow — current state (2026-11-29, v0.1.0)

**Status:** **v0.1.0 released & public** — https://github.com/penguinstonelab/findmywindow (MIT, Penguinstone-only git history).
**Release:** https://github.com/penguinstonelab/findmywindow/releases/tag/v0.1.0 (`FindMyWindow-0.1.0.dmg`, 881 KB / 902,126 bytes, universal Apple Silicon + Intel, CI run `46240973988`).

**Verified live on Pann's M2 (2026-11-29, `main@ad7a6ff`):**
- `make test`: 44/44 passed; `make install`: universal `FindMyWindow.app` + DMG built and launched cleanly.
- All 6 hands-on checks passed (Pann's words: *"looks like its running well"*):
  1. Command-Tab across every window (including 2 windows of the same app), Shift-Tab, Escape, release-Command switch — PASS.
  2. Live window previews — PASS.
  3. Minimized window marked "Minimized" and un-minimized to front on release — PASS.
  4. Menu-bar "Take Over Command-Tab" off/on immediately restores macOS switcher and re-enables FindMyWindow — PASS.
  5. Quit FindMyWindow immediately restores macOS Command-Tab — PASS.
  6. Launch at Login toggle — PASS.
- Follow-up polish included in `v0.1.0`: Screen Recording `+` hint in `README.md` and `SCShareableContent` registration probe in `Sources/main.swift`.

**Done (all v0.1 cards closed):**
- `LAB-66` (PR #1): Repo scaffold, universal Mac build/test scripts, icon & DMG background, PR/tag-only CI.
- `LAB-67` (PR #2): Command-Tab takeover (`CGEventTap`), unit-tested state machine, menu-bar off switch, guaranteed hand-back on toggle-off / quit / crash.
- `LAB-68` (PR #3): Window discovery across all apps including minimized windows, MRU ordering, raise + un-minimize activation.
- `LAB-69` (PR #4): ScreenCaptureKit live previews, minimized-window thumbnail cache (app icon fallback), translucent floating switcher overlay.
- `LAB-70` (PR #5 + PR #6): Plain-English README, M2 hands-on test checklist (`docs/M2-TEST.md`), M2 verification passed, and Screen Recording onboarding polish.
- `LAB-64` (umbrella): Closed upon `v0.1.0` release and public repo flip.

**Next:**
- `penguinstone.com/findmywindow` page (`LAB-73`, handled by site builder).
- Future (optional): Apple Developer ID signing + notarization.

**Handoff:** `docs/handoff/2026-11-29-findmywindow.md`.

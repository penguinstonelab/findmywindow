# FindMyWindow — current state (2026-11-29)

**Status:** v0.1 code complete and CI green (`penguinstonelab/findmywindow`, private); **waiting on Pann's M2 hands-on test** before any `v0.1.0` tag or publish decision.

**Done:**
- `LAB-66` (PR #1): Repo scaffold, universal Mac build/test scripts, icon & DMG background, PR/tag-only CI.
- `LAB-67` (PR #2): Command-Tab takeover (`CGEventTap`), unit-tested state machine, menu-bar off switch, guaranteed hand-back on toggle-off / quit / crash.
- `LAB-68` (PR #3): Window discovery across all apps including minimized windows, MRU ordering, raise + un-minimize activation.
- `LAB-69` (PR #4): ScreenCaptureKit live previews, minimized-window thumbnail cache (app icon fallback), translucent floating switcher overlay.
- Docs & test kit (`docs/M2-TEST.md`, `README.md`): plain-English README, 6-step M2 checklist, and copy-paste M2 agent prompt.

**Verified on `ssh air` (`~/build/findmywindow`) & GitHub Actions (`macos-15`):**
- `make test`: 44/44 passed.
- `make build`: zero compiler warnings, universal `FindMyWindow.app` + `FindMyWindow-0.1.0.dmg` (881 KB).

**Next (waiting on operator):**
- `LAB-70`: Pann's M2 hands-on test (`docs/M2-TEST.md`).
- Operator gates (never done without his go): rewrite 2 older `pannexternal` commits (`0316855`, `4bc0931`) before going public, `v0.1.0` release tag, making repo public, penguinstone.com card.

**Handoff:** `docs/handoff/2026-11-29-findmywindow.md`.

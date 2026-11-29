# Handoff: FindMyWindow v0.1 build (2026-11-29)

STATUS: COMPLETE

## Scope & Reserved Paths
- **Repo:** `https://github.com/penguinstonelab/findmywindow` (**PUBLIC**, MIT license, Penguinstone-only git history).
- **Release:** `https://github.com/penguinstonelab/findmywindow/releases/tag/v0.1.0` (`FindMyWindow-0.1.0.dmg`, 902,126 bytes / 881 KB, CI run `46240973988`).
- **Reserved paths:** everything inside `penguinstonelab/findmywindow`. No edits outside this repo.
- **Umbrella:** Linear `LAB-64` (project "FindMyWindow") — **Done**.
- **Build cards (v0.1 — all Done):**
  - `LAB-66`: Set up FindMyWindow repo, Mac build scripts, and CI — **Done** (PR #1)
  - `LAB-67`: Take over Command-Tab safely with a menu-bar off switch — **Done** (PR #2)
  - `LAB-68`: List every open and minimized window and bring the chosen one to front — **Done** (PR #3)
  - `LAB-69`: Show live window previews in a lightweight switcher overlay — **Done** (PR #4)
  - `LAB-70`: Write README, M2 hands-on test prompt, and verify v0.1 on the M2 — **Done** (PR #5, PR #6; all 6 M2 checks + 44/44 tests passed; Pann: *"looks like its running well"*)

## Verification Evidence
- **M2 hands-on test (2026-11-29, `main@ad7a6ff`, Pann):** 44/44 unit tests passed; `make install` built universal `FindMyWindow.app` (`0.1.0 (6)`) + DMG and launched cleanly; all 6 manual GUI checks passed (Command-Tab across multiple windows of the same app, Shift-Tab/Escape/Cmd-release, live previews, minimized window shown + un-minimized to front, menu-bar off switch restores native Cmd-Tab, Quit restores native Cmd-Tab, plus Launch at Login). Pann's words: *"looks like its running well"*.
- **Release CI (GitHub Actions `macos-15`, run `46240973988`):** `v0.1.0` passed in 45s and published `FindMyWindow-0.1.0.dmg` (902,126 bytes / 881 KB).
- **Air (`ssh air`, `~/build/findmywindow`, macOS 26.6.2, Swift 6.3.3, `MacOSX26.5.sdk`):** `make test` 44/44 passed; `make build` zero warnings. App was never installed or launched on the Air.
- **History & visibility:** Rewrote 2 early `pannexternal` commits to `Penguinstone <hello@penguinstone.com>` before going public; verified `git log --format='%an' origin/main | sort -u` = `Penguinstone` only; flipped repo public on Pann's go.

## Architecture & Build Facts (for penguinstone.com/findmywindow)
- Single-file Swift menu bar app (`Sources/main.swift`, 1,290 lines of Swift), 44 unit tests, Apple frameworks only (`AppKit`, `ApplicationServices`, `ScreenCaptureKit`, `ServiceManagement`), zero third-party dependencies, MIT license, universal binary (`arm64` + `x86_64`), 881 KB DMG.
- Build time (first commit to `v0.1.0` commit): 41 minutes (`01:18:42` to `01:59:28 -0600`).
- Technical snags fixed during build:
  1. Finder AppleScript DMG layout hung over headless SSH on the Air — skipped over SSH and bounded with a 25s timeout so CI/local runs still style the DMG cleanly.
  2. Air CLT shipped SDK 27.0 newer than Swift 6.3 — `scripts/sdk.sh` automatically falls back to `MacOSX26.5.sdk`.
  3. Swift 6 strict concurrency warning on `self` capture inside `ScreenCaptureKit` async thumbnail loop — resolved with an explicit weak reference capture before `MainActor.run`.
  4. macOS 15+ did not auto-register the app in Screen & System Audio Recording from `CGRequestScreenCaptureAccess()` alone — added a one-shot `SCShareableContent` registration probe plus a `+` button note in `README.md`.

# Handoff: FindMyWindow v0.1 build (2026-11-29)

STATUS: WAITING_ON_OPERATOR

## Scope & Reserved Paths
- **Repo:** `penguinstonelab/findmywindow` (private; renamed from EveryWindow by Pann on 2026-11-29).
- **Reserved paths:** everything inside `penguinstonelab/findmywindow`. No edits outside this repo.
- **Umbrella:** Linear `LAB-64` (project "FindMyWindow").
- **Build cards (v0.1):**
  - `LAB-66`: Set up FindMyWindow repo, Mac build scripts, and CI — **Done** (PR #1, CI green)
  - `LAB-67`: Take over Command-Tab safely with a menu-bar off switch — **Done** (PR #2, rebase-merged `ae8e1da`)
  - `LAB-68`: List every open and minimized window and bring the chosen one to front — **Done** (PR #3, rebase-merged `66afafd`)
  - `LAB-69`: Show live window previews in a lightweight switcher overlay — **Done** (PR #4, rebase-merged `3947836`)
  - `LAB-70`: Write README, M2 hands-on test prompt, and verify v0.1 on the M2 — **Done** (all 6 M2 checks + 44/44 tests passed; Pann: *"looks like its running well"*; Screen Recording `+` hint + `SCShareableContent` probe added in PR #6)

## Verification Evidence
- **M2 hands-on test (2026-11-29, `main@ad7a6ff`, Pann):** 44/44 unit tests passed; `make install` built universal `FindMyWindow.app` (`0.1.0 (6)`) + DMG and launched cleanly; all 6 manual GUI checks passed (Command-Tab across multiple windows of the same app, Shift-Tab/Escape/Cmd-release, live previews, minimized window shown + un-minimized to front, menu-bar off switch restores native Cmd-Tab, Quit restores native Cmd-Tab, plus Launch at Login). Pann's words: *"looks like its running well"*.
- **Air (`ssh air`, `~/build/findmywindow`, macOS 26.6.2, Swift 6.3.3, `MacOSX26.5.sdk`):** `make test` 44/44 passed; `make build` zero warnings, universal `FindMyWindow.app` + `FindMyWindow-0.1.0.dmg` (881 KB). App was never installed or launched on the Air.
- **GitHub Actions (`macos-15`):** PRs #1–#6 all passed `scripts/test.sh` and `scripts/build.sh`.

## Architecture
- Single-file Swift menu bar app (`Sources/main.swift`, ~980 lines) matching FindMyCursor's house style: Apple frameworks only (`AppKit`, `ApplicationServices`, `ScreenCaptureKit`, `ServiceManagement`), no third-party dependencies, MIT license, universal binary (`arm64` + `x86_64`), ad-hoc signing, styled drag-to-Applications DMG.
- Hands-on testing runs on Pann's M2 via `docs/M2-TEST.md` before any `v0.1.0` tag.
- CI (`.github/workflows/release.yml`) runs only on `pull_request` and `v*` tags to conserve private-repo macOS runner minutes.

## Operator Gates (untouched without his go)
- Making the repo public (note: rewrite the 2 older `pannexternal` commits `0316855` and `4bc0931` to `Penguinstone <hello@penguinstone.com>` before going public)
- Pushing any `v*` release tag (only after M2 hands-on test passes + his go)
- Adding a card to penguinstone.com
- Any spend or permission grants on his machines

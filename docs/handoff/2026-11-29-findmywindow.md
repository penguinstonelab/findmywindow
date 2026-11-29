# Handoff: FindMyWindow v0.1 build (2026-11-29)

STATUS: IN_PROGRESS

## Scope & Reserved Paths
- **Repo:** `penguinstonelab/findmywindow` (private; renamed from EveryWindow by Pann on 2026-11-29).
- **Reserved paths:** everything inside `penguinstonelab/findmywindow`. No edits outside this repo.
- **Umbrella:** Linear `LAB-64` (project "FindMyWindow").
- **Build cards (v0.1):**
  - `LAB-66`: Set up FindMyWindow repo, Mac build scripts, and CI (in progress)
  - `LAB-67`: Take over Command-Tab safely with a menu-bar off switch
  - `LAB-68`: List every open and minimized window and bring the chosen one to front
  - `LAB-69`: Show live window previews in a lightweight switcher overlay
  - `LAB-70`: Write README, M2 hands-on test prompt, and verify v0.1 on the M2

## Architecture
- Single-file Swift menu bar app (`Sources/main.swift`) matching FindMyCursor's house style: Apple frameworks only, no third-party dependencies, MIT license, universal binary (`arm64` + `x86_64`), ad-hoc signing, styled drag-to-Applications DMG.
- Builds and automated tests run over `ssh air` in `~/build/findmywindow` (never launching the app on the Air).
- Hands-on testing runs on Pann's M2 via a checklist and copy-paste M2 agent prompt before any `v0.1.0` tag.
- CI (`.github/workflows/release.yml`) runs only on `pull_request` and `v*` tags to conserve private-repo macOS runner minutes.

## Operator Gates (untouched without his go)
- Making the repo public (note: rewrite the 2 older `pannexternal` commits `0316855` and `4bc0931` to `Penguinstone <hello@penguinstone.com>` before going public)
- Pushing any `v*` release tag
- Adding a card to penguinstone.com
- Any spend or permission grants on his machines

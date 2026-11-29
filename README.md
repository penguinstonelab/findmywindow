# FindMyWindow

Command-Tab on macOS switches between **apps**, not **windows**, and skips minimized windows.
**FindMyWindow** gives you Windows-style Alt-Tab on your Mac: hold **Command**, press **Tab**, and step
through **every open window** — including minimized ones — with a live preview of each. Release Command
and that window comes to the front (un-minimized automatically if needed).

- Lives in the menu bar (stacked-windows icon), no Dock icon, no clutter.
- **Command-Tab** steps forward; **Command-Shift-Tab** (or arrow keys) steps back; **Escape** cancels; clicking any card switches right away.
- **Live previews** of every window; minimized windows show their last captured picture (or the app icon if minimized before FindMyWindow started).
- **Safe Command-Tab takeover:** turn **Take Over Command-Tab** off in the menu bar at any time, and macOS's built-in switcher comes right back. Quitting (or even a crash) always restores macOS's own Command-Tab immediately.
- One small universal app (Apple Silicon + Intel), Apple frameworks only, no third-party dependencies, macOS 13 Ventura or later (ScreenCaptureKit previews on macOS 14+).

## Install

1. Download [`FindMyWindow-0.1.0.dmg`](https://github.com/penguinstonelab/findmywindow/releases/tag/v0.1.0) from [Releases](https://github.com/penguinstonelab/findmywindow/releases).
2. Open it and drag **FindMyWindow** onto **Applications**.
3. Open **FindMyWindow** from Applications.

**"Apple could not verify…" warning:** this build is not notarized yet, so macOS shows **"FindMyWindow" Not Opened**.
Click **Done** (not **Move to Trash**), then open **System Settings → Privacy & Security**, scroll down and click
**Open Anyway** next to FindMyWindow, and confirm **Open Anyway** again. Or, in Terminal:

```bash
xattr -dr com.apple.quarantine /Applications/FindMyWindow.app
```

## Permissions

On first launch, macOS asks for two permissions — both stay 100% on your Mac (FindMyWindow has no network code at all):

1. **Accessibility** (`System Settings → Privacy & Security → Accessibility`): lets FindMyWindow catch Command-Tab, list windows, and bring a chosen (or minimized) window to the front.
2. **Screen Recording** (`System Settings → Privacy & Security → Screen & System Audio Recording`): lets FindMyWindow show live window previews. If FindMyWindow isn't listed yet, click **+** at the bottom of the list and pick **FindMyWindow** from Applications. macOS re-confirms this permission periodically by design.

The whole app is one Swift file: [`Sources/main.swift`](Sources/main.swift).

## Build from source

Needs a Mac with the Xcode Command Line Tools (`xcode-select --install`). No Xcode project.

```bash
make test      # state-machine, MRU, and preview-cache tests
make build     # build/FindMyWindow.app and build/FindMyWindow-<version>.dmg
make install   # build, copy to /Applications, reset ad-hoc permissions, launch
```

Releases: bump `VERSION`, then push a tag `vX.Y.Z`. GitHub Actions builds the DMG and attaches it to a release.

## License

MIT, see [LICENSE](LICENSE). A [Penguinstone](https://penguinstone.com) project.

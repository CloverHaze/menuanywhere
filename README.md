<div align="center">
  <img src="docs/assets/menuanywhere-icon.png" alt="MenuAnywhere app icon" width="112" height="112">

  <h1>MenuAnywhere</h1>
  <p><strong>The Mac menu bar, right where you click.</strong></p>
  <p>macOS 13+ · Apple Silicon and Intel · Swift and AppKit</p>
</div>

MenuAnywhere is a native macOS utility that puts the active app’s menus under your pointer. Browse a cascading menu with the mouse or arrow keys, type the first letters of a command to find it, and press Return to run it.

| Default gesture | Opens |
| :--- | :--- |
| **⌘** + right-click | Menus for the frontmost app |
| **⌘⇧** + right-click | Menus for running apps |

## Get started

With Xcode or the Xcode Command Line Tools installed, run this from the repository folder.

```sh
./scripts/run.sh
```

On first launch, click **Open Accessibility Settings** and enable **MenuAnywhere** under **System Settings → Privacy & Security → Accessibility**. This permission lets MenuAnywhere read menu titles and invoke the command you select. If the menu bar shows **Enable Input Monitoring…**, follow that prompt to enable the mouse trigger on your Mac.

Find **Preferences…** in the MenuAnywhere status menu. If you hide the status item, reopen the running app from Finder to get back to Preferences.

## Make it yours

- **Triggers.** Change the mouse modifier, turn off the mouse trigger, or record a separate global shortcut for each popup. If you choose Shift alone, use a hot key for the all-apps popup.
- **Menu contents.** Hide named menus and unavailable commands, show alternate commands when the app exposes them, and move the Apple menu to the top or bottom.
- **Appearance.** Use the system appearance or choose Light or Dark, set text from 10 to 30 pt, and show or hide shortcut glyphs.
- **Running apps.** Browse another app’s menus, or use its **Activate** command to switch to it.
- **Startup.** Start at login, hide the status item, adjust submenu loading, or restore defaults from Advanced.

Menu commands and availability come from each app’s Accessibility tree. Some apps expose fewer commands or alternates than appear in their own menu bar.

## Build and test

```sh
./scripts/build_app.sh
swift test
```

The build creates `dist/MenuAnywhere.app`, a universal binary signed ad hoc with hardened runtime. If your build environment blocks SwiftPM’s nested sandbox, set `MENUANYWHERE_SWIFTPM_DISABLE_SANDBOX=1` for the script and run `swift test --disable-sandbox`. macOS may ask you to renew Accessibility access after rebuilding.

The [desktop QA checklist](MANUAL_QA.md) covers permissions, live menus, dynamic commands, multiple displays, and fullscreen apps.

### Optional update feed

Supply `MENUANYWHERE_UPDATE_FEED` when building to enable version checks against a JSON feed such as `{"version":"1.1"}`. The Updates tab reports the available version and last check time.

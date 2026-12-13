# MenuAnywhere desktop QA

## Launch and permissions

- [ ] Build with `scripts/run.sh`. Verify the bundle opens and shows a menu bar icon without a Dock icon.
- [ ] Start without an Accessibility grant. Open System Settings from onboarding, grant access, and verify that onboarding closes and the warning icon clears.
- [ ] Revoke the grant while running. Verify the popup closes, triggers stop, and the warning action returns.
- [ ] If the mouse tap is unavailable, try the status menu’s Input Monitoring action. Verify the mouse trigger after granting access.

## Triggers and commands

- [ ] In Finder, Safari, TextEdit, and Terminal, use ⌘-right-click at the pointer. Confirm a plain right click still opens the app’s context menu.
- [ ] Release the modifier before releasing the right mouse button. Verify the underlying context menu stays closed.
- [ ] Use the pointer, arrow keys, first-letter navigation, Return, and Escape. Open Finder → View → Sort By and verify the checkmark follows the selection.
- [ ] Open both popup variants from the status menu and from two assigned hot keys. Trigger again while a popup is open to dismiss it.
- [ ] Use ⌘⇧-right-click. Verify regular apps appear in alphabetical order, the frontmost app is bold, and Apple and MenuAnywhere appear in the utility section with default settings.
- [ ] Open a background app’s submenu. Exercise **Activate**, then run a command in a background app and check that it comes forward. Run a Hide or Quit command and verify it stays hidden or terminated.
- [ ] Open a dynamic menu such as TextEdit’s Open Recent. Change the app state and reopen the submenu to confirm the rows refresh.

## Preferences

- [ ] Disable the mouse trigger and confirm hot keys still work. Try each modifier, including Shift by itself and the Shift extension for other modifiers.
- [ ] Record both hot keys. Try Escape, Delete, clear, a duplicate shortcut, and a reserved shortcut such as ⌘Space. Confirm triggers stay quiet during recording.
- [ ] Hide ` Apple , hELp`. Verify case-insensitive hiding. Reenable Apple and test both positions.
- [ ] Toggle disabled items. Check for leading, trailing, or doubled separators in the filtered menu.
- [ ] Toggle permanent alternate items in an app that exposes variants. Try an accessory app with and without a readable menu bar.
- [ ] Try text sizes 10, Default, and 30. Check row height, Apple icon, and bold titles. Test Light, Dark, and Default and toggle shortcut display.
- [ ] In Advanced, change submenu load delay, run the test popup, toggle launch at login, hide and restore the status item, and reset settings. Reopen the running app from Finder if its status item is hidden.
- [ ] In Updates, verify the installed version, manual check, last-checked time, and automatic-check setting. Build once with a test feed and verify success and failure states.

## Display and performance

- [ ] Trigger in all four screen corners and on a second display. Open cascading submenus toward each edge and confirm rows remain reachable.
- [ ] Try a fullscreen app and a separate Space. Confirm the popup appears without a Space switch or stealing the target app before reading its menu bar.
- [ ] Check the native menu and preferences in Light and Dark mode, on Retina and non-Retina displays.
- [ ] Measure pointer-to-popup latency for a typical first open and a repeat open. Verify an unresponsive app does not stall the utility.

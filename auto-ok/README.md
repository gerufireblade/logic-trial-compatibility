# Open Logic Pro + Auto OK

Use **Open Logic Pro** on the Desktop to start Logic with automatic dismissal
of its active-trial reminder. Neither component has a menu-bar icon, login
item, or permanent background watcher. Both exit after their startup work.
There is one actual Logic installation at `/Applications/Logic Pro.app`.

## How startup works

1. Open the separate `Open Logic Pro.app` shortcut.
2. If Logic is closed, the shortcut opens `~/Applications/Logic Auto OK.app`
   in the background, then opens `/Applications/Logic Pro.app` normally.
3. The shortcut exits once Logic has been opened.
4. Auto OK presses OK only on the exact English active-trial reminder and exits.
   It also exits on timeout or if Logic quits. If the project chooser appears
   without a reminder, it exits without clicking anything.
5. If Logic was already running, the shortcut only brings it forward and exits;
   it does not start the helper.

**Opening Logic directly or double-clicking a project bypasses this shortcut.**
In that case, click the trial reminder manually. Use the Desktop shortcut first
for the automatic flow, then open the desired project within Logic.

This setup uses persistent files and an OS-managed Accessibility grant; it
does not depend on a Terminal session or a process surviving a restart. An
actual reboot with this final separate-launcher setup has not yet been tested.

## Trial and permission behavior

Auto OK targets bundle identifier `com.apple.logic10`, traverses only alert
windows, requires the full English active-trial message with a positive day
count, and requires exactly one OK button. It ignores expired-trial notices,
save prompts, purchases and license dialogs. Trial expiration is unchanged.

Accessibility permission is required for `Logic Auto OK.app`. The OS grant is
broad even though the code uses it narrowly. The helper has no network code
and does not save project/dialog contents. If permission is missing, it shows
a setup window instead of clicking. Enable its entry, then click Done.

## Build and install

Requires Apple Silicon, macOS 13+, Python 3, Apple Swift and a macOS SDK:

```sh
zsh build.sh
```

The build produces both small apps, ad-hoc signs them, checks their signatures,
and runs eight reminder-matching checks. The Logic icon is copied from your
own installed app if present; no Apple app/icon binaries are stored here.
Review `main.swift` and `OpenLogic.swift` before running the apps.

- Put `build/Logic Auto OK.app` at `~/Applications/Logic Auto OK.app`.
- Put `build/Open Logic Pro.app` on the Desktop.
- Open the helper once to enable/verify Accessibility permission, if required.
- Remove any old Logic Auto OK entry from Open at Login. No LaunchAgent or
  login item is required by this version.
- Use the Desktop app for subsequent launches, including after logging in again.

After rebuilding the helper, macOS may retain a stale grant. Remove only its
Accessibility entry and re-add the exact installed helper, then enable it.
This may require native Touch ID/password approval. Do not modify the TCC database.

## Verified result

On 2026-12-06, with the original Logic startup configuration restored, the
separate launcher opened Logic 11.2.2 to Choose a Project without a manual
trial-dialog click. The app inventory then showed Logic running, with neither
Auto OK nor the launcher remaining active. Eight matching checks passed.
The installed launcher was subsequently moved from user Applications to Desktop;
it uses fixed targets for Logic and the helper and does not rely on its own path.

An earlier experiment changed Logic's own startup executable. It was rolled
back after launch problems; **do not install an internal startup wrapper or
change Logic's CFBundleExecutable**. The final separate launcher does neither.

## Disable or remove

Quit Logic normally when finished. Move the Desktop launcher and
`~/Applications/Logic Auto OK.app` to Trash and remove the helper's Accessibility
entry. Logic remains independently usable, with its normal manual reminder.

## Limits

The helper waits up to 10 seconds for Logic to appear and up to 120 seconds
for its reminder. It supports the exact English dialog. Changed wording or
macOS accessibility behavior can cause it to do nothing. If you bypass the
launcher, it does not start automatically. No trial extension, reset or
expired-trial bypass is implemented.

# Logic Auto OK

A small native Swift/AppKit menu-bar helper. It starts when you log in and
listens for Logic Pro launch/activation events. For up to two minutes after
each event, it checks every half-second for the exact active-trial reminder
and presses its OK button once. It does not launch Logic by itself.

It is separate from the BNNS compatibility repair. There is only one installed
Logic Pro app; this helper is approximately 145 KB, not another Logic copy.
You can continue opening Logic normally through its Dock icon or project files.

## Matching and permissions

The helper targets only bundle identifier `com.apple.logic10`, traverses only
alert/dialog windows, requires the full English active-trial message with a
positive day count, and requires exactly one button titled OK. It leaves
expired-trial notices, save prompts, purchase flows and license dialogs alone.
It never resets trial data, changes expiration or alters licensing checks.

It needs macOS Accessibility permission to inspect the dialog and press the
button. That OS permission is broad even though this implementation uses it
narrowly. The helper has no network code and saves no project or dialog content.
Its small menu-bar icon provides Permission and status and Quit commands.

## Build and install

Requirements: Apple Silicon, macOS 13 or later, Apple command-line developer
tools with Swift and a macOS SDK. From this directory:

```sh
zsh build.sh
```

The build creates `build/Logic Auto OK.app`, signs it locally and runs eight
matching checks, including rejection of zero-day, expired-trial, save and
license messages. Review `main.swift` before running the helper.

1. Copy the built app to `~/Applications/Logic Auto OK.app`.
2. Open it and enable **Logic Auto OK** under System Settings → Privacy &
   Security → Accessibility (called Device Control and Data Access on the
   tested Mac). Use the app's settings button to reach that page.
3. Its status should change to Ready. Click Done.
4. Add that exact app under System Settings → General → Login Items &
   Extensions → Open at Login.
5. Open Logic normally. The active-trial reminder should close automatically.

After rebuilding/replacing an ad-hoc signed helper, macOS may require refreshing
its Accessibility permission. Do not copy a second installed helper elsewhere.

## Verified behavior

On 2026-12-06, version 1.0.0 was installed at
`~/Applications/Logic Auto OK.app`, its Accessibility permission was enabled,
and the status read Ready. Logic 11.2.2 was launched from Applications and
reached Choose a Project without a manual click on the trial reminder. The
helper was then visibly confirmed in Open at Login. A full logout/login cycle
was not performed. The trial's expiration remains unchanged.

An initial LaunchAgent setup was replaced with the native Open at Login entry;
the unused LaunchAgent file was removed. No LaunchAgent is required.

## Disable or remove

1. Choose Quit from the helper's menu-bar icon.
2. Remove Logic Auto OK from Open at Login.
3. Turn off/remove its Accessibility entry.
4. Move `~/Applications/Logic Auto OK.app` to Trash if you no longer want it.

Logic itself will continue working, with the normal manual OK reminder.

## Limitations

Only the exact English message is supported. Changed wording, app identity or
macOS accessibility behavior can cause it to do nothing. The helper waits only
two minutes per launch/activation, then stops checking until another event.
It cannot operate after quitting the helper until it is opened again or the
next login starts it. No hidden purchase, license or expired-trial bypass is
implemented.

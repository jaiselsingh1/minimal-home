# Minimal Home

A quiet, text-only iPhone home screen: the date and time, a short list of app
names, and a to-do box that reads and writes one note in your Obsidian vault.
For personal use, installed from Xcode with a free Apple ID.

<img src="docs/screenshots/home-dark.png" width="260" alt="Dark home screen"> <img src="docs/screenshots/home-light.png" width="260" alt="Light home screen">

(Simulator, on the default wallpaper. With the wallpaper the app saves for you,
the page behind the widgets is one flat colour.)

## What you get

- **Home widget (large):** date, time, and up to six app names. Tap a name to
  open the app.
- **To-do widget (medium):** the first four unchecked items from your note.
  Tap a circle to tick it off (writes `- [x]` into the note). Tap **+** to add
  one. Tap the "To-do" label to open the note in Obsidian.
- **The app:** choose and order your apps, connect your vault, pick dark or
  light, save a matching wallpaper, and read the setup steps.

## Install on your iPhone

You need a Mac with Xcode, a cable, and an Apple ID. No paid developer account.

0. **If you got this from someone else:** download or clone it, then in
   Terminal, from the project folder, run `./setup.sh com.yourname.minimalhome`
   (any name of your own in that shape). Apple needs every app to have its own
   identifier, and the one in here belongs to the author.
1. Open `MinimalHome.xcodeproj` in Xcode.
2. Xcode > Settings > Accounts: add your Apple ID if it is not there.
3. Click the blue **MinimalHome** project at the top of the left sidebar. For
   the **MinimalHome** target, open **Signing & Capabilities** and set
   **Team** to your name "(Personal Team)". Do the same for the
   **MinimalHomeWidgets** target.
4. On the phone: Settings > Privacy & Security > **Developer Mode** > on (the
   phone restarts). Plug it in and tap **Trust**.
5. In Xcode's top bar choose your iPhone as the destination and press **Run**.
6. First launch only: on the phone, Settings > General > VPN & Device
   Management > your Apple ID > **Trust**. Then open Minimal Home.

### Then, in the app

1. **Apps:** add the apps you want, drag to order. The first six show.
2. **To-do:** tap **Choose vault folder** and pick your vault's folder. With
   Obsidian Sync that is On My iPhone > Obsidian > *vault name* (pick the
   vault itself, not the Obsidian folder above it). The note defaults to `To-do.md` and is created if missing.
3. **Appearance:** pick a theme and save the matching wallpaper, then set it
   as your Home Screen wallpaper in Settings.
4. **Setting up your home screen** walks through adding the two widgets and
   hiding everything else.

## Every seven days

A free Apple ID signs apps for seven days. When the app stops opening, plug
the phone in and press **Run** in Xcode again. Your apps, vault connection and
widgets stay as they are.

To skip opening Xcode, `renew.sh` rebuilds and reinstalls the app from the
command line. Create a file named `.renew.env` next to it with your team ID
(Xcode › Settings › Accounts) and your phone's ID (`xcrun devicectl list devices`):

```
TEAM_ID=XXXXXXXXXX
DEVICE_ID=00000000-0000000000000000
```

Then run `./renew.sh` with the phone unlocked and plugged in or nearby. You can
have your Mac run it daily with `launchd` or `cron` so the signing renews on
its own.

## Adding an app that is not in the list

Apps > Add app > **Another app**. Give it a name and a link:

- An app's own link, such as `spotify://` or `obsidian://`.
- Or a Shortcut: make a shortcut in the Shortcuts app that opens the app, then
  use `shortcuts://run-shortcut?name=Your%20Shortcut%20Name`. This works for
  any app, including ones with no link of their own.

iOS does not let an app see what else is installed, which is why the list is
chosen by hand.

## If something does not work

- **Tapping an app name does nothing.** In Apps, tap the name to check its
  link opens. If it does, choose "Through Minimal Home" under *When you tap an
  app name on the widget*: it always works but shows this app for a moment.
- **Ticking a to-do does not stick.** Open Minimal Home once; queued ticks are
  written to the note then. If the To-do screen says the vault needs
  reconnecting, choose the folder again.
- **Widgets say to open the app, or show nothing you set up.** The app and its
  widgets share data through an "App Group". If Xcode reported a signing error
  about App Groups, that is the cause; see the note under Limits.
- **Widgets look greyer than the wallpaper.** Recent iOS versions add a sheen
  to widget backgrounds. Long-press the home screen > Edit > Customize and try
  **Clear**, and choose **Large** icons to hide the labels under widgets.
- **The to-do box is a little behind.** It updates at once when you tick, add,
  or open the app, and otherwise only now and then (iOS decides how often).
- **A to-do from another device is missing, or a tick has not reached your
  other devices.** Obsidian Sync on iPhone only runs while Obsidian is open.
  Open Obsidian for a moment and it catches up in both directions.

## Limits

- iOS does not allow replacing the home screen, transparent widgets, or typing
  inside a widget. This is two widgets on an otherwise empty page.
- Only top-level `- [ ]` items are shown; indented sub-items stay in the note
  untouched.
- Ticking or adding rewrites the note file, which can reset its "created"
  date. Sorting by modified date is unaffected.
- Checked so far only in the iOS simulator. Not yet confirmed on a real phone
  with a free Apple ID: shared data between app and widgets (App Groups),
  writing to a real Obsidian vault folder, and opening apps straight from the
  widget.

## Credits

The colours are [Flexoki](https://stephango.com/flexoki) by Steph Ango (MIT
licence). The plain, text-first look is inspired by his site.

## Licence

MIT. See [LICENSE](LICENSE).

## For changing the code

- `Shared/` is compiled into both the app and the widgets; `App/` and
  `Widgets/` are the two targets; `Tests/` holds the unit tests.
- The Xcode project is generated from `project.yml` with
  [XcodeGen](https://github.com/yonaskolb/XcodeGen). After `xcodegen generate`
  you have to pick the signing team again.
- Tests: `xcodebuild test -project MinimalHome.xcodeproj -scheme MinimalHome -destination 'platform=iOS Simulator,name=iPhone 17'`

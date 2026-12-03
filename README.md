# retroCombs winnerPicker

<p align="center">
  <img src="Resources/AppIcon-1024.png" width="160" alt="retroCombs winnerPicker icon">
</p>

A native macOS app that picks one winner from a typed or pasted list of names. Built for livestreams and giveaways: large type, a five-second shuffle with drumroll, then a fanfare page with confetti.

## Requirements

- macOS 14 or later
- Xcode Command Line Tools (`xcode-select --install`), which provide `swift`, or a Swift toolchain on `PATH`
- `zsh`, `codesign`, and `ditto`, which ship with macOS

## Build and install

Launch the copy in `/Applications` or `~/Applications`. This checkout is only the source tree. `dist/` and `.build/` are gitignored build output, and on a Google Drive / Insync folder a later sync can clear the executable bit on `Contents/MacOS/WinnerPicker`. Launchd then reports `Launchd job spawn failed` / `permission denied`.

After the repo is on the Mac, one command builds a release app, sets the executable bit, ad-hoc signs the finished bundle, and installs it. `/Applications` is used when that folder is writable; otherwise the script creates `~/Applications` and installs there.

From the repo directory:

```zsh
zsh Scripts/build-app.sh --install
```

The script locates the checkout from its own path, so a full path works from any directory:

```zsh
zsh /path/to/winnerPicker/Scripts/build-app.sh --install
```

Calling it through `zsh` matters: the scripts are `100755` in git, but a sync can leave them `100644`, and `zsh` does not need the executable bit.

The installed app is the binary, icon, and sounds inside the bundle. It does not read this checkout. Quit retroCombs winnerPicker before installing again so the copy already in Applications can be replaced.

To build without installing, omit the flag. The bundle is written to `dist/retroCombs winnerPicker.app`. The script exits with an error if `codesign --verify --deep --strict` fails.

```zsh
zsh Scripts/build-app.sh
```

`swift run` still builds from source for a quick check. That binary is under `.build/` inside the checkout, so prefer the installed app when this folder is synced.

The signature is ad-hoc (no Developer ID). The first launch can still trip Gatekeeper. Right-click the app in Applications, choose **Open**, then confirm.

### Moving the app to another Mac

Pack a zip with `ditto` or Finder's **Compress**. Both keep the executable bit and the signature. Expand that zip on the other Mac.

```zsh
ditto -c -k --keepParent "/Applications/retroCombs winnerPicker.app" winnerPicker.zip
```

```zsh
ditto -x -k winnerPicker.zip /Applications
```

If `/Applications` is not writable, expand into `~/Applications` instead.

### Synced git checkouts

After an Insync sync, `git status` may show `mode change 100755 => 100644` on `Scripts/` even though the file contents are unchanged. This clone can ignore mode-only differences:

```zsh
git config core.fileMode false
```

That setting stays on this machine. Keep running the build as `zsh Scripts/build-app.sh`.

## How to use it

1. Optionally type a prize. It is saved with the list and written into the draw log.
2. Paste Discord sign-up names into the text box. Commas and new lines both work. Leading `@`, emoji, decorative symbols, and blank lines are stripped. Letters, digits, accented letters, and handle characters such as `_ . - '` stay. The line under the box says what was cleaned, with a few before → after examples. **Tidy names** rewrites the box to that cleaned list.
3. Duplicates are flagged after cleaning. `Ada Lovelace` and `ada lovelace` are the same person. The wheel uses the first spelling only. **Remove duplicates** drops the extras.
4. Click **Winner**, or press Return.
5. Watch a five-second shuffle while a drumroll plays. That pause is long enough for color commentary.
6. The fanfare page reveals the winner with confetti and a brass sting.
7. **Pick Again** logs that winner as a no-show and draws someone else. **New Drawing** goes back to the list. **Save Log** writes a Markdown fairness record.

The entry list and prize are still there the next time the app opens. **Clear saved list** forgets them. A finished draw log stays available to save until the next giveaway starts.

Empty entries and a trailing comma are ignored.

### Example

```text
Ada Lovelace, Grace Hopper, Alan Turing, Katherine Johnson, Margaret Hamilton
```

## What a draw does

1. Splits the list on commas and newlines, then cleans each name and drops duplicate people
2. Shuffles the remaining names
3. Cycles through the shuffled names for five seconds, starting fast and slowing down
4. Pauses on **AND THE WINNER IS**
5. Reveals one winner, plays the fanfare, and starts confetti
6. **Save Log** offers `~/Documents/winnerPicker Logs/` (created if needed) and writes the date, prize, winner, no-shows, and entrant count

## Project layout

```text
Package.swift                 Swift package manifest
Sources/WinnerPickerCore/     Name cleaning, session store, and draw log
Sources/WinnerPicker/         SwiftUI app source
Tests/WinnerPickerCoreTests/  Parsing, duplicate, session, and log tests
Resources/                    App icon, Info.plist, drumroll, and fanfare audio
Scripts/build-app.sh          Release build, ad-hoc sign, and install
Scripts/generate_sounds.py    Regenerates the bundled WAV files
```

Name cleaning and the draw log do not import SwiftUI. On a Mac, `swift test` runs those checks with Swift Testing, which ships in the Command Line Tools and does not need XCTest or the Xcode app. The app still installs with `zsh Scripts/build-app.sh --install`. That script builds only the `WinnerPicker` target.

To rebuild the drumroll and fanfare sounds:

```zsh
python3 Scripts/generate_sounds.py
zsh Scripts/build-app.sh --install
```

## License

MIT License — see [LICENSE](LICENSE).

# Blindfold

An accessibility mod for **Balatro** that provides screen reader support for
blind players. 

For discussion of Blindfold, as well as my other modding projects, I have a
[Discord](https://discord.gg/Dz8u2Pr9py).

If you would like to support my modding work, I also have a
[Patreon](https://www.patreon.com/bradjrenshaw).

## Features

- Screenreader output for all game screens and events
- Full keyboard and controller support, all rebindable
- Play-by-play scoring announcements, with per-announcement toggles
- Status hotkeys for the numbers you need mid-hand (hands, discards, score,
  money, joker slots)
- Review buffers for re-reading detail at your own pace
- Translations for all of Balatro's languages

## Installation

The Blindfold Installer is [Loadstone](https://github.com/bradjrenshaw/loadstone)
set up for Blindfold alone. It installs the mod and the Lovely Injector mod
loader it needs, updates both, changes Blindfold's settings, and launches the
game.

### Windows
1. Download `BlindfoldInstaller.exe` from the
   [latest release](https://github.com/bradjrenshaw/Blindfold/releases/latest).
2. Run it. It finds your Steam install of Balatro automatically (use
   Browse... if you keep the game somewhere unusual): press **Install**.

   Windows SmartScreen may warn about an unrecognized app the first time:
   choose "More info", then "Run anyway".
3. Press **Launch game**, or launch Balatro through Steam as usual. You should
   hear **"Blindfold loaded."**

### macOS
1. Download `BlindfoldInstaller.dmg` from the
   [latest release](https://github.com/bradjrenshaw/Blindfold/releases/latest)
   and open it. It holds **Blindfold Installer** and a shortcut to your
   **Applications** folder.
2. Copy Blindfold Installer into Applications: drag it onto the shortcut, or
   select it, press Command-C, open Applications, and press Command-V. Then
   eject the disk image. (Run from Applications, the installer can also
   update itself.)
3. Open Blindfold Installer from Applications. The first time, macOS asks
   whether to open an app downloaded from the internet: choose **Open**. The
   installer is signed and notarized by Apple, so there is nothing to allow
   in System Settings.
4. It finds your Steam install of Balatro automatically: press **Install**.
5. When a first install finishes, the installer asks whether to copy Balatro's
   Steam launch option to the clipboard. Choose **Yes**. The installer writes
   that line for you, with the right path for your Mac: there is nothing to
   work out or type yourself.
6. Give the line to Steam, once: in Steam, right-click **Balatro**, choose
   **Properties**, and paste it into **Launch Options** on the General page.
   Steam on macOS doesn't load mods by itself, and this is what makes it
   load Blindfold whenever you start the game from Steam.
7. Make sure Steam is running, then press **Launch game** in the installer,
   or start Balatro from Steam. You should hear **"Blindfold loaded."**

If you answered No, or need the line again later, press **Copy Steam launch
options** on the installer's Blindfold page. Until the launch option is set,
starting Balatro from Steam runs it without Blindfold, but the installer's
**Launch game** button still starts it with Blindfold loaded (achievements
work; the Steam overlay does not).

**Updating:** open the installer again. It tells you when a newer version is
out, and the Install button becomes **Update**. The version picker also
offers the development build: the very latest work-in-progress code from
this repository.

**Coming from the old installer?** Earlier releases shipped a different
Blindfold Installer. The new one recognizes a copy of Blindfold the old one
installed and takes it over; your settings are kept. You can delete the old
installer.

### Manual installation

Prefer to place files yourself? Each release also ships `Blindfold.zip`
(this README is included in it):

1. **Copy Injector Files**:
   * **Windows**: Copy `version.dll` from the zip into Balatro's game folder, next to `Balatro.exe` (Steam: right-click Balatro → Manage → Browse local files).
   * **macOS**: Copy `liblovely.dylib`, `run_lovely_macos.sh` and `steam_lovely_macos.sh` from the zip into Balatro's game folder, next to `Balatro.app`, and make the two `.sh` files executable (`chmod +x *.sh`).
   This is the [Lovely Injector](https://github.com/ethangreen-dev/lovely-injector) mod loader — skip it if you already run other Lovely mods.
2. **Copy Mod Payload**:
   * **Windows**: Copy the zip's `Blindfold` folder (excluding `lib/libloadstar.dylib` which is Mac-only) into `%APPDATA%\Balatro\Mods`, so it ends up at `%APPDATA%\Balatro\Mods\Blindfold` (create `Mods` if it doesn't exist yet).
   * **macOS**: Copy the zip's `Blindfold` folder (excluding `lib/loadstar.dll` and `lib/prism.dll`, which are Windows-only) into `~/Library/Application Support/Balatro/Mods`, so it ends up at `~/Library/Application Support/Balatro/Mods/Blindfold` (create `Mods` if it doesn't exist yet).
3. Launch Balatro through Steam. On macOS, set the Steam launch options
   first, as described in the next section; without them the game starts
   unmodded.

#### Manual installation on macOS: Steam launch options

This section is only for a manual install. The installer does all of it for
you and hands you the finished line to paste.

Lovely injects itself with `DYLD_INSERT_LIBRARIES`, which Steam does not set
on its own, so a stock Steam launch loads Balatro without any mods. Point
Steam at the `steam_lovely_macos.sh` script you copied into the game folder:

1. Steam → right-click **Balatro** → **Properties** → **General**.
2. Set **Launch Options** to the full path of that script followed by
   `%command%`, keeping the quotes (the path contains spaces) and writing the
   path out literally rather than using `~` or `$HOME`:

   ```
   "/Users/YOURNAME/Library/Application Support/Steam/steamapps/common/Balatro/steam_lovely_macos.sh" %command%
   ```
3. Launch from Steam as usual.

Do **not** put `DYLD_INSERT_LIBRARIES=... %command%` in Launch Options
directly. Steam does not parse that string with a shell, so it tries to run a
program by that literal name and fails with *"Failed to start process for
this game : OS Error 260"*.

#### Manual installation on macOS: unblocking the bundled libraries

If you download these files with a browser, macOS quarantines them and refuses
to load them. Both failures are quiet, so they are easy to misdiagnose:

* A quarantined `liblovely.dylib` means the mod never loads at all.
* A quarantined `lib/libloadstar.dylib` means the mod loads and writes to
  `blindfold.log` but never speaks. The log records the reason:
  `Loadstar NOT loaded ... library load disallowed by system policy`.

Clear it either way:

* **System Settings** — open Privacy & Security and go to the Security
  section. After a blocked load attempt there is a message naming the blocked
  library with an **Allow Anyway** button. Expect to do this once per library,
  relaunching the game in between.
* **Terminal** — remove the flag directly:

  ```
  xattr -d com.apple.quarantine "<game folder>/liblovely.dylib"
  xattr -d com.apple.quarantine "$HOME/Library/Application Support/Balatro/Mods/Blindfold/lib/libloadstar.dylib"
  ```

Installing through the installer avoids this entirely — files it extracts
itself are not quarantined.

To update manually, delete the `Blindfold` folder under `Mods` and copy in the new zip's folder — settings live outside it and survive. To uninstall manually, delete the `Blindfold` folder under `Mods` and the injector files.

**Uninstalling:** the installer's Uninstall button removes the mod and
offers to also remove Blindfold's settings. It leaves the Lovely Injector in
place, since other mods may use it. Your game saves are never touched.

## Getting started

Start Balatro through Steam and wait for "Blindfold loaded." From there:

- **Arrow keys** (or d-pad / left stick) move between controls; each speaks
  as you land on it. Screens are laid out as rows: up/down switches rows,
  left/right moves within one.
- **Enter** (or A) activates the focused control.
- The **play screen** reads top to bottom: your jokers and consumables, the
  blind, played cards, your hand, then the action buttons. Select cards in
  your hand with Enter (controller A), then press **X to play** or **C to
  discard** (controller X / Y).
- **Space** (controller LT + A) picks up the focused card so you can
  reorder: move to where it should go and press it again to place ("place
  between X and Y" tells you where a drop lands). Works on jokers,
  consumables, and hand cards — hands score left to right.
- **S sells / U uses** the focused joker or consumable (controller LB / RB).
- **Status chords** answer the common questions instantly: hands left
  (Ctrl+X, controller LT+X), discards left (Ctrl+C, LT+Y), score and goal
  (Ctrl+S, LT+B), money (Ctrl+M, RT+X), joker slots (Ctrl+J, RT+Y). On
  macOS these use Command instead of Ctrl (Command+X, and so on).
- **Ctrl+arrows** (Command+arrows on macOS; controller right stick) open
  the review buffers: Left/Right switch buffers (game status, everything on
  screen, card detail), Up/Down step through their lines — for re-reading
  anything at your own pace. The Screen buffer reads all the text and
  controls the game is drawing, top to bottom, so even a screen or mod panel
  Blindfold doesn't know is readable.
- Controls a mod adds to the play, shop, blind select, pack or cash-out
  screens appear in an **Other controls** row at the bottom of the screen.
- Announcement toggles, speech options, and rebinding all live in
  **Options → Blindfold**.

## Controls

Everything is rebindable in Options → Blindfold → Keybindings.

**On macOS, the Ctrl combinations use Command instead** (Command + arrows,
Command + X, and so on): macOS reserves Ctrl + arrows for Mission Control and
switching Spaces. Blindfold also takes Command + M back from the game's
Minimize menu item, so it reads money.

| Action | Keyboard (Windows) | Keyboard (macOS) | Controller |
| --- | --- | --- | --- |
| Move (sliders and tab strips adjust with left/right) | Arrow keys | Arrow keys | D-pad or left stick |
| Jump to the start / end of the current row | Home / End | Fn + Left / Fn + Right | — |
| Select a card / activate a button (on a joker or consumable: pick up / place) | Enter | Return | A |
| Pick up / place (reorder jokers, consumables, or hand cards) | Space | Space | LT + A |
| Play hand | X | X | X |
| Discard | C | C | Y |
| Sell the focused joker or consumable | S | S | LB |
| Use the focused consumable | U | U | RB |
| Previous / next tab (menus) | `[` / `]` | `[` / `]` | left/right on the tab strip |
| View deck | D | D | RT + RB |
| Run info | Tab | Tab | Back, or LT + LB |
| Back / deselect all | Backspace or Shift | Delete or Shift | B |
| Pause / game menu | Escape (left native) | Escape (left native) | Start |
| Review buffers (switch buffer / browse its lines) | Ctrl + Left/Right, Ctrl + Up/Down | Command + Left/Right, Command + Up/Down | Right stick |
| Read hands remaining | Ctrl + X | Command + X | LT + X |
| Read discards remaining | Ctrl + C | Command + C | LT + Y |
| Read score and goal (e.g. "3000 of 80000") | Ctrl + S | Command + S | LT + B |
| Read money | Ctrl + M | Command + M | RT + X |
| Read joker slots (e.g. "3 of 5 jokers") | Ctrl + J | Command + J | RT + Y |
| Debug: dump the current screen's controls to the log | F8 | Fn + F8 | — |

## Using Blindfold with other mods

Blindfold works with or without
[Steamodded](https://github.com/Steamodded/smods), the mod loader most
Balatro mods are built on. You don't need Steamodded to use Blindfold, and
you can add or remove it at any time: Blindfold only needs the Lovely
Injector, which its installer sets up.

With Steamodded installed, Blindfold reads the screens it adds or replaces:
its New Run screen, booster packs, the collection pages, and the Mods menu,
where every mod is a row with its name, version and authors, its enable
checkbox and its config button. Blindfold appears in that list too, and its
config button opens Blindfold's settings.

### Supported mods

These have been tested with Blindfold:

* [Steamodded](https://github.com/Steamodded/smods)
* Cryptid, including its intro tutorial
* Paperback
* Card Sleeves
* JokerDisplay: its readouts are read right after a joker's name
* Talisman and Amulet: very large numbers are read the way the game shows
  them

Mods that aren't on this list usually work as well. New cards, jokers,
booster packs, editions and stickers are read from the game's own
descriptions, whichever mod added them. For anything Blindfold doesn't
recognize there are two fallbacks: the play, shop, blind select, pack and
cash-out screens end with an **Other controls** row holding the buttons other
mods add, and the **Screen** review buffer reads everything on screen as
text.

If a mod doesn't read properly, please open an issue naming the mod. Mod
authors can make their own screens read well: see **For mod authors** below.

## Languages

The mod follows the game's language setting and ships translations for all
of Balatro's languages (German, French, Spanish, Italian, Portuguese,
Dutch, Polish, Russian, Japanese, Korean, Chinese, Indonesian). These are machine translations, so please let me know if anything is incorrect.

## For mod authors

Most mods work with Blindfold as they are. To label icon-only controls, mark
decoration, or have extra card information read, see
[docs/mod-api.md](src/docs/mod-api.md): hints in your UI definitions need no
dependency, and a small runtime API (`Blindfold.say`, `announce`,
`card_info`, `add_buffer`) is there when Blindfold is installed.

## Credits
I would like to thank Rashad Naqeeb for inspiring this project (you knew what you were doing when you put the idea in my head.) I would like to thank Rashad Naqeeb, Aaron Ramirez, and Austin Hicks for early testing.

Huge thanks as always to all of my Patreon supporters

* Ahmad Abukhdair
* alex19EP
* Chris Shaw
* Garrett Burgess
* Haru
* JohnDoe
* Minionslayer
* Nancy Feldman
* rashad naqeeb
* Todd Shaughnessy
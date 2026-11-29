# Testing a project GOB in the user's JK play installs, through Gobinator

Written 2026-11-29 for JK Workbench (mail-9d0f, its item jkw-8ojb): how to launch a project's episode or mod into the
user's retail and vanilla Jedi Knight installs with Gobinator 1.1, and take it out again. Each point says where it
comes from: **the user** (their word, also in docs/DECISIONS.md), **measured** (on this machine, 2026-11-29 unless
dated), or **code** (read from Gobinator's source, `src/`).

## Which install is which tier

| Tier | Play folder | What it is |
|---|---|---|
| vanilla (generation 2's default) | `H:\Installed Programs\jk` | The community package. **The user:** this is the JK with the limit removers. |
| retail | `H:\GOGLibrary\Star Wars Jedi Knight - Dark Forces 2` | GOG's unpatched `JK.EXE`. **The user:** retail has a bug that stops it running with 3D acceleration on. The fix comes bundled with the community package's other improvements. So test on retail only when a project truly needs it, and then in software mode. |

- **Never** run or write in the folders whose names end in "Vanilla" (`H:\Installed Programs\jk Vanilla`, the GOG
  Vanilla folder). They are the clean references. Leave the Steam folders alone too: Steam's DRM hands every start
  to the install Steam registered (docs/INSTALLS.md).
- **What the community package is (measured).** Its `JK.EXE` is a rebuilt executable: version resource
  "2008-04-30", 1,393,408 bytes, against GOG's 1,388,032. It loads `JK.dll` (2008-04-22), which the GOG `JK.EXE`
  does not name. `JK.dll` exports `InitNewCogVerbs`, `InitNewCogMessages` and `OnCogFrame`. Its strings hold 119
  names shaped like COG verbs, such as `getthingattachsurface`, `setcamerafov`, `setthingmesh`, `setthingsector`,
  `setthingrespawn` and `getthingairdrag`, and **none of the 119 is in GOG's retail `JK.EXE`**. The same search does
  find retail's own verbs there (`getthingpos`, `playsoundthing`, `getsithmode`). Nothing in `JK.dll`'s strings names
  a limit. So which file lifts the thing and adjoin limits, and to what numbers, is still unknown (tiers.md's open
  question stands).
  - **This matters for the tier checker.** A vanilla-tier project could call one of those verbs, pass in the user's
    JK, and do nothing in any other JK. Unless the user rules otherwise, treat them as not part of vanilla.
  - Identity, for a later check that it has not changed: `JK.EXE` sha256
    `29707EC5CD5A4C249B405B0FF794A6F038258BE7960A1C43AB1533CA6C4D9C24`, `JK.dll` sha256
    `903D490183DCB1D3CE826C4FA9D551A087052189C25385B7708F774B9FDF275D`. The Vanilla copy holds the same two files.
- **Mysteries of the Sith:** Gobinator does not handle it (`.goo` episodes; an idea in our icebox). There is no
  Gobinator route into the MotS installs yet.

## The go

**The user (2026-11-29):** a JK Workbench agent asks for a go **once per test session**, for example "run the
ready-now list on vanilla". It then launches each build in turn and cleans up after each. Every launch opens a game
window, and the user plays it: retail-style JK opens at its menu, never in the level (no autostart, and no
intro-skip switch exists; docs/DECISIONS.md, 2026-10-30).

**Neither play folder has had a Gobinator run yet** (both are tested only on copies: GOG's in software mode, the
community one not at all). So the first launch in each is itself a test. Read its log closely.

## Which Gobinator, and where

Use the **released 1.1**, not our build folder and not the user's own copy in `H:\Installed Programs\JK Remastered`
(that one is theirs, and the `.gob` association runs it). One copy per tier, in a folder of the workbench's own, kept
out of git:

- Download: https://github.com/smsithlord/gobinator/releases/tag/v1.1, asset `gobinator-1.1.zip`, sha256
  `FBA88D38AA2CAEEC491A34A9321A297E47A53F4A9779D2FEF9B7AD7ECC5F5F9E`. Inside it, `gobinator.exe` has sha256
  `7A2F142C764C9763EA4AAC2FEB759F3A7244266089CA27FDBF2A651B8DF70D3A`.
- Use only `gobinator.exe` from the zip, plus a `gobinator.ini` of your own beside it, one per tier:

```
# <workbench>\play\vanilla\gobinator.ini
JK_FOLDER = H:\Installed Programs\jk
MOD_FOLDER = wbtest

# <workbench>\play\retail\gobinator.ini
JK_FOLDER = H:\GOGLibrary\Star Wars Jedi Knight - Dark Forces 2
MOD_FOLDER = wbtest
```

- Start it by its full path, with the GOB's full path as its one argument. Never go through the `.gob` association,
  and don't add the copy to Windows' Open with: Windows knows Open with programs by file name, and the user's
  association is for their own `gobinator.exe`.
- Set `GOBINATOR_NO_MESSAGES=1` in the environment for an agent's runs. A failure then goes only to `gobinator.log`,
  beside your `gobinator.exe`, and no dialog waits for a click (code).
- Both folders hold `JK.EXE`, which Gobinator picks. The community folder's `Jedi.EXE` (1997) is not a candidate
  (code: inject.exe with jkgm.json, then openjkdf2-64.exe, then JediKnight.exe, then JK.EXE). Gobinator starts it as
  `JK.EXE -devmode -path wbtest`. `-devmode` adds **Debug** to the Singleplayer menu, which starts any of an
  episode's levels.

**Why `MOD_FOLDER = wbtest`:** JK loads every GOB in its `-path` folder. With a folder of its own, only the mod
under test loads, which is what the mods' readmes mean by "enable it by itself". The user's own `mod` folder is
then never loaded or touched. Neither play folder has a `mod` folder today (measured). Any name without spaces works
(code: `-path` can't take one).

## What Gobinator writes into the install

Measured on 2026-11-29 by `tests/check-play-install-flow.ps1`, with the released EXE kept outside a throwaway install
in TEMP and the fake JK named `JK.EXE` (18 checks, all passed):

- `Episode\<GOB>`: the copy. It is skipped if `Episode` already holds a file of that name with the same content. If
  a different file has that name, the copy is named `<name>_2.GOB`. **Gobinator never removes the copy.**
- `Episode\<name>\`: an empty folder that lists the episode first. JK lists folders before files, so this works past
  the 64-episode cap (the community `Episode` already holds 63 entries).
- `Episode\gobinator.state`: Gobinator's record of that folder.
- `<install>\wbtest\`, if it is missing.
- Nothing else. The ini and the log stay beside your `gobinator.exe`.

## An episode (P71, P80, P81, P86, P87, P90)

1. Run `gobinator.exe "<full path>\P71.GOB"`. It returns at once, and JK runs on.
2. Read `gobinator.log`:
   - `copied P71.GOB in <JK>\Episode` means you placed it, so remove it afterwards.
   - `using P71.GOB in …` means it was already there (the user's own copy): leave it.
   - `copied P71_2.GOB` means a different `P71.GOB` was already there: remove only the `_2` copy.
   - `made the empty folder Episode\P71` names the folder.
3. The user plays it. A single-player episode is first in **Singleplayer > New Game**. A deathmatch or Capture the
   Flag episode is first in **Multiplayer > Host Game**'s episode box, and in no other list.
4. Once JK has exited (it keeps its GOBs open while it runs), delete the copy you placed and the empty folder
   (`RemoveDirectory` only succeeds on an empty one). Leave `gobinator.state` alone: on its next run, Gobinator skips
   a folder that is gone and rewrites or deletes the file (code `RemoveFolder` and `UnlistAll`; measured).

Running `gobinator.exe` with no GOB also removes the folder, but it starts JK again, so it is no clean-up step for a
script.

## A mod (P72, P74, P75, P76)

Gobinator leaves a mod where it is (a GOB with no `episode.jk`), so the workbench places it:

1. Check that `<install>\wbtest` is empty or missing. If it holds anything, stop: a leftover would load with the test.
2. Copy the mod GOB into `<install>\wbtest\` (create the folder if needed).
3. Run `gobinator.exe` with no GOB. It clears any listing folder of its own and starts `JK.EXE -devmode -path
   wbtest`. Passing the mod's path works too: the log calls it a mod, and JK starts the same way (measured).
4. The user follows the readme (host Canyon Oasis, bind Mod Menu, and so on).
5. Once JK has exited, delete the GOB from `wbtest`.

The mods' readmes say "your mods folder", which is OpenJKDF2's `mods\`. For these two installs, read it as
`wbtest`. The checklist's P76 line ("into `mods/`") means the same. A GOB in `wbtest` that holds an `episode.jk` takes
over the whole episode list; none of the four does.

## Retail-style JK: what to expect

- **Admin rights.** This machine has a compatibility database installed for the file name `JK.EXE`, matching any
  program of that name, wherever it is (read from the registry, `AppCompatFlags\Custom\JK.EXE`). It is
  `C:\Windows\AppPatch\CustomSDB\{2c4b52b6-…}.sdb`, "Jedi Knight: Dark Forces II", with the fixes EmulateHeap,
  IgnoreAltTab and WinXPSp2, and GOG's installer is the likely source. Measured: our fake JK, named `JK.EXE` in a TEMP
  folder, was started with admin rights, silently. Gobinator logs `started with admin rights, which Windows said it
  needs` (code: CreateProcessW returns ERROR_ELEVATION_REQUIRED, and Gobinator falls back to ShellExecuteEx). GOG's
  `JK.EXE` did the same on its copy in October. That the database causes the elevation is an inference (no control
  run under another name). Either way, expect both tiers' `JK.EXE` to run elevated.
  - A script without admin rights cannot close the game. The user closes it.
  - Wait for the exit by polling the process list (`Get-Process -Name JK`), then clean up.
- **Shared settings.** Retail-style JK keeps its settings in the registry, under `HKLM\SOFTWARE\WOW6432Node\LucasArts
  Entertainment Company\JediKnight`, shared by every retail-style JK on the machine. A run without admin rights sees
  a copy of that key in `HKCU\Software\Classes\VirtualStore`. Display, sound and 3D settings live there, so expect
  that switching 3D off for a retail test switches it off for the community JK too, and the user has to turn it back
  on (inferred from the shared key; not checked). Player profiles are per folder (`player\`).
- **3D acceleration.** The community package renders through dgVoodoo (`DDraw.dll` and `D3DImm.dll` in its folder).
  Retail cannot use 3D acceleration (the user, above).
- **Multiplayer.** The community package carries an IPX wrapper. Windows Firewall may ask once when JK first hosts.

## What could make this simpler (not built)

- A switch for `gobinator.exe` that removes its folder without starting JK would replace step 4's hand clean-up.
  It would be a Gobinator 1.2 feature, and that is the user's call. Ask on the board if the workbench wants it.

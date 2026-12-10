# Patch notes

The installer prints the section for the version it just installed.
Each release adds its section at the top, as `## vX.Y.Z - YYYY-MM-DD`.

## v1.4.0 - 2026-12-10

- Every change made through the menu or `wtcli` now creates a Windows restore point first. It checks System Protection (turns it on and says so if it was off), reads the new point back and shows its number and name. If creation fails, the change does not run. Windows allows one point per 24 hours, so the tool then shows the newest point, its age and the `rstrui` roll-back step. Preview creates none.
- Preview mode (`wtcli ... preview`) shows what a change would do and where its undo goes, and changes nothing.
- `wtcli` readback for encrypted DNS and the privacy tweak now reads the real state, so "changed" is true only when the setting changed.
- Checked on a real PC with an elevated run: preview made no restore point; the real gate created or reused one and showed it.

## v1.3.0 - 2026-11-19

- New menu option C: tidy the right-click menu. It adds "Open in Admin Terminal" to folders and drives, and hides the Clipchamp, OneDrive, Copilot and Defender-scan items. Your user only, no admin needed, with an undo. It reads each app's own menu IDs, so it works across app versions.
- The privacy audit now shows Defender's file-upload settings in plain words and the trade-off. It is information only and changes nothing.
- The installer now prints these patch notes after an install.

## v1.2.0 - 2026-11-19

- Opt-in updates (menu U and V): Off, Check or Install. The default is Off, and a fresh install creates no scheduled task.
- Install mode refuses a zip that has no valid signature from the key in `scripts/update-pubkey.xml`. It also refuses a wrong hash or a missing `.sig`. It keeps the previous copy and writes a revert file. It waits while a game runs.
- The privacy scripts are now rows in the menu and in the click-install window.
- New: `telemetry-tune` (menu T and Y), and a read-only Recommended view (menu S).

## v1.1.0

- Game mode (`09-game-mode.ps1`), opt-in. While a game you list runs, it caps cloud-sync uploads and can stop the processes or services you choose. It undoes exactly what it changed when the game exits. Anti-cheat and system processes are never touched. Dry-run is the default.
- Menu options 7 and 8, the GUI options and the privacy scripts are in the release zip.

## v1.0.0

- First release: network, power, storage, component-store and Defender steps, each with a revert file.

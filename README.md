# VCPRESENCE

A Windows Discord bridge for GTA VI single-player. The first line shows the current character. The second combines the current activity or active mission with an in-game area. Wallet, bank and stash values stay out of the status.

| Character | Example status |
| --- | --- |
| Playing as Jason | Driving - Vice City |
| Playing as Lucia | On a mission - Vice City |
| Playing as Jason | Paused |

## Start with a local preview

1. Use Python 3.12 and a compatible local game-state exporter. No pip packages are needed. The bridge reads the [1.3.0 snapshot format](https://github.com/michaelpopi1/GTA-VI-Rich-Presence/tree/d8a27d046817d0ee086226aed7b232cbd3174d13/scripts/discord_rpc.luau) from michaelpopi1 ([GPL-3.0](https://github.com/michaelpopi1/GTA-VI-Rich-Presence/tree/d8a27d046817d0ee086226aed7b232cbd3174d13/LICENSE)). The exporter is a separate dependency. See its [manual installation guide and loader requirements](https://github.com/michaelpopi1/GTA-VI-Rich-Presence/tree/d8a27d046817d0ee086226aed7b232cbd3174d13#readme). Check compatibility first. Game build 1.0.2.1 is targeted and loader 1.0.1+ is recommended. Loader 0.9.10 remains unverified.
2. Use only one Discord publisher. Leave the other bridge and presence plugins off. Enable character, location, activity, mission and elapsed time in the exporter. Keep money off and the generated file private.
3. Confirm that the snapshot updates in game. From PowerShell in the project folder, replace the example path with the actual snapshot path.

```powershell
$snapshot = 'C:\Games\Example\bin\scripts\.data\discord_rpc.json'
python -B vcpresence.py $snapshot --preview
```

Check the two lines locally. Press Ctrl+C to stop. To publish, open Discord desktop, enable activity sharing and run the following command.

```powershell
python -B vcpresence.py $snapshot
```

## How updates work

VCPRESENCE checks once a second and sends at most one update every five seconds. The timer starts at the first published status. Active mission titles appear only when supplied and accepted by the text filter. Unknown titles fall back to "On a mission". Pausing, loading and death take priority. Snapshots older than 30 seconds clear the status on the next eligible update.

For nearby ranges and vehicle shops, enable precise location and place the pinned [places.json](https://raw.githubusercontent.com/michaelpopi1/GTA-VI-Rich-Presence/d8a27d046817d0ee086226aed7b232cbd3174d13/places.json) beside vcpresence.py before launch. The bridge verifies the file digest and checks proximity at low speed. A nearby shop does not prove that customization is underway. Locations are approximate. Coordinates stay local.

## Verification

Run `python -B -m unittest test_vcpresence` for offline checks. Live rendering still needs verification with the game and Discord. Check character changes, region boundaries, mission transitions and stale status clearing. Stop with Ctrl+C.

The optional [compatibility preset](compatibility/vcpresence.ini) is separate. Follow its header for the installed filename. It cannot provide live locations.

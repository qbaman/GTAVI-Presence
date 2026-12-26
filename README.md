# vcpresence

A GTA VI single-player Discord preset for an existing Viscord 0.2.0 installation. The preset keeps elapsed time enabled and removes wallet, bank and stash values from presence templates.

| Example | First line | Second line |
| --- | --- | --- |
| Normal play | Playing as Jason | Story Mode |
| Mission | Playing as Lucia - On a mission | Story Mode |
| Mission with wanted level 2 | Playing as Jason - On a mission | Wanted level 2 |

Story Mode is a fixed label. The mission flag indicates whether a mission is active. This preset cannot identify a mission title, current street or driving activity. Display settings do not control what the plugin reads or logs.

## Try the preset

vcpresence supplies the configuration only. Viscord is a separate third-party plugin. Keep the filename `Viscord.ini` because Viscord 0.2.0 references it directly.

1. Close the game and back up the existing Viscord.ini outside the plugins folder.
2. Copy only [Viscord.ini](Viscord.ini) beside your existing Viscord.asi. The preset uses the English edition's Discord application ID and artwork key. Keep your own values if you use custom assets.
3. Restart the game with Discord open. Check the timer and both lines in ordinary play, during a mission and when wanted. If balances appear or the plugin fails to load, close the game and restore the backup.

## Offline checks

From PowerShell in the project folder, run `./Test-Presence.ps1`. The script checks the display switches and simulates 18 combinations of character, mission and wanted level. It does not load the plugin, start the game or contact Discord. Live rendering remains unverified.

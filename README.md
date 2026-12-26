# VCPRESENCE

[Download VCPRESENCE 0.2.0 for Windows x64](https://raw.githubusercontent.com/qbaman/GTAVI-Presence/5d621e583dd88d6b7478a6e8323b464833472639/VCPRESENCE-0.2.0-win64.zip)

Discord Rich Presence for GTA VI offline single-player. See who you're playing as, your activity or current mission, an approximate in-game area and elapsed time. No balances appear.

## Install

Target setup: Windows x64, GTA VI build 1.0.2.1, LarpMoreBetter 0.8.1 with the [0.9.10 loader SDK](THIRD-PARTY-NOTICES.txt) (ABI 1.10), native plugins and Luau scripts enabled. The standard scripts/lib folder must include vise_helpers and vehicle_helpers.

1. Close the game and disable any other Discord presence plugin or bridge.
2. Extract the **download ZIP** into the runner's **bin** folder. Merge the folders so you have `bin/plugins/vcpresence.asi` and `bin/scripts/vcpresence.luau`.
3. Open Discord desktop with activity sharing enabled and launch the game normally. VCPRESENCE starts with the loader.

No Python, commands, separate exporter or launcher needed. To uninstall, close the game and remove the two files above and VCPRESENCE-NOTICES.txt.

## What to expect

- **Playing as Jason** / Driving - Vice City
- **Playing as Lucia** / On a mission - Vice Beach

The script samples once a second. Discord updates are at least five seconds apart. Missing samples clear the status after about 15 seconds. A single identified active mission can show its title. Ambiguous missions use a generic label. Selected ranges and shops show proximity only. Areas outside the mapped anchors are omitted.

**Preview build.** The packaged plugin passed startup and shutdown in a test host. Simulated gameplay and Discord reconnect checks passed. Live gameplay and Discord rendering remain unverified.

ZIP SHA-256 `09712c480bb24393be9c60cc631393acbfa6ff4df36f0841876877b98dc39130`.

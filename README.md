# VCPRESENCE

[Download VCPRESENCE 0.2.1 for Windows x64](https://github.com/qbaman/GTAVI-Presence/releases/tag/v0.2.1)

Discord Rich Presence for GTA VI offline single-player. See who you're playing as, your activity or current mission, an approximate in-game area and elapsed time. No balances appear.

![vcpresence in Discord](docs/preview.png)

**Upgrading from 0.2.0?** Close the game and replace only `bin/scripts/vcpresence.luau` with the copy from the ZIP.

## Install

Target setup: Windows x64, GTA VI build 1.0.2.1, LarpMoreBetter 0.8.1 with the [0.9.10 loader SDK](THIRD-PARTY-NOTICES.txt) (ABI 1.10), native plugins and Luau scripts enabled. The standard scripts/lib folder must include vise_helpers and vehicle_helpers.

1. Close the game and disable any other Discord presence plugin or bridge.
2. Extract the **download ZIP** into the runner's **bin** folder. Merge the folders so you have `bin/plugins/vcpresence.asi` and `bin/scripts/vcpresence.luau`.
3. Open Discord desktop with activity sharing enabled and launch the game normally. VCPRESENCE starts with the loader.

No Python, commands, separate exporter or launcher needed. To uninstall, close the game and remove the two files above.

## What to expect

- **Playing as Jason** / Wanted: 3 stars - On foot - Vice City
- **Playing as Lucia** / Chapter 2 - Sample - Vice Beach

The script samples once a second. Discord updates at least five seconds apart. Missing samples clear after 90 seconds; an activity label needs fresh evidence.

**Preview build.** The packaged plugin passed startup and shutdown in a test host. Simulated gameplay and Discord reconnect checks passed. Live single-player Discord rendering is verified from a screenshot showing Grand Theft Auto VI, Playing as Jason, Wanted: 3 stars - On foot - Vice City.

ZIP SHA-256: `13d33d038e783c27de124a0ced0b29d87f2d3b799d6f9e6f29e1aa37255e01b5`.

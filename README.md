# VCPRESENCE

[Download VCPRESENCE 0.2.1 for Windows x64](https://raw.githubusercontent.com/qbaman/GTAVI-Presence/a69f244c028527bd61bab175f8b68ed36b5d797c/VCPRESENCE-0.2.1-win64.zip)

Discord Rich Presence for GTA VI offline single-player. See who you're playing as, your activity or current mission, an approximate in-game area and elapsed time. No balances appear.

**Upgrading from 0.2.0?** Close the game and replace only `bin/scripts/vcpresence.luau` with the copy from the ZIP.

## Install

Target setup: Windows x64, GTA VI build 1.0.2.1, LarpMoreBetter 0.8.1 with the [0.9.10 loader SDK](THIRD-PARTY-NOTICES.txt) (ABI 1.10), native plugins and Luau scripts enabled. The standard scripts/lib folder must include vise_helpers and vehicle_helpers.

1. Close the game and disable any other Discord presence plugin or bridge.
2. Extract the **download ZIP** into the runner's **bin** folder. Merge the folders so you have `bin/plugins/vcpresence.asi` and `bin/scripts/vcpresence.luau`.
3. Open Discord desktop with activity sharing enabled and launch the game normally. VCPRESENCE starts with the loader.

No Python, commands, separate exporter or launcher needed. To uninstall, close the game and remove the two files above and VCPRESENCE-NOTICES.txt.

## What to expect

- **Playing as Jason** / Wanted: 3 stars - On foot - Vice City
- **Playing as Lucia** / Chapter 2 - Sample - Vice Beach

The script samples once a second. Discord updates are at least five seconds apart. Missing samples clear the status after about 15 seconds. Wanted stars disappear when the pursuit ends. A single identified active mission shows its title and chapter if available. Sample is a placeholder in this example. Ambiguous missions use a generic label. Selected ranges and shops show proximity only. Areas outside the mapped anchors are omitted.

**Preview build.** The packaged plugin passed startup and shutdown in a test host. Simulated gameplay and Discord reconnect checks passed. Live gameplay and Discord rendering remain unverified.

ZIP SHA-256 `13d33d038e783c27de124a0ced0b29d87f2d3b799d6f9e6f29e1aa37255e01b5`.

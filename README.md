# VCPRESENCE

[Download VCPRESENCE 0.2.1 for Windows x64](https://github.com/qbaman/GTAVI-Presence/releases/tag/v0.2.1)

Discord Rich Presence for GTA VI offline single-player. See who you're playing as, your activity or current mission, an approximate in-game area and elapsed time. No balances appear.

![vcpresence in Discord](docs/preview.png)

**Upgrading from 0.2.0?** Close the game and replace only `bin/scripts/vcpresence.luau` with the copy from the ZIP.

## Install

Target setup: Windows x64, GTA VI build 1.0.2.1, LarpMoreBetter 0.8.1 with the [0.9.10 loader SDK](THIRD-PARTY-NOTICES.txt) (ABI 1.10), native plugins and Luau scripts enabled. The standard scripts/lib folder must include vise_helpers and vehicle_helpers.

1. Close the game and disable any other Discord presence plugin or bridge.
2. Extract the **download ZIP** into the runner's **bin** folder. Merge the folders so you have `bin/plugins/vcpresence.asi` and `bin/scripts/vcpresence.luau`.
3. Start GTA VI single-player. The presence should appear in Discord.

If your runner uses a different folder layout, place the `.asi` in the native plugin folder and the `.luau` in the Luau script folder.

## What to expect

Grand Theft Auto VI
Playing as Jason
Wanted: 3 stars - On foot - Vice City

The character and wanted line can change to Lucia, Free roam, or another mission or activity. No money, health, coordinates, or account information appears.

**Preview build.** The packaged plugin passed startup and shutdown in a test host. Simulated gameplay and Discord reconnect checks passed. Live single-player Discord rendering is verified from a screenshot showing Grand Theft Auto VI, Playing as Jason, Wanted: 3 stars - On foot - Vice City.

## Privacy and safety

The mod does not read your wallet, send telemetry, or contact a private server. It talks to Discord on your computer to publish the presence. Single-player only; do not use it in GTA Online or another multiplayer service.

# Vacuum Animals!

A Roblox prototype built with placeholder Parts and models. The authoritative gameplay scripts are versioned here; the current editable Roblox place is saved separately in Team Create.

## Project layout

- `src/ServerScriptService/VacuumAnimalsServer.server.lua` — server-authoritative catching, pet pens, coin income, upgrades, DataStore persistence, and animal spawning.
- `src/StarterPlayer/StarterPlayerScripts/VacuumAnimalsClient.client.lua` — cross-platform controls, vacuum visual/beam, target card, progress bar, and HUD.
- `default.project.json` — Rojo mapping for the two scripts.

## Open in Studio

The current place is the existing Roblox experience (place ID `139446861924552`, universe ID `10797427868`), saved in Team Create as version 21. The map and its Parts are in that place; they are not included as an `.rbxlx` file in this repo yet.

In Studio, open the existing place and press **Play**. Walk into the meadow, aim at a wild animal and hold the left mouse button. On touch, hold **HOLD TO VACUUM**. Use the shop panel to buy the Copper and Turbo vacuums. Caught animals appear in your pen and earn coins every ten seconds.

To publish the latest Team Create place for players, use **File → Publish to Roblox**. The Studio save itself does not publish.

## Rojo

Install Rojo if you want to sync these script files into a local Studio project. Run `rojo serve` in this repo and connect the Rojo Studio plugin. The project mapping places the server and client scripts in the appropriate services. The in-game map is currently stored in the Roblox Team Create place, so open that same place before syncing scripts.

## Persistence

For Studio DataStore testing, enable **Game Settings → Security → Enable Studio Access to API Services**. If a DataStore call fails, the game remains playable with session-only progress.

## Multiplayer

Catching and upgrades are validated on the server. A reservation prevents two players from capturing the same animal simultaneously. To test multiple clients, use Studio **Test → Start** and choose more than one player.

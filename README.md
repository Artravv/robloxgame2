# Vacuum Animals!

A Roblox prototype built with placeholder Parts and models. The authoritative gameplay scripts are versioned here; the current editable Roblox place is saved separately in Team Create.

## Project layout

- `src/ServerScriptService/VacuumAnimalsServer.server.lua` — server-authoritative catching, pet pens, coin income, upgrades, DataStore persistence, animal spawning, and the eight vacuum tiers.
- `src/StarterPlayer/StarterPlayerScripts/VacuumAnimalsClient.client.lua` — cross-platform controls, vacuum visuals, garage catalog, target card, progress bar, and HUD.
- `default.project.json` — Rojo mapping for the two scripts.

## Vacuum Garage

The catalog contains eight upgrades, each showing catch range, catch duration, and price. Only the next tier can be purchased; the server checks the price and updates the player's saved level.

| Vacuum | Range | Catch time | Price |
| --- | ---: | ---: | ---: |
| Pocket | 42 studs | 2.00 sec | Free |
| Copper | 52 studs | 1.80 sec | 75 coins |
| Turbo | 64 studs | 1.60 sec | 220 coins |
| Neon | 78 studs | 1.40 sec | 520 coins |
| Crystal | 94 studs | 1.20 sec | 1,200 coins |
| Galaxy | 112 studs | 1.05 sec | 2,800 coins |
| Quantum | 132 studs | 0.90 sec | 6,800 coins |
| Rainbow | 155 studs | 0.75 sec | 16,000 coins |

The higher-tier handheld vacuums get distinct colors, materials, power fins, energy rings, and a rainbow finish. The four animals use detailed Part-built faces, ears, paws, tails, markings, antlers, or dragon wings.

## Open in Studio

The current place is the existing Roblox experience (place ID `139446861924552`, universe ID `10797427868`), saved in Team Create as version 22. The map and its Parts are in that place; they are not included as an `.rbxlx` file in this repo yet.

In Studio, open the existing place and press **Play**. Walk into the meadow, aim at a wild animal and hold the left mouse button. On touch, hold **HOLD TO VACUUM**. Open **VACUUM STORE** to browse the catalog. Caught animals appear in your pen and earn coins every ten seconds.

To publish the latest Team Create place for players, use **File → Publish to Roblox**. The Studio save itself does not publish.

## Rojo

Run `rojo serve` in this repo and connect the Rojo Studio plugin to sync these script files into the existing place. The project mapping places the server and client scripts in the appropriate services. The in-game map is currently stored in the Roblox Team Create place, so open that same place before syncing scripts.

## Persistence and multiplayer

For Studio DataStore testing, enable **Game Settings → Security → Enable Studio Access to API Services**. If a DataStore call fails, the game remains playable with session-only progress.

Catching and upgrades are validated on the server. A reservation prevents two players from capturing the same animal simultaneously. To test multiple clients, use Studio **Test → Start** and choose more than one player.

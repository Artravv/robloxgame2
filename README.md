# Vacuum Animals!

A Roblox Studio prototype with a long biome route, moving wildlife, server-owned catching and economy, upgraded pens, and an in-game vacuum shop.

## Current playable build

- **26 species** across Meadow, Dino, Volcano, Ocean, and Shadow areas.
- **Five rarity levels:** Common, Uncommon, Rare, Epic, Legendary, and Mythic.
- **Eight vacuum tiers.** Higher tiers increase range and capture speed, and unlock stronger wildlife.
- Catch time varies by species rarity. The server checks range, area access, vacuum power, duration, capacity, and current ownership.
- Captured animals are placed in the player's private pen and produce coins. Players can buy speed and pen capacity upgrades.
- Animals roam in the wild areas. The client HUD includes a target card, rarity, coin rate, catch progress, a touch hold button, and three shop tabs for vacuums, upgrades, and areas.
- The long route has coin-gated biome unlocks: Meadow (free), Dino (250), Volcano (900), Ocean (2,600), and Shadow (7,000).

Species include deer, foxes, bunnies, dinosaurs, dragons, phoenixes, spiders, fish, jellyfish, sharks, vampires, and mutations. Animals use 12 reusable generated mesh templates with species-specific scale and details.

## Studio hierarchy

- `ServerScriptService/VacuumAnimalsServer`: authoritative catching, spawns, moving wildlife, pens, coin income, upgrades, area unlocks, and DataStore persistence.
- `StarterPlayer/StarterPlayerScripts/VacuumAnimalsClient`: cross-platform controls, vacuum visual, target/progress HUD, and shop interface.
- `ServerStorage/VacuumAnimalTemplates`: 12 reusable generated mesh templates.
- `default.project.json`: Rojo mapping for the server and client scripts.

The map and templates are saved in the existing Roblox Team Create place. Current place ID: `139446861924552`; universe ID: `10797427868`. The experience name is **Vacuum Animals!**.

## Textures

Use permission is granted to universe `10797427868` for all 12 generated image assets. The template MeshParts keep their texture IDs and runtime clones preserve those textures.

## Play and test

Press **Play** in Roblox Studio. Walk down the route, aim at a wild animal, then hold the left mouse button. On touch, hold **HOLD TO VACUUM**. Open **VACUUM STORE** to buy vacuums, upgrades, and biome access.

For a multiplayer test, use Studio **Test → Start** and choose two or more players. The server reserves each wild animal while it is being caught so it cannot be claimed by two players at once. The last automated Studio check was a single-client Play session; server-side multiplayer guards are implemented, but a multi-client Studio run remains to be done.

For Studio DataStore testing, enable **Game Settings → Security → Enable Studio Access to API Services**. If DataStore calls fail, the game remains playable with session-only progress.

## Save and publish

The current Team Create place was saved as version **37**. Saving in Studio does not publish it. When you are ready for players to see this version, use **File → Publish to Roblox**.

## Rojo

Run `rojo serve` in this repo and connect the Rojo Studio plugin to sync the server/client scripts into this same place. The map and generated animal templates live in Roblox Team Create, so open that place before syncing scripts.

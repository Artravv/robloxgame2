# Vacuum Animals!

A Roblox prototype built with generated animal meshes and server-owned game state.

## Studio hierarchy

- `ServerScriptService/VacuumAnimalsServer`: server-authoritative catching, pet pens, coin income, upgrades, DataStore persistence, and animal spawning.
- `StarterPlayer/StarterPlayerScripts/VacuumAnimalsClient`: controls, vacuum visual/beam, garage catalog, target card, catch progress, and HUD.
- `ServerStorage/VacuumAnimalTemplates`: Bunny, Fox, Deer, and Dragon meshes used for new wild and owned animals.
- `default.project.json`: Rojo mapping for the server and client scripts.

## Latest changes

- Larger meadow: the animal field is 136×92 studs, with a longer main path and a cross path.
- More animals: 16 spawn immediately and the server fills the meadow to 30, adding another every 2.2 seconds.
- Garage UI: eight vacuum tiers show range, catch time, price, ownership, and the next available purchase.
- Animal models: four generated, distinct meshes have face accents and species colors.

## Texture status

The generated models originally included color textures, but Roblox returned asset access errors for those image IDs in the Play test. The asset-use permission request was declined, so the server now clears those texture IDs and uses species colors plus visible model details. The current playable version does **not** show the generated fur/scale textures.

Generated mesh and original texture image IDs:

| Animal | Mesh/model asset | Texture image asset |
| --- | ---: | ---: |
| Bunny | 122967849867467 | 88402459454728 |
| Fox | 79351025724361 | 100164250569473 |
| Deer | 106944411526565 | 108921967796116 |
| Dragon | 102940694047934 | 132195544317964 |

The texture images need **Use** permission for universe `10797427868`. After granting that access, restore each texture ID on its ServerStorage MeshPart, then test in Play again.

## Open in Studio

The current place is the existing Roblox experience (place ID `139446861924552`, universe ID `10797427868`), saved in Team Create as version 27. The map and templates are stored in that place; they are not included as an `.rbxlx` file in this repo yet.

Press **Play** in Studio. Walk into the meadow, aim at a wild animal and hold the left mouse button. On touch, hold **HOLD TO VACUUM**. Open **VACUUM STORE** to browse the eight tiers. Caught animals appear in your pen and earn coins every ten seconds.

To publish the latest Team Create place for players, use **File → Publish to Roblox**. The Studio save itself does not publish.

## Rojo

Run `rojo serve` in this repo and connect the Rojo Studio plugin to sync these script files into the existing place. The in-game map and `ServerStorage/VacuumAnimalTemplates` are currently in the Roblox Team Create place, so open that same place before syncing scripts.

## Persistence and multiplayer

For Studio DataStore testing, enable **Game Settings → Security → Enable Studio Access to API Services**. If a DataStore call fails, the game remains playable with session-only progress.

Catching and upgrades are validated on the server. A reservation prevents two players from capturing the same animal simultaneously. To test multiple clients, use Studio **Test → Start** and choose more than one player.

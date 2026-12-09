# Roblox Systems Showcase

Two complete gameplay systems written in Luau. Each one has a server script that owns the money and the items, a client script that does all the visuals, one Config module for every tunable number, and an Edit-time build script that creates the world pieces.

- **Video portfolio:** https://rainodevsportfolio.netlify.app/
- **Contact:** Discord `ilovebigmacs0589`

---

## 1. Walk-up shop booth (`shop-booth/`)

A roller-shutter shop in a wall. Walk up and the shutter rolls open. Press **Enter Shop** and the camera eases into a close-up of the shopkeeper. He waves, and his head follows your mouse. A coin panel slides in where you can buy items, and bought items go straight into your hotbar.

**What the server checks** (`ShopServer.server.lua`)
- You can only open the shop from within 16 studs of the counter, and only buy after you have entered it.
- The item id must exist in `Config.Items`, and the price always comes from the server's Config, never from the client.
- Buys are limited to one every 0.2 s per player.
- The item is given before coins are taken, so a failed give never charges the player.
- The shutter opens when anyone is within 17 studs and closes past 22. The gap stops it flickering at the edge.

**How the client side works**
- **Shutter:** one tweened `NumberValue` moves every slat. Slats hide and stop colliding once they roll up into the housing.
- **Shopkeeper:** animated in code through `Motor6D.Transform` (`KeeperAnim.lua`), with no animation assets. He breathes, sways, waves, nods, tilts his head, and switches faces while he talks. His head aims at the point under your mouse, smoothed over time.
- **UI** (`ShopUI.lua`): built at run time and laid out for one design height, so a `UIScale` makes it fit any screen. Items spin as 3D models in `ViewportFrame`s, and the coin count tweens up. It works with mouse, touch and gamepad.

| File | Goes in Studio as |
|---|---|
| `src/shared/Config.lua` | `ReplicatedStorage.ShedShop.Config` (ModuleScript) |
| `src/server/ShopServer.server.lua` | `ServerScriptService.ShedShopServer` (Script) |
| `src/client/ShopClient.client.lua` | `StarterPlayerScripts.ShedShopClient` (LocalScript) |
| `src/client/ShopUI.lua`, `src/client/KeeperAnim.lua` | ModuleScripts inside `ShedShopClient` |
| `src/build/ShopBuild.lua` | Run once in Edit mode: builds the booth, the keeper, the item icons, the tools and the RemoteFunction |

The build script also uses a few free Creator Store models (ivy, TV, till, pistol, grass) kept in `ServerStorage.Quarantine`. Those aren't included here.

---

## 2. NPC sell stall (`npc-sell-stall/`)

A market stall run by an NPC farmer. Press **Talk** and he types *"Got anything to sell?"* above his head. Numbered replies then pop in on the right of the screen, and you can pick one by clicking, with the number keys or with a gamepad. Your reply is typed above your own head, and he answers. You can sell everything, sell what you're holding, ask what something is worth, hear his back story, or leave.

**What the server checks** (`StallServer.server.lua`)
- The client only sends *which option* was picked. The server works out what you hold, what it's worth and what to pay.
- Crop weight is rolled on the server and stored as attributes on the tool. The price is `price per kg × weight`.
- The option id must exist in `Config.Options`, choices are limited to one every 0.3 s, and you must be within talking range of the NPC.
- Sold tools are destroyed before coins are added.
- It reuses existing `leaderstats.Coins`, so it can share a currency with other systems.

**How the client side works** (`StallClient.client.lua`)
- **Speech bubbles:** a `BillboardGui` sized in studs, with the font size recalculated from its pixel size so the text wraps the same at any distance. Text types out with `MaxVisibleGraphemes`, then fades and drifts up.
- **Cancelling a talk:** every talk has a token number. Walking out of range, respawning or starting a new talk bumps the token, and any typing loop still running for the old token stops itself.
- **NPC looks at you:** the NPC's neck `C0` turns toward your head with exponential smoothing, and eases back to rest when the talk ends.
- **Reply list:** it scales to the screen and is kept on screen on narrow windows. Replies pop in one after another and sway slightly.

| File | Goes in Studio as |
|---|---|
| `src/shared/Config.lua` | `ReplicatedStorage.FarmerStall.Config` (ModuleScript) |
| `src/server/StallServer.server.lua` | `ServerScriptService.FarmerStallServer` (Script) |
| `src/client/StallClient.client.lua` | `StarterPlayerScripts.FarmerStallClient` (LocalScript) |
| `src/build/StallBuild.lua` | `ServerStorage.FarmerStallBuild`, run once in Edit mode: builds the stall, the NPC (catalog outfit), the crop tools and the RemoteFunction |

---

## Setting up

1. Create the scripts at the Studio locations in the tables above and paste in the code.
2. Put the build script in `ServerStorage`, then run it from the command bar, for example:
   `loadstring(game.ServerStorage.FarmerStallBuild.Source)().Build()`
3. Press Play.

Prices, ranges, text, timings, sounds and outfit ids are all in each system's `Config.lua`.

All rights reserved. This code is shared for review.

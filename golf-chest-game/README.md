# Golf Treasure-Chest Simulator (Roblox, Luau)

Built from the prompt pack `golf_treasure_chest_prompts` (00 to 04 plus the reference photos),
in the order 00_START_HERE asks for: **models (04) → plan (01) → lucky system (03) → animations (02)**.

## Status

| Phase | Prompt | State |
|---|---|---|
| 0 | Language check | Done: all four prompts are English already |
| 1 | `04_models_prompt.md`: all models | **Done** (this commit) |
| 2 | `01_plan_prompt.md`: map, GUI, money loop | Next |
| 3 | `03_lucky_system_prompt.md`: odds, 500 pets | Later |
| 4 | `02_animation_prompt.md`: cutscenes | Last |

## Open it in Roblox Studio

1. Download `build/GolfChest.rbxlx` and open it in Studio (File > Open from File).
2. Press **Play**. `ServerScriptService/ModelShowcase` builds every model on a grid with its name
   floating above it, and prints each model's part count to the Output window.
3. To build one model from the command bar:

```lua
local ML = require(game.ReplicatedStorage.Shared.ModelLibrary)
ML.build("GolfPracticeStation", CFrame.new(0, 0, 0)).Parent = workspace
```

Using Rojo instead? `default.project.json` maps the same folders (`rojo serve`).

## Layout

```
src/ReplicatedStorage/Shared/Palette.luau          all colours + stud texture settings
src/ReplicatedStorage/Shared/ModelLibrary/
  init.luau            build(name, cframe, options), petIcon(), buildShowcase()
  Build.luau           brick(), checker(), stairRim(), billboard(), prompt(), ...
  Golf.luau            GolfTreasureChest (10 skins, setSilhouette, setHeight, openChest),
                       PracticeChest, GolfClub (attachClub / detachClub, clubSkin), GolfBall, Tee
  PracticeStation.luau GolfPracticeStation + applyLevel (level looks 0 / 10 / 25 / 50)
  Stalls.luau          stall(config), SellStall, TreasureChestShop
  Pens.luau            PetPen (blue / brown), PenFloor, PenBounds, PlacementCircle, PenSign, PetNameTag
  Landmarks.luau       EventFreezeCapsule, QuestNpcDesk, LeaderboardWall, AdventCalendarHouse,
                       DailyRewardStation, FreePetGiftBox (dropGift / openGift), small props
  Characters.luau      NoobNpc, QuestNpc
  Nature.luau          VoxelTree (tree / bush / snowy), RockCluster, LampPost,
                       WorldEntranceBillboard (+ small side sign), LaneMarker
  WorldKits.luau       worldKit(name) for all 14 worlds (3 to 8 props each)
src/ServerScriptService/ModelShowcase.server.luau  the showcase place
src/StarterPlayer/StarterPlayerScripts/AmbientAnimator.client.luau  Bob / Spin / Pulse idle motion
tools/pack_rbxlx.py     packs src/ into build/GolfChest.rbxlx
tools/preview/          runs the Luau here with a Roblox stand-in and renders it in Blender
previews/               Blender renders of the models
```

## Model rules followed (prompt 4, section 0)

- Every model comes from `ModelLibrary.build(name, cframe, options)` and has a `Root` PrimaryPart.
- Studs: the default Roblox "Stud (Transparent)" texture (`rbxassetid://3014551673`) on top faces
  and brick walls. Tune `Palette.StudTransparency` / `StudsPerTile` if they look too strong.
- Interactive models: `ProximityPrompt` on `PromptPart`, tag `Interactable`, attribute `Action`
  (`Sell`, `OpenChestShop`, `Practice`, `OpenEvent`, `OpenAdvent`, `OpenDaily`).
- Every model is under 300 parts (the practice station is the biggest at 292).
- Idle motion (bobbing SELL text, spinning gifts and display chests, pulsing pads) is flagged with
  attributes and played by the client, so the server runs no per-frame loops.

## Previewing without Studio

```
cd tools/preview && npm i luau-web@1.5.1
node run.mjs drivers/showcase.luau out.json          # runs the real Luau, dumps all parts
pip install bpy && python render.py out.json out.png --view iso
```

The stand-in only covers what the builders use. It is a check, not a replacement for a Studio test.

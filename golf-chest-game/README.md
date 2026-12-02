# Golf Treasure-Chest Simulator (Roblox, Luau)

Built from the prompt pack `golf_treasure_chest_prompts` (00 to 04 plus the reference photos),
in the order 00_START_HERE asks for: **models (04) → plan (01) → lucky system (03) → animations (02)**.

## Status

| Phase | Prompt | State |
|---|---|---|
| 0 | Language check | Done: all four prompts are English already |
| 1 | `04_models_prompt.md`: all models | Done |
| 2 | `01_plan_prompt.md`: map, GUI, money loop | Done |
| 3 | `03_lucky_system_prompt.md`: odds, 500 pets | Done |
| 4 | `02_animation_prompt.md`: cutscenes | **Done** (see below) |

## Sounds and the daily reward flip

- `Client/GameSounds` (on the LihFolkSFX module): 36 game sounds plus the module's UI click, hover, error and coin sounds, with buses (SFX, UI, Music), round-robin
  takes, cooldowns and voice limits, wired into the swing cutscene (whoosh, crack, counter ticks and
  rising tier chimes, thud, heartbeat with the music ducked, rattles, burst, Giant / Gold / Diamond
  sweeteners, pop, fanfare), practice (pop, hit, net, combo chime, level up, upgrade), boost, gift box,
  daily reward, windows, toasts and every kit button. The Settings sliders drive the buses.
- **The sound ids are not filled in** (no ids were invented): see `AUDIO_MANIFEST.md` for what to search
  and where to paste. Until then every sound is silent and the game works as before.
- Daily reward is GUI only (no station in the map): the Daily button on the left rail shows a red dot when a reward is ready, and the window opens by itself once per session. CLAIM flips today's card, bursts confetti and flies each reward to its HUD counter
  (bigger on day 7).

## Phase 4: the animations

- `Client/SwingCinematic`: the whole swing (phases A-H): black fade, behind-the-shoulder camera,
  golf club prop, vertical meter (PERFECT at 19+), Luck Hit badge (idle / armed / used), odds preview,
  letterbox; backswing, downswing, hit-stop, shockwave, sparks, squash, shake, trail, FOV jump;
  chest-cam flight through the real worlds with the odds pill counting from the server's keyframes
  (pops, tier flashes, world name and tint per zone); landing; black chest with white outline that
  trembles and grows into a 40-stud tower (70 for Giant); three rattle beats, flash, lid blast, light
  column, splinters and coins, Giant / Gold / Diamond effects; reveal with rings, name, income and
  odds; white flash back to the hub and the pet flies into its inventory slot. Tap to skip after the
  landing. Cleanup restores camera, HUD, controls and lighting on skip, death or leaving.
- `Client/PracticeCinematic`: over-the-shoulder camera, pooled practice chests flying into the net,
  net ripple, bullseye stars, combo beam, level-up ring and strip sweep, station upgrade, idle breathing.
- Free pet: golden gift drops from the sky and opens; 1 in 10,000+ plays the black chest instead.
- `Client/DebugPanel` (Studio only, DEBUG button top right): practice hits, flights, counter tests,
  Giant / Gold / Diamond, skip test, landing world box.
- All timings and colours: `Shared/Config/SwingConfig.luau`.

## Phase 3: the lucky system

- `tools/generate_pets.py` writes `Shared/Pets.luau`: 500 pets (36 per world, 32 in Frozen), seeded,
  asserted (counts, unique ids and names, every world's odds sum to 1, no names from the video).
- `Server/LuckySystem`: luck = chest x boost x friends x Luck Hit (capped at 10,000), pet weight
  (1/baseOdds) x luck^(tier/14), independent Giant / Gold / Diamond (Diamond beats Gold), finalN,
  odds-counter keyframes (`Shared/OddsCounter`), Luck Hit charges, free pets (luck 1, tier cap),
  rare openings (1 in 1M+) logged and announced to the server.
- `ModelLibrary/PetModels`: makePet builds each pet from its archetype (25 body plans), palette and
  features; Giant x2, Gold metal, Diamond glass, made in code. `previews/pets.png` shows all 25.
- Tests: `require(game.ServerScriptService.Server.LuckyTests).run()` (passes with 1,000,000 rolls on
  all 14 worlds; it also runs here with `tools/preview`).
- Chest prices: base raised from 1,000 to 20,000 so the first upgrade lands at ~34 min (target 30-60).

## Why the Workspace looked empty

The game builds its map from scripts. The place file now also carries `Workspace.MapPreview`, a
plain copy of the map so you can see it in Edit mode; `Main` deletes it on Play and builds the
working map. An unpublished place has no DataStores, so saving now falls back to memory at once.

## Phase 2: what runs now

- **Map** (`Server/MapBuilder`): square floating hub (220 x 220) with a sunken checker plaza, ring wall with
  stair-step grass drips, the gap and tan path north, all hub props, 8 pens, spawn, then the lane
  (40 wide, white centre line, tan strips, canyon walls) through all 14 worlds as side zones with
  their prop kits, signs and entrance labels. Lighting with bloom, atmosphere, clouds; kill plane.
  Built on server start if the place has no `Workspace.Map`; bake it with
  `require(game.ServerScriptService.Server.MapBuilder).build()` in the command bar.
- **Money loop**: pets in your pen pay every second; EQUIP / EQUIP BEST / PICK UP / SELL / SELL ALL;
  placing with the red circle on your own pen floor; pets roam freely (client-side).
- **Practice station**: step on the mat, automatic hits at the swing interval, +POWER / +XP,
  bullseye and combo, level-ups, station look per level, BOOST button every 20 s (server-checked).
- **Swing**: walk to the tee on the lane bridge, simple aim meter, a pet from the landing world,
  reveal card, flies into the inventory bar. (Full cutscene: phase 4. Real odds and 500 pets: phase 3.)
- **Engagement**: friend bonus, daily reward (7 days, UTC, streak), one free pet after 20 min of
  active play, offline earnings with WELCOME BACK and CLAIM / CLAIM x2, visual tutorial (6 steps).
- **Saving**: DataStore with session lock, retries, autosave every 60 s, BindToClose.
- **GUI**: Folk Stud UI kit (`ReplicatedStorage.FolkStudUI`) with icons from the FOLK Icon Pack.

### Set up before publishing

1. **Icons**: the PNGs are in `assets/icons/`. Studio: View > Asset Manager > Bulk Import, then paste
   each image id into `Shared/Config/IconConfig.luau`. Until then the kit's placeholder art shows.
2. **Robux products**: create the Developer Products (Luck Hit 8 R$, Offline x2, boost packs) and the
   two gamepasses, and paste the ids into `ProductConfig.luau` / `OfflineConfig.luau`.
3. **DataStores in Studio**: Game Settings > Security > Enable Studio Access to API Services
   (without it, data is kept in memory only and the Output says so).

### Progression simulator

`require(game.ServerScriptService.Server.ProgressionSim).run()` prints the pacing table. Current run
(stand-in pets): level 10 at 6 min, level 20 at 35 min, level 30 at 5.4 h, world 2 at 5 min, world 4 at
46 min, first chest upgrade at 18 min (target 30-60 min: re-check after phase 3's real pet incomes).

## Open it in Roblox Studio

1. Download `build/GolfChest.rbxlx` and open it in Studio (File > Open from File).
2. Press **Play**. `ServerScriptService/Main` builds the map and starts the game.
   (`ModelShowcase` is switched off now; set its `ENABLED = true` to see every model on a grid.)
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

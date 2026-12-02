# Audio manifest

No sound ids are filled in yet: every sound is `rbxassetid://REPLACE_ME` and stays silent (Output shows one warning per sound) until you paste a real id.

## How to fill one in

1. Studio > Toolbox > Creator Store > Audio. Search the words below. Prefer sounds whose creator is **Roblox** (licensed, free, nothing to upload).
2. Audition it in the Toolbox, right-click > Copy Asset ID.
3. Paste it into `src/StarterPlayer/StarterPlayerScripts/Client/GameSounds.luau` (game sounds) or `src/ReplicatedStorage/LihFolkSFX.luau` (UI sounds), replacing `REPLACE_ME` in that sound's `ids`. Sounds with 3 takes want 3 different ids (variations); one id three times also works.
4. Add `source = "Creator Store, Roblox-licensed, <asset name>"` to that layer and fill the table below.
5. Music: set `GameSounds.MusicId` (search: "upbeat happy game loop").

Never use an id you did not find yourself: old third-party ids often do not play.

| Sound | Bus | Takes | Search for | Id(s) | Source / licence |
|---|---|---|---|---|---|
| GolfSwing | SFX | 3 | golf club swing whoosh | | |
| GolfImpact | SFX | 3 | golf ball hit driver crack | | |
| GolfImpact | SFX | 2 | wood knock hit hollow | | |
| ChestFlyWhoosh | SFX | 1 | fast whoosh pass by long | | |
| CounterTick | SFX | 1 | ui tick soft counter | | |
| CounterTier | SFX | 1 | chime bell bright single | | |
| ChestThud | SFX | 2 | wooden crate drop thud heavy | | |
| ChestThud | SFX | 2 | coins drop scatter small | | |
| Heartbeat | SFX | 1 | heartbeat low single beat | | |
| ChestGrow | SFX | 1 | tension riser rumble build | | |
| ChestRattle | SFX | 3 | wooden chest lid rattle shake | | |
| ChestBurst | SFX | 1 | explosion boom magical burst | | |
| ChestBurst | SFX | 1 | wood splinter break crack | | |
| ChestBurst | SFX | 1 | magic sparkle shimmer reveal | | |
| GiantBoom | SFX | 1 | deep sub boom impact low | | |
| GoldShower | SFX | 1 | coins shower jackpot gold | | |
| DiamondShimmer | SFX | 1 | crystal glass shimmer chime | | |
| PetPop | SFX | 3 | cartoon pop cute | | |
| RevealSting | SFX | 1 | reward fanfare short sting | | |
| ReturnWhoosh | SFX | 1 | magic whoosh transition | | |
| PerfectSting | SFX | 1 | success ding perfect | | |
| LuckUsed | SFX | 1 | magic lucky sparkle chime | | |
| PracticePop | SFX | 3 | small pop bubble | | |
| PracticeHit | SFX | 3 | golf ball hit tock | | |
| NetTock | SFX | 3 | net catch soft thump | | |
| ComboChime | SFX | 1 | chime ascending note bright | | |
| LevelUp | SFX | 1 | level up fanfare game | | |
| StationUpgrade | SFX | 1 | power up upgrade epic | | |
| BoostAppear | SFX | 1 | whoosh pop appear | | |
| BoostClaim | SFX | 1 | electric power boost zap | | |
| GiftWhistle | SFX | 1 | falling whistle cartoon | | |
| GiftOpen | SFX | 1 | gift box open ribbon | | |
| DailyFlip | UI | 1 | card flip | | |
| Confetti | UI | 1 | confetti party popper | | |
| RewardFly | UI | 1 | magic whoosh short | | |
| CoinCount | UI | 1 | coin counter tick | | |
| WindowOpen | UI | 1 | ui pop open swoosh | | |
| WindowClose | UI | 1 | ui close swoosh | | |
| PetPlace | SFX | 2 | soft thump land | | |
| Announcement | UI | 1 | announcement fanfare horn | | |
| UIClick | UI | 3 | ui button click | | |
| UIHover | UI | 1 | ui hover tick soft | | |
| UIConfirm | UI | 1 | ui confirm positive | | |
| UIError | UI | 1 | ui error negative | | |
| CoinPickup | UI | 3 | coin pickup collect | | |

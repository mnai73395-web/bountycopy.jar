-- GameSounds: every game sound, on the LihFolkSFX module (client only, classic Sound API, buses).
--
-- NO SOUND IDS ARE FILLED IN YET. Each take is "rbxassetid://REPLACE_ME" and stays silent (one
-- warning per name) until you paste a real id. Find ids in Studio: Toolbox > Creator Store > Audio,
-- search the `search` words below, prefer creator "Roblox" (licensed, free, nothing to upload).
-- For each id you paste, also fill `source` (where it came from) and add a line to AUDIO_MANIFEST.md.
-- Never use an id you did not see in the Toolbox yourself: old third-party ids often do not play.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local SFX = require(ReplicatedStorage:WaitForChild("LihFolkSFX"))

local GameSounds = {}
GameSounds.SFX = SFX

local R = "rbxassetid://REPLACE_ME"
local function takes(n: number)
	return table.create(n, R)
end
local FIXED = NumberRange.new(1)

-- name -> definition. group: "SFX" (gameplay), "UI", "Music". All 2D: the camera is the listener and
-- these are the local player's own actions.
local DEFS = {
	-- swing cutscene
	GolfSwing = { group = "SFX", choke = true, layers = { { ids = takes(3), search = "golf club swing whoosh", volume = 0.5 } } },
	GolfImpact = { group = "SFX", priority = 4, layers = {
		{ ids = takes(3), search = "golf ball hit driver crack", volume = 0.7, peak = 0.004 },
		{ ids = takes(2), search = "wood knock hit hollow", volume = 0.35, pitch = NumberRange.new(0.9, 1.0) },
	} },
	ChestFlyWhoosh = { group = "SFX", layers = { { ids = takes(1), search = "fast whoosh pass by long", volume = 0.35 } } },
	CounterTick = { group = "SFX", cooldown = 0.03, maxInstances = 2, layers = { { ids = takes(1), search = "ui tick soft counter", volume = 0.12, pitch = FIXED } } },
	CounterTier = { group = "SFX", layers = { { ids = takes(1), search = "chime bell bright single", volume = 0.35, pitch = FIXED } } },
	ChestThud = { group = "SFX", priority = 4, layers = {
		{ ids = takes(2), search = "wooden crate drop thud heavy", volume = 0.7, peak = 0.004 },
		{ ids = takes(2), search = "coins drop scatter small", volume = 0.25, delay = 0.05 },
	} },
	Heartbeat = { group = "SFX", cooldown = 0.3, layers = { { ids = takes(1), search = "heartbeat low single beat", volume = 0.55, pitch = FIXED } } },
	ChestGrow = { group = "SFX", layers = { { ids = takes(1), search = "tension riser rumble build", volume = 0.45, pitch = FIXED } } },
	ChestRattle = { group = "SFX", layers = { { ids = takes(3), search = "wooden chest lid rattle shake", volume = 0.5 } } },
	ChestBurst = { group = "SFX", priority = 5, layers = {
		{ ids = takes(1), search = "explosion boom magical burst", volume = 0.75, peak = 0.01, pitch = FIXED },
		{ ids = takes(1), search = "wood splinter break crack", volume = 0.4 },
		{ ids = takes(1), search = "magic sparkle shimmer reveal", volume = 0.3, delay = 0.1, pitch = FIXED },
	} },
	GiantBoom = { group = "SFX", layers = { { ids = takes(1), search = "deep sub boom impact low", volume = 0.7, pitch = FIXED } } },
	GoldShower = { group = "SFX", layers = { { ids = takes(1), search = "coins shower jackpot gold", volume = 0.5, pitch = FIXED } } },
	DiamondShimmer = { group = "SFX", layers = { { ids = takes(1), search = "crystal glass shimmer chime", volume = 0.45, pitch = FIXED } } },
	PetPop = { group = "SFX", layers = { { ids = takes(3), search = "cartoon pop cute", volume = 0.45 } } },
	RevealSting = { group = "SFX", layers = { { ids = takes(1), search = "reward fanfare short sting", volume = 0.5, pitch = FIXED } } },
	ReturnWhoosh = { group = "SFX", layers = { { ids = takes(1), search = "magic whoosh transition", volume = 0.35, pitch = FIXED } } },
	PerfectSting = { group = "SFX", layers = { { ids = takes(1), search = "success ding perfect", volume = 0.45, pitch = FIXED } } },
	LuckUsed = { group = "SFX", layers = { { ids = takes(1), search = "magic lucky sparkle chime", volume = 0.4, pitch = FIXED } } },
	-- practice station
	PracticePop = { group = "SFX", cooldown = 0.05, layers = { { ids = takes(3), search = "small pop bubble", volume = 0.25 } } },
	PracticeHit = { group = "SFX", cooldown = 0.05, layers = { { ids = takes(3), search = "golf ball hit tock", volume = 0.45, peak = 0.003 } } },
	NetTock = { group = "SFX", cooldown = 0.05, layers = { { ids = takes(3), search = "net catch soft thump", volume = 0.35 } } },
	ComboChime = { group = "SFX", layers = { { ids = takes(1), search = "chime ascending note bright", volume = 0.35, pitch = FIXED } } },
	LevelUp = { group = "SFX", priority = 4, layers = { { ids = takes(1), search = "level up fanfare game", volume = 0.55, pitch = FIXED } } },
	StationUpgrade = { group = "SFX", priority = 4, layers = { { ids = takes(1), search = "power up upgrade epic", volume = 0.6, pitch = FIXED } } },
	BoostAppear = { group = "SFX", layers = { { ids = takes(1), search = "whoosh pop appear", volume = 0.4, pitch = FIXED } } },
	BoostClaim = { group = "SFX", layers = { { ids = takes(1), search = "electric power boost zap", volume = 0.5, pitch = FIXED } } },
	-- rewards
	GiftWhistle = { group = "SFX", layers = { { ids = takes(1), search = "falling whistle cartoon", volume = 0.45, pitch = FIXED } } },
	GiftOpen = { group = "SFX", layers = { { ids = takes(1), search = "gift box open ribbon", volume = 0.5, pitch = FIXED } } },
	DailyFlip = { group = "UI", layers = { { ids = takes(1), search = "card flip", volume = 0.45 } } },
	Confetti = { group = "UI", layers = { { ids = takes(1), search = "confetti party popper", volume = 0.45, pitch = FIXED } } },
	RewardFly = { group = "UI", layers = { { ids = takes(1), search = "magic whoosh short", volume = 0.3 } } },
	CoinCount = { group = "UI", cooldown = 0.06, maxInstances = 2, layers = { { ids = takes(1), search = "coin counter tick", volume = 0.2 } } },
	WindowOpen = { group = "UI", cooldown = 0.1, layers = { { ids = takes(1), search = "ui pop open swoosh", volume = 0.3 } } },
	WindowClose = { group = "UI", cooldown = 0.1, layers = { { ids = takes(1), search = "ui close swoosh", volume = 0.25 } } },
	PetPlace = { group = "SFX", layers = { { ids = takes(2), search = "soft thump land", volume = 0.4 } } },
	Announcement = { group = "UI", layers = { { ids = takes(1), search = "announcement fanfare horn", volume = 0.5, pitch = FIXED } } },
}

-- background music (one looped track, Music bus). Paste an id to turn it on.
GameSounds.MusicId = R
GameSounds.MusicSearch = "upbeat happy game loop"

for name, def in DEFS do
	SFX.register(name, def :: any)
end

----------------------------------------------------------------------------------------
-- playing
----------------------------------------------------------------------------------------
function GameSounds.play(name: string, options: any?)
	local ok, cancel = pcall(SFX.play, name, nil, options)
	return ok and cancel or function() end
end

-- counter chimes climb one step per tier (a semitone ladder, capped)
function GameSounds.tier(n: number)
	GameSounds.play("CounterTier", { pitch = 1.059 ^ math.min(n, 12) })
end

local heartbeatOn = false
function GameSounds.heartbeat(on: boolean)
	if on == heartbeatOn then
		return
	end
	heartbeatOn = on
	if on then
		task.spawn(function()
			while heartbeatOn do
				GameSounds.play("Heartbeat")
				task.wait(0.75)
			end
		end)
	end
end

-- music: a looped 2D sound on the Music bus; duck() lowers it for the black chest
local music: Sound? = nil
local function startMusic()
	if GameSounds.MusicId == R or music then
		return
	end
	local bus = SFX.getBus("Music")
	local s = Instance.new("Sound")
	s.Name = "GameMusic"
	s.SoundId = GameSounds.MusicId
	s.Looped = true
	s.Volume = 0.5
	s.SoundGroup = bus
	s.Parent = game:GetService("SoundService")
	s:Play()
	music = s
end

function GameSounds.duck(on: boolean)
	if music then
		game:GetService("TweenService"):Create(music, TweenInfo.new(on and 0.25 or 0.5), { Volume = on and 0.2 or 0.5 }):Play()
	end
end

-- settings sliders (0..100)
function GameSounds.setVolume(bus: string, slider: number)
	SFX.setBusVolume(bus, math.clamp(slider / 100, 0, 1))
end

----------------------------------------------------------------------------------------
-- global UI hooks: every kit button clicks, errors and money toasts have their sound
----------------------------------------------------------------------------------------
local function hookButton(b: Instance)
	if b:IsA("GuiButton") and b:GetAttribute("Pressable") and not b:GetAttribute("SoundHooked") then
		b:SetAttribute("SoundHooked", true)
		b.Activated:Connect(function()
			SFX.playUI("UIClick")
		end)
		b.MouseEnter:Connect(function()
			SFX.playUI("UIHover")
		end)
	end
end

function GameSounds.start()
	SFX.setupBuses()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, d in pg:GetDescendants() do
		hookButton(d)
	end
	pg.DescendantAdded:Connect(function(d)
		task.defer(hookButton, d)
	end)
	startMusic()
end

return GameSounds

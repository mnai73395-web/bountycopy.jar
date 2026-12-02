-- Practice: the golf practice station (prompt 1, sections 7.4 and 7.7.1; prompt 2, section 9).
-- The client sends PracticeStart / PracticeStop. The server hits once per swing interval, never
-- faster, does all the math and sends PracticeHit { power, xp, perfect, combo, level, leveledUp,
-- stationTier }. Practice gives Swing Power and XP only, never money.
-- Training boost: a server-made event every 20 s, one click inside the 5 s window (+0.3 s grace)
-- gives x2 power and XP for 8 s. The client can never create or extend a boost.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local P = require(Shared.Config.ProgressionConfig)
local E = require(Shared.Config.EngagementConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Remotes = require(Shared.Remotes)
local ModelLibrary = require(Shared.ModelLibrary)
local State = require(script.Parent.State)

local Practice = {}
Practice.onHit = Instance.new("BindableEvent") -- (player, hitInfo) for the tutorial
Practice.onBoostClicked = Instance.new("BindableEvent")

local MAX_DISTANCE = 12 -- stop if the player walks this far from the mat
local rng = Random.new()

local function stationMat(): BasePart?
	local map = workspace:FindFirstChild("Map")
	local station = map and map:FindFirstChild("GolfPracticeStation", true)
	local tee = station and station:FindFirstChild("TeeSpot")
	local pad = tee and tee:FindFirstChild("PromptPart")
	if pad and pad:IsA("BasePart") then
		return pad
	end
	return nil
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp and hrp:IsA("BasePart") and hrp or nil
end

function Practice.start(player: Player): boolean
	local s = State.sess(player)
	local data = State.get(player)
	if not data or s.practicing then
		return false
	end
	local mat, hrp = stationMat(), rootOf(player)
	if not mat or not hrp or (hrp.Position - mat.Position).Magnitude > MAX_DISTANCE + 4 then
		return false
	end
	s.practicing = true
	s.combo = 0
	s.nextHit = os.clock() + 0.6 -- enter animation
	s.boostEvent = nil
	local firstBoost = E.TrainingBoost.every
	if not data.tutorialDone and data.tutorialStep == 2 then
		firstBoost = TutorialConfig.steps[2].earlyBoostAfter or 8
	end
	s.nextBoostAt = os.clock() + firstBoost
	s.lastActive = os.clock()
	Remotes.event("PracticeState"):FireClient(player, true, mat.CFrame)
	State.dirty(player)
	return true
end

function Practice.stop(player: Player)
	local s = State.sess(player)
	if not s.practicing then
		return
	end
	s.practicing = false
	s.boostEvent = nil
	s.boostUntil = nil -- stopping ends the boost
	Remotes.event("PracticeState"):FireClient(player, false)
	State.dirty(player)
end

local function hit(player: Player, data: any, s: any)
	local level = data.practiceLevel
	local mult = State.trainingMultiplier(player)
	local power = P.powerPerHit(level) * mult
	local xp = P.xpPerHit(level) * mult
	local perfect = rng:NextNumber() < P.bullseyeChance(level)
	if perfect then
		s.combo = math.min((s.combo or 0) + 1, P.maxCombo)
		local m = P.bullseyeMultiplier(s.combo)
		power = math.floor(power * m + 0.5)
	else
		s.combo = 0
	end
	data.swingPower += power
	data.practiceXp += xp
	local leveledUp = false
	local oldTier = ModelLibrary.Station.lookForLevel(level).tier
	while data.practiceXp >= P.xpNeeded(data.practiceLevel) do
		data.practiceXp -= P.xpNeeded(data.practiceLevel)
		data.practiceLevel += 1
		leveledUp = true
	end
	local tier = ModelLibrary.Station.lookForLevel(data.practiceLevel).tier
	local info = {
		power = power,
		xp = xp,
		perfect = perfect,
		combo = s.combo,
		level = data.practiceLevel,
		leveledUp = leveledUp,
		stationTier = tier,
		upgraded = tier > oldTier,
		boosted = mult > 1,
	}
	Remotes.event("PracticeHit"):FireClient(player, info)
	Practice.onHit:Fire(player, info)
	s.lastActive = os.clock()
	State.dirty(player)
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local s = State.session[player]
		local data = State.get(player)
		if s and data and s.practicing then
			local mat, hrp = stationMat(), rootOf(player)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not mat or not hrp or not hum or hum.Health <= 0 or (hrp.Position - mat.Position).Magnitude > MAX_DISTANCE + 4 then
				Practice.stop(player)
				continue
			end
			if now >= (s.nextHit or 0) then
				s.nextHit = now + P.swingInterval(data.practiceLevel)
				hit(player, data, s)
			end
			-- boost offers
			if s.boostEvent and now > s.boostEvent.t + E.TrainingBoost.window + E.TrainingBoost.grace then
				s.boostEvent = nil -- missed
			end
			if now >= (s.nextBoostAt or math.huge) then
				s.nextBoostAt = now + E.TrainingBoost.every
				local id = tostring(math.floor(now * 1000)) .. "-" .. rng:NextInteger(100, 999)
				s.boostEvent = { id = id, t = now }
				Remotes.event("BoostOffer"):FireClient(player, id, E.TrainingBoost.window)
			end
		end
	end
end)

Remotes.event("PracticeStart").OnServerEvent:Connect(function(player)
	if State.rateLimit(player, "PracticeStart", 0.5) then
		Practice.start(player)
	end
end)
Remotes.event("PracticeStop").OnServerEvent:Connect(function(player)
	Practice.stop(player)
end)
Remotes.event("BoostClick").OnServerEvent:Connect(function(player, id)
	local s = State.session[player]
	if not s or not s.practicing or type(id) ~= "string" then
		return
	end
	local ev = s.boostEvent
	if not ev or ev.id ~= id then
		return
	end
	if os.clock() - ev.t > E.TrainingBoost.window + E.TrainingBoost.grace then
		return
	end
	s.boostEvent = nil -- one click per event
	s.boostUntil = os.clock() + E.TrainingBoost.duration -- refreshes, never stacks
	Remotes.event("BoostState"):FireClient(player, E.TrainingBoost.duration, E.TrainingBoost.multiplier)
	Practice.onBoostClicked:Fire(player)
	State.dirty(player)
end)

Players.PlayerRemoving:Connect(function(player)
	local s = State.session[player]
	if s then
		s.practicing = false
	end
end)

return Practice

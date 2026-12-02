-- State: loaded profiles, the view each client sees, and helpers every service shares.
-- Only the server changes data. After a change call State.dirty(player); the view is sent
-- to that client at most every 0.2 s (StateChanged).

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local P = require(Shared.Config.ProgressionConfig)
local E = require(Shared.Config.EngagementConfig)
local OfflineConfig = require(Shared.Config.OfflineConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Catalog = require(Shared.PetCatalog)
local Remotes = require(Shared.Remotes)

local State = {}

State.profiles = {} :: { [Player]: any }
State.session = {} :: { [Player]: any } -- not saved: practice, friends, passes, timers
local dirtySet: { [Player]: boolean } = {}

function State.get(player: Player): any?
	return State.profiles[player]
end

function State.sess(player: Player): any
	local s = State.session[player]
	if not s then
		s = { friends = {}, passes = {}, practicing = false, lastActive = 0, joinedAt = os.clock() }
		State.session[player] = s
	end
	return s
end

function State.dirty(player: Player)
	dirtySet[player] = true
end

function State.utcDay(t: number?): number
	return math.floor((t or os.time()) / 86400)
end

----------------------------------------------------------------------------------------
-- Inventory helpers
----------------------------------------------------------------------------------------
function State.findPet(data: any, uid: string): (any?, number?)
	for i, rec in data.inventory do
		if rec.uid == uid then
			return rec, i
		end
	end
	return nil, nil
end

function State.inPen(data: any, uid: string): boolean
	return table.find(data.pen, uid) ~= nil
end

function State.backpackCount(data: any): number
	-- the backpack holds pets that are not standing in the pen
	return #data.inventory - #data.pen
end

function State.backpackFull(data: any): boolean
	return State.backpackCount(data) >= P.backpackSize
end

-- Adds a pet record to the backpack. Returns the record, or nil when the backpack is full.
function State.addPet(player: Player, petId: number, variant: any?, source: string?): any?
	local data = State.get(player)
	if not data or State.backpackFull(data) then
		return nil
	end
	variant = variant or {}
	local rec = {
		uid = HttpService:GenerateGUID(false),
		petId = petId,
		giant = variant.giant == true,
		gold = variant.gold == true and not variant.diamond,
		diamond = variant.diamond == true,
		obtainedAt = os.time(),
		locked = false,
		new = true,
	}
	table.insert(data.inventory, rec)
	local d = data.discovered[tostring(petId)] or {}
	d.normal = true
	if rec.giant then
		d.giant = true
	end
	if rec.gold then
		d.gold = true
	end
	if rec.diamond then
		d.diamond = true
	end
	data.discovered[tostring(petId)] = d
	data.stats.mostAnimals = math.max(data.stats.mostAnimals or 0, #data.inventory)
	data.stats.luckiestN = math.max(data.stats.luckiestN or 0, Catalog.finalOdds(rec))
	State.dirty(player)
	return rec
end

----------------------------------------------------------------------------------------
-- Multipliers (server-side only)
----------------------------------------------------------------------------------------
function State.friendCount(player: Player): number
	local n = 0
	for _ in State.sess(player).friends do
		n += 1
	end
	return math.min(n, E.FriendBonus.maxFriends)
end

function State.friendBonus(player: Player): number
	return State.friendCount(player) * E.FriendBonus.perFriend
end

function State.ownsPass(player: Player, key: string): boolean
	return State.sess(player).passes[key] == true
end

-- permanent multipliers only (used for the offline snapshot too)
function State.permanentCashMultiplier(player: Player): number
	local m = 1
	if State.ownsPass(player, "DoubleCash") then
		m *= 2
	end
	-- world trail bonuses arrive with the Index rewards (phase 3)
	return m
end

function State.cashMultiplier(player: Player): number
	local friend = 0
	local mode = E.FriendBonus.mode
	if mode == "money" or mode == "both" then
		friend = State.friendBonus(player)
	end
	-- friend bonus is added up first, then multiplied with other boosts
	return (1 + friend) * State.permanentCashMultiplier(player)
end

function State.penIncomeBase(data: any): number
	local sum = 0
	for _, uid in data.pen do
		local rec = State.findPet(data, uid)
		if rec then
			sum += Catalog.incomePerSec(rec)
		end
	end
	return sum
end

function State.incomePerSec(player: Player): number
	local data = State.get(player)
	if not data then
		return 0
	end
	return State.penIncomeBase(data) * State.cashMultiplier(player)
end

function State.trainingMultiplier(player: Player): number
	local data = State.get(player)
	local m = 1
	if State.ownsPass(player, "DoubleTraining") then
		m *= 2
	end
	local s = State.sess(player)
	if s.boostUntil and os.clock() < s.boostUntil then
		m *= E.TrainingBoost.multiplier
	end
	if data and os.time() < (data.boosts.trainingUntil or 0) then
		m *= 2
	end
	return m
end

----------------------------------------------------------------------------------------
-- The view a client sees (no secrets: it only displays this)
----------------------------------------------------------------------------------------
local function petView(data: any, rec: any)
	local pet = Catalog.get(rec.petId)
	return {
		uid = rec.uid,
		petId = rec.petId,
		name = pet and pet.name or "?",
		world = pet and pet.world or 1,
		rarity = pet and Catalog.rarityName(pet.tier) or "Common",
		tier = pet and pet.tier or 1,
		giant = rec.giant,
		gold = rec.gold,
		diamond = rec.diamond,
		variant = Catalog.variantWords(rec),
		income = Catalog.incomePerSec(rec),
		odds = Catalog.finalOdds(rec),
		weightKg = (pet and pet.weightKg or 1) * (rec.giant and 2 or 1),
		locked = rec.locked,
		new = rec.new,
		inPen = State.inPen(data, rec.uid),
	}
end

function State.view(player: Player)
	local data = State.get(player)
	if not data then
		return nil
	end
	local s = State.sess(player)
	local inventory = {}
	for _, rec in data.inventory do
		table.insert(inventory, petView(data, rec))
	end
	local level = data.practiceLevel
	local today = State.utcDay()
	local canClaimDaily = data.lastDailyDay ~= today
	local nextDay = 1
	if data.lastDailyDay == today - 1 or data.lastDailyDay == today then
		nextDay = (data.dailyStreak % 7) + 1
		if data.lastDailyDay == today then
			nextDay = data.dailyStreak
		end
	end
	local discoveredCount = 0
	for _ in data.discovered do
		discoveredCount += 1
	end
	return {
		money = data.money,
		swingPower = data.swingPower,
		practiceLevel = level,
		practiceXp = data.practiceXp,
		xpNeeded = P.xpNeeded(level),
		powerPerHit = P.powerPerHit(level),
		inventory = inventory,
		penCount = #data.pen,
		penCapacity = P.penCapacity(level),
		backpackCount = State.backpackCount(data),
		backpackSize = P.backpackSize,
		chestsOwned = data.chestsOwned,
		equippedChest = data.equippedChest,
		luckCharges = data.luckCharges,
		extraSwings = data.extraSwings,
		sliderFraction = data.sliderFraction,
		incomePerSec = State.incomePerSec(player),
		offlinePerHour = State.penIncomeBase(data) * State.permanentCashMultiplier(player) * OfflineConfig.rate * 3600,
		landingWorld = P.landingWorld(data.swingPower * data.sliderFraction),
		discoveredCount = discoveredCount,
		petTotal = Catalog.count(),
		discovered = data.discovered,
		daily = { streak = data.dailyStreak, canClaim = canClaimDaily, nextDay = canClaimDaily and nextDay or data.dailyStreak },
		freePet = { seconds = data.activePlaySeconds, needed = E.FreePet.minutesToUnlock * 60, claimed = data.freePetClaimed },
		tutorial = { step = data.tutorialStep, done = data.tutorialDone },
		friends = { count = State.friendCount(player), bonus = State.friendBonus(player), mode = E.FriendBonus.mode },
		boostUntil = math.max(0, (s.boostUntil or 0) - os.clock()),
		trainingBoostSeconds = math.max(0, (data.boosts.trainingUntil or 0) - os.time()),
		luckBoostSeconds = math.max(0, (data.boosts.luckUntil or 0) - os.time()),
		passes = s.passes,
		luckHitMultiplier = ProductConfig.LuckHit.luckMultiplier,
		practicing = s.practicing,
		pendingRewards = #data.pendingRewards,
	}
end

local stateChanged = Remotes.event("StateChanged")
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	for player in dirtySet do
		dirtySet[player] = nil
		if player.Parent and State.get(player) then
			stateChanged:FireClient(player, State.view(player))
		end
	end
end)

Remotes.func("GetState").OnServerInvoke = function(player)
	-- the client may ask before the profile is loaded; it waits for StateChanged then
	return State.view(player)
end

-- Simple per-player rate limit for client requests: true if allowed.
local lastCall: { [Player]: { [string]: number } } = {}
function State.rateLimit(player: Player, key: string, minInterval: number): boolean
	local t = lastCall[player]
	if not t then
		t = {}
		lastCall[player] = t
	end
	local now = os.clock()
	if t[key] and now - t[key] < minInterval then
		return false
	end
	t[key] = now
	return true
end

function State.cleanup(player: Player)
	State.profiles[player] = nil
	State.session[player] = nil
	dirtySet[player] = nil
	lastCall[player] = nil
end

function State.toast(player: Player, text: string, kind: string?)
	Remotes.event("Toast"):FireClient(player, text, kind)
end

return State

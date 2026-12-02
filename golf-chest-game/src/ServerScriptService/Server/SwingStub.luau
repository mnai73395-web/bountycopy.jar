-- SwingStub: PHASE 2 STAND-IN for the lucky system (prompt 3), so a swing already gives a pet.
-- It follows prompt 3's formulas (landing world, luck weights, independent variants, finalN)
-- on the stand-in catalog. Phase 3 replaces this file with LuckySystem (500 pets, OddsCounter,
-- logging, announcements); the remote contract (RequestSwing -> SwingResult) stays the same.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local P = require(Shared.Config.ProgressionConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local E = require(Shared.Config.EngagementConfig)
local Catalog = require(Shared.PetCatalog)
local Remotes = require(Shared.Remotes)
local State = require(script.Parent.State)

local Swing = {}
Swing.onSwing = Instance.new("BindableEvent")

local MAX_LUCK = 10000
local COOLDOWN = 3

local rngs: { [Player]: Random } = {}
local function rngFor(player: Player): Random
	if not rngs[player] then
		rngs[player] = Random.new(math.floor(os.clock() * 1e6) + math.floor(tick()) + player.UserId)
	end
	return rngs[player]
end

local function rollPet(rng: Random, world: number, luck: number, maxTier: number?)
	local pool = Catalog.byWorld(world)
	local weights, total = {}, 0
	for i, pet in pool do
		local w = 0
		if not maxTier or pet.tier <= maxTier then
			w = (1 / pet.baseOdds) * luck ^ (pet.tier / 14)
		end
		weights[i] = w
		total += w
	end
	local r = rng:NextNumber() * total
	for i, pet in pool do
		r -= weights[i]
		if r <= 0 then
			return pet
		end
	end
	return pool[#pool]
end

local function rollVariants(rng: Random, luck: number)
	local function chance(odds)
		return math.min(0.5, (1 / odds) * luck ^ 0.5)
	end
	local v = {
		giant = rng:NextNumber() < chance(25),
		gold = rng:NextNumber() < chance(100),
		diamond = rng:NextNumber() < chance(1000),
	}
	if v.diamond then
		v.gold = false -- Gold and Diamond never combine: Diamond wins
	end
	return v
end

local function finalN(pet, v): number
	local n = pet.baseOdds
	if v.giant then
		n *= 25
	end
	if v.diamond then
		n *= 1000
	elseif v.gold then
		n *= 100
	end
	return n
end

-- free pets: luck fixed at 1, max tier Epic (start) or Legendary (daily7)
function Swing.rollFreePet(player: Player, source: string)
	local data = State.get(player)
	if not data then
		return nil
	end
	local rng = rngFor(player)
	local world = P.landingWorld(data.swingPower)
	local pet = rollPet(rng, world, 1, source == "daily7" and 5 or 4)
	local v = rollVariants(rng, 1)
	return { petId = pet.id, variant = v, finalN = finalN(pet, v) }
end

function Swing.rollSwing(player: Player, sliderFraction: number, bonusPower: number)
	local data = State.get(player)
	local s = State.sess(player)
	if not data then
		return nil
	end
	if type(sliderFraction) ~= "number" or sliderFraction ~= sliderFraction or type(bonusPower) ~= "number" or bonusPower ~= bonusPower then
		return nil
	end
	if os.clock() - (s.lastSwing or 0) < COOLDOWN then
		return nil
	end
	if State.backpackFull(data) then
		State.toast(player, "FULL", "error")
		return nil
	end
	s.lastSwing = os.clock()
	bonusPower = math.clamp(math.floor(bonusPower), 0, 20)
	local effective = data.swingPower * math.clamp(sliderFraction, 0, 1) + bonusPower
	local world = P.landingWorld(effective)
	local luck = P.chestLuck(tonumber(data.equippedChest) or 1)
	if os.time() < (data.boosts.luckUntil or 0) then
		luck *= data.boosts.luckMultiplier or 2
	end
	local mode = E.FriendBonus.mode
	if mode == "luck" or mode == "both" then
		luck *= 1 + State.friendBonus(player)
	end
	local usedLuckHit = false
	if data.luckCharges > 0 then
		data.luckCharges -= 1
		luck *= ProductConfig.LuckHit.luckMultiplier
		usedLuckHit = true
	end
	luck = math.min(luck, MAX_LUCK)
	local rng = rngFor(player)
	local pet = rollPet(rng, world, luck)
	local v = rollVariants(rng, luck)
	local rec = State.addPet(player, pet.id, v, "swing")
	if not rec then
		return nil
	end
	local n = finalN(pet, v)
	local result = {
		bonusPower = bonusPower,
		worldIndex = world,
		pet = { uid = rec.uid, id = pet.id, name = pet.name, variant = v, weightKg = pet.weightKg * (v.giant and 2 or 1), incomePerSec = Catalog.incomePerSec(rec) },
		oddsDenominator = n,
		counterMode = n < 100 and "none" or (n < 10000 and "short" or "full"),
		counterKeyframes = nil, -- OddsCounter arrives with phase 3
		usedLuckHit = usedLuckHit,
		source = "swing",
	}
	-- the pet is already in the saved data before the cutscene starts
	Remotes.event("SwingResult"):FireClient(player, result)
	Swing.onSwing:Fire(player, result)
	return result
end

Remotes.event("RequestSwing").OnServerEvent:Connect(function(player, sliderFraction, bonusPower)
	if type(sliderFraction) ~= "number" or type(bonusPower) ~= "number" then
		return
	end
	Swing.rollSwing(player, sliderFraction, bonusPower)
end)

game:GetService("Players").PlayerRemoving:Connect(function(p)
	rngs[p] = nil
end)

return Swing

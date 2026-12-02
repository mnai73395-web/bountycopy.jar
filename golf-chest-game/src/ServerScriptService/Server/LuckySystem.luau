-- LuckySystem (prompt 3): server-only rolls. The client can only request a swing; it never sends
-- worlds, odds, luck or results. All randomness happens here.
--   luck = chestLuck * playerLuckBoost * friendLuck * luckHit, capped at maxLuck
--   pet weight in the landing world: w_i = (1 / baseOdds_i) * luck ^ (tier_i / 14)
--   variant chance: min(0.5, (1 / variantOdds) * luck ^ 0.5), independent; Diamond beats Gold
--   finalN = baseOdds * 25 (giant) * 100 (gold) * 1000 (diamond); the displayed odds are always base

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage.Shared
local L = require(Shared.Config.LuckyConfig)
local P = require(Shared.Config.ProgressionConfig)
local E = require(Shared.Config.EngagementConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Catalog = require(Shared.PetCatalog)
local OddsCounter = require(Shared.OddsCounter)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

local Lucky = {}
Lucky.onSwing = Instance.new("BindableEvent") -- (player, result)
Lucky.log = {} -- rare openings: { userId, petId, variant, finalN, time }

-- injected by Main (keeps this module testable without the map or the data layer)
Lucky.State = nil :: any

----------------------------------------------------------------------------------------
-- pure helpers (used by the tests too)
----------------------------------------------------------------------------------------
function Lucky.newRng(userId: number?): Random
	return Random.new(math.floor((os.clock() * 1e6) % 1e9) + math.floor(tick() % 1e6) + (userId or 0))
end

-- cumulative weights of a world's pets at a luck value (optionally capped tier)
function Lucky.weights(world: number, luck: number, maxTier: number?)
	local pool = Catalog.byWorld(world)
	local cum, total = table.create(#pool), 0
	for i, pet in pool do
		local w = 0
		if not maxTier or pet.tier <= maxTier then
			w = (1 / pet.baseOdds) * luck ^ (pet.tier / 14)
		end
		total += w
		cum[i] = total
	end
	return pool, cum, total
end

function Lucky.pick(pool: { any }, cum: { number }, total: number, rng: Random)
	local r = rng:NextNumber() * total
	local lo, hi = 1, #cum
	while lo < hi do
		local mid = (lo + hi) // 2
		if cum[mid] < r then
			lo = mid + 1
		else
			hi = mid
		end
	end
	return pool[lo]
end

function Lucky.rollPet(rng: Random, world: number, luck: number, maxTier: number?)
	local pool, cum, total = Lucky.weights(world, luck, maxTier)
	return Lucky.pick(pool, cum, total, rng)
end

function Lucky.variantChance(odds: number, luck: number): number
	return math.min(L.variantChanceCap, (1 / odds) * luck ^ 0.5)
end

function Lucky.rollVariants(rng: Random, luck: number)
	local V = L.Variants
	local v = {
		giant = rng:NextNumber() < Lucky.variantChance(V.giant.odds, luck),
		gold = rng:NextNumber() < Lucky.variantChance(V.gold.odds, luck),
		diamond = rng:NextNumber() < Lucky.variantChance(V.diamond.odds, luck),
	}
	if v.diamond then
		v.gold = false -- Gold and Diamond never combine: Diamond wins
	end
	return v
end

function Lucky.finalN(pet: any, v: any): number
	local V = L.Variants
	local n = pet.baseOdds
	if v.giant then
		n *= V.giant.odds
	end
	if v.diamond then
		n *= V.diamond.odds
	elseif v.gold then
		n *= V.gold.odds
	end
	return n
end

function Lucky.variantWords(v: any): string
	local words = {}
	if v.giant then
		table.insert(words, "GIANT")
	end
	if v.diamond then
		table.insert(words, "DIAMOND")
	elseif v.gold then
		table.insert(words, "GOLD")
	end
	return table.concat(words, " ")
end

-- landing world: highest k with swingPower + bonusPower >= T[k]; the slider lowers MAX
function Lucky.landingWorld(swingPower: number, sliderFraction: number, bonusPower: number): number
	local effective = swingPower * math.clamp(sliderFraction, 0, 1) + bonusPower
	return P.landingWorld(effective, false)
end

----------------------------------------------------------------------------------------
-- per-player state
----------------------------------------------------------------------------------------
local rngs: { [Player]: Random } = {}
local function rngFor(player: Player): Random
	local r = rngs[player]
	if not r then
		r = Lucky.newRng(player.UserId)
		rngs[player] = r
	end
	return r
end
Players.PlayerRemoving:Connect(function(p)
	rngs[p] = nil
end)

local function playerLuck(player: Player, data: any): number
	local State = Lucky.State
	local chestLuck = P.chestLuck(tonumber(data.equippedChest) or 1)
	local boost = 1
	if os.time() < (data.boosts.luckUntil or 0) then
		boost *= data.boosts.luckMultiplier or 2
	end
	local friendLuck = 1
	local mode = E.FriendBonus.mode
	if mode == "luck" or mode == "both" then
		friendLuck = 1 + State.friendBonus(player)
	end
	return chestLuck * boost * friendLuck
end

local function announce(player: Player, pet: any, v: any, n: number)
	table.insert(Lucky.log, { userId = player.UserId, petId = pet.id, variant = Lucky.variantWords(v), finalN = n, time = os.time() })
	print(string.format("[LuckySystem] RARE %s (%d) opened %s %s %s", player.Name, player.UserId, Lucky.variantWords(v), pet.name, Format.odds(n)))
	Remotes.event("Announcement"):FireAllClients({
		player = player.DisplayName,
		variant = Lucky.variantWords(v),
		pet = pet.name,
		odds = n,
	})
end

local function payload(rec: any, pet: any, v: any, world: number, bonusPower: number, source: string)
	local n = Lucky.finalN(pet, v)
	local seq = OddsCounter.sequence(n)
	return {
		source = source,
		bonusPower = bonusPower,
		worldIndex = world,
		pet = {
			uid = rec.uid,
			id = pet.id,
			name = pet.name,
			variant = { giant = v.giant, gold = v.gold, diamond = v.diamond },
			weightKg = pet.weightKg * (v.giant and 2 or 1),
			incomePerSec = Catalog.incomePerSec(rec),
		},
		oddsDenominator = n,
		counterMode = seq.mode,
		counterKeyframes = seq.keyframes,
	}
end

----------------------------------------------------------------------------------------
-- Task 7: the swing
----------------------------------------------------------------------------------------
function Lucky.rollSwing(player: Player, sliderFraction: any, bonusPower: any)
	local State = Lucky.State
	local data = State.get(player)
	local s = State.sess(player)
	if not data then
		return nil
	end
	if type(sliderFraction) ~= "number" or sliderFraction ~= sliderFraction or type(bonusPower) ~= "number" or bonusPower ~= bonusPower then
		return nil
	end
	if os.clock() - (s.lastSwing or 0) < L.swingCooldown then
		return nil
	end
	if State.backpackFull(data) then
		State.toast(player, "FULL", "error")
		return nil
	end
	s.lastSwing = os.clock()
	bonusPower = math.clamp(math.floor(bonusPower), 0, L.bonusPowerMax)
	local world = Lucky.landingWorld(data.swingPower, sliderFraction, bonusPower)
	local luck = playerLuck(player, data)
	local usedLuckHit = false
	if data.luckCharges > 0 then
		data.luckCharges -= 1 -- this swing only
		luck *= ProductConfig.LuckHit.luckMultiplier
		usedLuckHit = true
	end
	luck = math.min(luck, L.maxLuck)
	local rng = rngFor(player)
	local pet = Lucky.rollPet(rng, world, luck)
	local v = Lucky.rollVariants(rng, luck)
	local rec = State.addPet(player, pet.id, v, "swing")
	if not rec then
		return nil
	end
	local result = payload(rec, pet, v, world, bonusPower, "swing")
	result.usedLuckHit = usedLuckHit
	if result.oddsDenominator >= L.announceAt then
		announce(player, pet, v, result.oddsDenominator)
	end
	-- the pet is already in the player's data before the cutscene starts; save soon after
	if Lucky.saveSoon then
		Lucky.saveSoon(player)
	end
	Remotes.event("SwingResult"):FireClient(player, result)
	Lucky.onSwing:Fire(player, result)
	return result
end

----------------------------------------------------------------------------------------
-- Task 10: free pets (luck fixed at 1, tier capped, never Luck Hit)
----------------------------------------------------------------------------------------
function Lucky.rollFreePet(player: Player, source: string)
	local State = Lucky.State
	local data = State.get(player)
	if not data then
		return nil
	end
	local rng = rngFor(player)
	local world = P.landingWorld(data.swingPower, false)
	local maxTier = L.FreePetMaxTier[source] or 4
	local pet = Lucky.rollPet(rng, world, 1, maxTier)
	local v = Lucky.rollVariants(rng, 1)
	local n = Lucky.finalN(pet, v)
	if n >= L.announceAt then
		announce(player, pet, v, n)
	end
	return { petId = pet.id, variant = v, finalN = n, worldIndex = world, source = source }
end

-- builds the full payload for a delivered free pet (same shape as a swing, plus source)
function Lucky.freePetPayload(rec: any, roll: any)
	local pet = Catalog.get(roll.petId)
	return payload(rec, pet, roll.variant, roll.worldIndex or pet.world, 0, roll.source)
end

Remotes.event("RequestSwing").OnServerEvent:Connect(function(player, sliderFraction, bonusPower)
	if type(sliderFraction) ~= "number" or type(bonusPower) ~= "number" then
		return
	end
	if Lucky.State then
		Lucky.rollSwing(player, sliderFraction, bonusPower)
	end
end)

return Lucky

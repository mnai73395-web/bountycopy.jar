-- PetCatalog: the one place game code reads pet data from.
-- PHASE 2 STAND-IN: a small generated list (8 pets per world) so the money loop, pens and
-- inventory can be played now. Phase 3 (03_lucky_system_prompt) replaces `pets` with the
-- generated 500-pet module; the API below stays the same.

local ProgressionConfig = require(script.Parent.Config.ProgressionConfig)

local Catalog = {}

Catalog.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine", "Celestial", "Eternal", "Cosmic", "Supreme", "Sovereign", "Astral" }

local pets = {}
do
	local id = 0
	local odds = { 2, 3, 6, 10, 25, 80, 400, 2500 } -- tiers 1,1,2,2,3,4,5,6 (rough stand-in)
	local tiers = { 1, 1, 2, 2, 3, 4, 5, 6 }
	for world = 1, 14 do
		for i = 1, #odds do
			id += 1
			local maxTier = math.min(14, 3 + world)
			local tier = math.min(tiers[i], maxTier)
			pets[id] = {
				id = id,
				name = "Pet " .. id,
				world = world,
				tier = tier,
				baseOdds = odds[i],
				baseIncome = ProgressionConfig.petBaseIncome(odds[i], world),
				weightKg = 2 + i,
			}
		end
	end
end

Catalog.pets = pets

function Catalog.get(id: number)
	return Catalog.pets[id]
end

function Catalog.count(): number
	return #Catalog.pets
end

function Catalog.byWorld(world: number)
	local list = {}
	for _, p in Catalog.pets do
		if p.world == world then
			table.insert(list, p)
		end
	end
	return list
end

function Catalog.rarityName(tier: number): string
	return Catalog.Rarities[math.clamp(tier, 1, #Catalog.Rarities)]
end

-- income per second of one inventory record (base income x variant multipliers)
function Catalog.incomePerSec(record): number
	local pet = Catalog.get(record.petId)
	if not pet then
		return 0
	end
	local m = 1
	local v = ProgressionConfig.variantIncome
	if record.giant then
		m *= v.giant
	end
	if record.diamond then
		m *= v.diamond
	elseif record.gold then
		m *= v.gold
	end
	return pet.baseIncome * m
end

function Catalog.variantWords(record): string
	local words = {}
	if record.giant then
		table.insert(words, "GIANT")
	end
	if record.diamond then
		table.insert(words, "DIAMOND")
	elseif record.gold then
		table.insert(words, "GOLD")
	end
	return table.concat(words, " ")
end

-- final odds shown to the player: base odds x variant odds
function Catalog.finalOdds(record): number
	local pet = Catalog.get(record.petId)
	local n = pet and pet.baseOdds or 1
	if record.giant then
		n *= 25
	end
	if record.diamond then
		n *= 1000
	elseif record.gold then
		n *= 100
	end
	return n
end

return Catalog

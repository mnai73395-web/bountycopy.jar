-- PetCatalog: the one place game code reads pet data from (the 500 generated pets in Pets.luau,
-- prompt 3 Task 2). Regenerate with tools/generate_pets.py.

local LuckyConfig = require(script.Parent.Config.LuckyConfig)
local pets = require(script.Parent.Pets)

local Catalog = {}

Catalog.Rarities = {}
for i, t in LuckyConfig.Tiers do
	Catalog.Rarities[i] = t.name
end

local byWorld: { [number]: { any } } = {}
for _, p in pets do
	byWorld[p.world] = byWorld[p.world] or {}
	table.insert(byWorld[p.world], p)
end

Catalog.pets = pets

function Catalog.get(id: number)
	return Catalog.pets[id]
end

function Catalog.count(): number
	return #Catalog.pets
end

function Catalog.byWorld(world: number)
	return byWorld[world] or {}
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
	local v = { giant = LuckyConfig.Variants.giant.income, gold = LuckyConfig.Variants.gold.income, diamond = LuckyConfig.Variants.diamond.income }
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
	local V = LuckyConfig.Variants
	if record.giant then
		n *= V.giant.odds
	end
	if record.diamond then
		n *= V.diamond.odds
	elseif record.gold then
		n *= V.gold.odds
	end
	return n
end

return Catalog

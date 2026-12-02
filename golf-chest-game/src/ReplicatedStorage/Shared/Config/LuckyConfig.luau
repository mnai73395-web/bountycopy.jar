-- LuckyConfig (prompt 3): every number of the lucky system in one place.

local L = {}

L.Worlds = { "Savanna", "Ocean", "Taiga", "Desert", "Volcano", "Hell", "Mythical Paradise", "Shadow Realm", "Harvest Fields", "Phantom Harbor", "Nuclear Wasteland", "Cursed Carnival", "Starfall Heights", "Frozen" }
L.EventWorld = 14 -- Frozen: limited, only reachable with an event chest

-- 14 tiers with the base odds range (the N of 1 in N)
L.Tiers = {
	{ name = "Common", min = 2, max = 4 },
	{ name = "Uncommon", min = 5, max = 12 },
	{ name = "Rare", min = 15, max = 40 },
	{ name = "Epic", min = 50, max = 150 },
	{ name = "Legendary", min = 200, max = 800 },
	{ name = "Mythic", min = 1000, max = 5000 },
	{ name = "Secret", min = 10000, max = 50000 },
	{ name = "Divine", min = 100000, max = 500000 },
	{ name = "Celestial", min = 1e6, max = 5e6 },
	{ name = "Eternal", min = 1e7, max = 5e7 },
	{ name = "Cosmic", min = 1e8, max = 5e8 },
	{ name = "Supreme", min = 1e9, max = 5e9 },
	{ name = "Sovereign", min = 1e10, max = 5e10 },
	{ name = "Astral", min = 1e11, max = 1e12 },
}

function L.maxTier(worldIndex: number): number
	return math.min(14, 3 + worldIndex)
end

-- variants roll independently; Gold and Diamond never combine (Diamond wins)
L.Variants = {
	giant = { odds = 25, income = 3, size = 2.0 },
	gold = { odds = 100, income = 5, size = 1.0 },
	diamond = { odds = 1000, income = 15, size = 1.0 },
}
L.variantChanceCap = 0.5

L.maxLuck = 10000

-- chests: chest k has luck 1.8^(k-1); chest 1 is the free starter
L.ChestNames = { "Golf Treasure Chest", "Chest 2", "Chest 3", "Chest 4", "Chest 5", "Chest 6", "Chest 7", "Chest 8", "Chest 9", "Chest 10" }

L.swingCooldown = 3
L.bonusPowerMax = 20

-- free pets (Task 10): luck fixed at 1, capped tier
L.FreePetMaxTier = { start = 4, daily7 = 5 } -- Epic, Legendary

-- openings at or above this are logged and announced to the whole server
L.announceAt = 1e6

-- odds counter (Task 6)
L.Counter = {
	shortFrom = 100,
	fullFrom = 10000,
	stepSeconds = 0.125, -- stage 1: 1..10, one whole number per 0.125 s
	shortSeconds = 2.5,
	holdSeconds = 0.5,
	fps = 30,
	minLogSeconds = 2,
	maxLogSeconds = 10,
}

return L

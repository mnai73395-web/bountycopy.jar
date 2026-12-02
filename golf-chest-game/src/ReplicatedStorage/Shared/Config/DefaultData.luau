-- DefaultData (prompt 1, section 7.0): a brand-new player has zero of everything.
return {
	version = 1,
	money = 0,
	swingPower = 0,
	practiceLevel = 0,
	practiceXp = 0,
	inventory = {}, -- { uid, petId, giant, gold, diamond, obtainedAt, locked }
	pen = {}, -- list of uids standing in the pen
	discovered = {}, -- [petId] = { normal = true, giant = true, gold = true, diamond = true }
	chestsOwned = { ["1"] = true }, -- string keys: DataStores keep them as a dictionary -- only the starter Golf Treasure Chest
	equippedChest = 1,
	extraSwings = 0, -- day-4 daily reward
	luckCharges = 0, -- Luck Hit
	sliderFraction = 1,
	dailyStreak = 0,
	lastDailyDay = nil, -- UTC day number of the last claim
	activePlaySeconds = 0,
	freePetClaimed = false,
	tutorialStep = 1,
	tutorialDone = false,
	lastSeen = nil,
	offlineIncomePerSec = 0,
	pendingOffline = 0,
	pendingRewards = {}, -- rewards waiting for backpack room
	receipts = {}, -- processed purchase ids (idempotent grants)
	boosts = { trainingUntil = 0, luckUntil = 0, luckMultiplier = 1 },
	settings = {},
	stats = { mostAnimals = 0, luckiestN = 0 },
}

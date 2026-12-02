-- EngagementConfig (prompt 1, section 7.7): boost button, friend bonus, daily reward, free pet.

local E = {}

E.TrainingBoost = {
	every = 20, -- seconds between boost buttons while practicing (first one 20 s after start)
	window = 5, -- click window
	grace = 0.3, -- server grace on top of the window
	multiplier = 2, -- x2 power and XP (lower to 1.5 if the simulator says it breaks pacing)
	duration = 8,
}

E.FriendBonus = {
	mode = "money", -- "money", "luck" or "both"
	perFriend = 0.10,
	maxFriends = 5,
}

-- Daily reward: one claim per UTC day, streak resets after a missed day, 7-day cycle.
-- kind: "money" (minutes of current pen income, at least minMoney), "trainingBoost" (minutes),
-- "luckBoost" (minutes, x2), "extraChest" (one extra swing with the equipped chest), "pet" (rollFreePet "daily7")
E.Daily = {
	minMoney = 100,
	days = {
		{ { kind = "money", minutes = 5 } },
		{ { kind = "trainingBoost", minutes = 5 } },
		{ { kind = "money", minutes = 15 } },
		{ { kind = "extraChest", count = 1 } },
		{ { kind = "luckBoost", minutes = 10, multiplier = 2 } },
		{ { kind = "money", minutes = 45 }, { kind = "trainingBoost", minutes = 10 } },
		{ { kind = "pet", source = "daily7" }, { kind = "money", minutes = 60 } },
	},
}

E.FreePet = {
	minutesToUnlock = 20, -- set to 0 to give the pet right at the start
	activeWindow = 60, -- seconds: moved, practiced or swung within this time counts as active
}

return E

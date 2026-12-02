-- TutorialConfig (prompt 1, section 7.9): at most three words per step.
return {
	steps = {
		{ id = "train", word = "TRAIN", icon = "power", hits = 5 },
		{ id = "power", word = "POWER", icon = "power", earlyBoostAfter = 8 },
		{ id = "swing", word = "TAP!", icon = "hand", meterSpeed = 0.5 },
		{ id = "place", word = "PLACE", icon = "animals" },
		{ id = "money", word = "$", icon = "cash" },
		{ id = "finish", word = "NICE!", icon = "star", glowSeconds = 3 },
	},
	idleHintAfter = 15,
	skipHoldSeconds = 1,
}

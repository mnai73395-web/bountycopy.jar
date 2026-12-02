-- OfflineConfig (prompt 1, section 7.8)
return {
	rate = 0.5, -- offline earns half of the online income
	maxHours = 8,
	minMinutes = 2, -- away less than this: show nothing
	snapshotEvery = 60, -- seconds between snapshots while playing
	doubleProductId = 0, -- Developer Product for CLAIM x2 (placeholder price 49 R$). 0 = not set up yet
	doublePriceFallback = 49,
	tipEveryMinutes = 15,
	tipChance = 0.4,
	tipAfterWelcomeChance = 0.5,
}

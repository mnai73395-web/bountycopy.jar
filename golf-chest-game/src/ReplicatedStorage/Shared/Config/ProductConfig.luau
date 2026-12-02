-- ProductConfig: Robux products and gamepasses. All ids are 0 until you create them on the
-- Creator Hub (Monetization > Developer Products / Passes) and paste the ids here.

return {
	LuckHit = {
		productId = 0, -- Developer Product, real price 8 R$ (the GUI reads the price with GetProductInfo)
		luckMultiplier = 10, -- the badge text is generated from this: "10x LUCK"
		priceFallback = 8,
	},
	Gamepasses = {
		DoubleCash = { id = 0, title = "x2 Cash", desc = "Double cash from every animal!", price = 199 },
		DoubleTraining = { id = 0, title = "x2 Training Power", desc = "Double XP on every practice hit", price = 149 },
	},
	-- Shop boost packs (placeholder prices; each grants that many minutes of Training Boost x2)
	BoostPacks = {
		{ id = "boost3", amount = 3, price = 25, productId = 0 },
		{ id = "boost10", amount = 10, price = 59, productId = 0 },
		{ id = "boost35", amount = 35, price = 239, productId = 0 },
		{ id = "boost60", amount = 60, price = 399, productId = 0 },
	},
}

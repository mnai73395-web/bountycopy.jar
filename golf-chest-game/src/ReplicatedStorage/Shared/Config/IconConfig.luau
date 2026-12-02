-- IconConfig: icons from the FOLK Icon Pack (copied to golf-chest-game/assets/icons/).
-- Roblox needs an uploaded image id for each. Upload the PNGs once (Studio: View > Asset Manager >
-- Bulk Import), then paste each image id below. Until then the GUI falls back to the Folk kit's
-- placeholder art, so everything still works.

local ids = {
	index = 0, -- index.png (blue book)
	shop = 0, -- shop.png (red basket)
	animals = 0, -- animals.png (paw)
	backpack = 0, -- backpack.png
	power = 0, -- power.png (flexed arm)
	cash = 0, -- cash.png
	event = 0, -- event.png (blue crystal)
	gift = 0, -- gift.png
	settings = 0, -- settings.png
	friends = 0, -- friends.png
	luck = 0, -- luck.png (clover)
	boost = 0, -- boost.png (lightning)
	chest = 0, -- chest.png
	robux = 0, -- robux.png
	trophy = 0, -- trophy.png
	calendar = 0, -- calendar.png
	coin = 0, -- coin.png
	star = 0, -- star.png
	lock = 0, -- lock.png
	clock = 0, -- clock.png
	hand = 0, -- hand.png (tutorial cursor)
}

-- Folk kit art used until an id is filled in
local fallback = {
	shop = "rbxassetid://79989192301898",
	gift = "rbxassetid://103475352761553",
	star = "rbxassetid://140461427372196",
	hand = "rbxassetid://15724887299",
}

local Icons = {}
function Icons.get(name: string): string
	local id = ids[name]
	if id and id ~= 0 then
		return "rbxassetid://" .. tostring(id)
	end
	return fallback[name] or fallback.star
end
Icons.ids = ids
return Icons

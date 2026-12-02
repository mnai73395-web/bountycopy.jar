-- MapConfig (prompt 1, sections 1-3): hub, lane and the worlds in lane order.

local function c(h: string): Color3
	return Color3.fromHex(h)
end

local Map = {}

Map.Hub = {
	shape = "square", -- "square" (default, reference_3) or "round"
	size = 220, -- island
	plaza = 160, -- sunken plaza
	wallThickness = 30,
	wallHeight = 20,
	cliffDepth = 60, -- dirt cliff below the island
	gapWidth = 16, -- exit on the north side (-Z)
	maxPens = 8,
	penSize = Vector3.new(40, 0, 30),
}

Map.Lane = {
	width = 40,
	sideStrip = 6,
	wallHeight = 24,
	wallThickness = 24,
	zoneLength = 320, -- lane length per world
	startBridge = 60, -- tan checker bridge before the first world
	laneTintByWorld = false, -- true: also tint the lane floor per world like in the video
	sideZoneWidth = 50, -- world zones left and right of the lane inside the canyon
}

-- Worlds in lane order (prompt 3, Task 1). side = where its zone sits next to the lane.
Map.Worlds = {
	{ name = "Savanna", icon = "🌴", side = -1, ground = { c("#E8D27A"), c("#D9BE5E") }, sky = c("#8FD3FF"), pill = c("#1F6F5C") },
	{ name = "Ocean", icon = "🌊", side = -1, ground = { c("#3FA9F5"), c("#2C8FDB") }, sky = c("#7FD0FF"), pill = c("#1F5F8F") },
	{ name = "Taiga", icon = "🌲", side = 1, ground = { c("#F2F8FF"), c("#DCEAF5") }, sky = c("#BFE6FF"), pill = c("#3A6F8F") },
	{ name = "Desert", icon = "🏜️", side = -1, ground = { c("#F0CF7A"), c("#E0B85E") }, sky = c("#FFE0A0"), pill = c("#8F6A1F") },
	{ name = "Volcano", icon = "🌋", side = 1, ground = { c("#2B2B30"), c("#1E1E22") }, sky = c("#FF9A5A"), pill = c("#8F2F1F") },
	{ name = "Hell", icon = "🔥", side = 1, ground = { c("#2A1616"), c("#1A0E0E") }, sky = c("#3A4A7A"), pill = c("#7A1010") },
	{ name = "Mythical Paradise", icon = "💎", side = -1, ground = { c("#F2F4FF"), c("#DCE0FF") }, sky = c("#6F5CCF"), pill = c("#4A3A9F") },
	{ name = "Shadow Realm", icon = "👻", side = 1, ground = { c("#1F2440"), c("#151A30") }, sky = c("#2A3050"), pill = c("#2A2F50") },
	{ name = "Harvest Fields", icon = "🌾", side = -1, ground = { c("#3A2F5A"), c("#2C2448") }, sky = c("#5A4A8F"), pill = c("#5A3F1F") },
	{ name = "Phantom Harbor", icon = "⚓", side = 1, ground = { c("#DDE6F0"), c("#C6D2E0") }, sky = c("#4A5A7A"), pill = c("#2F4A6A") },
	{ name = "Nuclear Wasteland", icon = "☢️", side = -1, ground = { c("#3A4252"), c("#2C3240") }, sky = c("#3A2A5A"), pill = c("#3F6A1F") },
	{ name = "Cursed Carnival", icon = "🎪", side = 1, ground = { c("#3A2450"), c("#2C1A40") }, sky = c("#1F1A3A"), pill = c("#5A1F6A") },
	{ name = "Starfall Heights", icon = "⭐", side = -1, ground = { c("#2A1F5A"), c("#1F1648") }, sky = c("#1A1440"), pill = c("#3A2A7A") },
	{ name = "Frozen", icon = "❄️", side = 1, ground = { c("#BFEFFF"), c("#A6E0F5") }, sky = c("#CFF2FF"), pill = c("#2F7A9F"), limited = true },
}

function Map.world(i: number)
	return Map.Worlds[math.clamp(i, 1, #Map.Worlds)]
end

-- Lighting
Map.Lighting = {
	clockTime = 13.5,
	brightness = 2.6,
	bloomIntensity = 0.55,
	bloomThreshold = 1.4,
	saturation = 0.18,
	atmosphereDensity = 0.22,
	atmosphereColor = c("#BFE6FF"),
	killPlaneY = -150,
}

return Map

-- Nature and map props (prompt 4, section 6): VoxelTree (3 variants), RockCluster, LampPost,
-- WorldEntranceBillboard (big gate + small side sign) and LaneMarker pieces.

local Build = require(script.Parent.Build)
local Palette = require(script.Parent.Parent.Palette)

local Nature = {}

-- VoxelTree: options.variant = "tree" (default), "bush" or "snowy"; options.seed varies it.
-- Trunk 2 x 6 x 2, three stacked foliage cubes 8, 6, 4 (offset a little, like the photos).
function Nature.VoxelTree(cf: CFrame, options: any?)
	options = options or {}
	local variant = options.variant or "tree"
	local rng = Build.rng(options.seed or 3)
	local m, root = Build.model("VoxelTree", Vector3.new(2, 1, 2))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local green = options.leaf or Palette.TreeGreen
	local greenLight = options.leafLight or Palette.TreeGreenLight
	if variant == "bush" then
		Build.brick(Vector3.new(5, 3, 5), green, CFrame.new(0, 1.5, 0), m, { name = "Leaves", studs = "topsides" })
		Build.brick(Vector3.new(3, 2, 3), greenLight, CFrame.new(rng:NextNumber(-0.8, 0.8), 3.5, rng:NextNumber(-0.8, 0.8)), m, { name = "Leaves", studs = "topsides" })
	else
		local trunkH = options.trunkHeight or 6
		Build.brick(Vector3.new(2, trunkH, 2), Palette.Trunk, CFrame.new(0, trunkH / 2, 0), m, { name = "Trunk", studs = "sides" })
		local y = trunkH
		local sizes = { 8, 6, 4 }
		for i, s in sizes do
			local ox = (i == 1) and 0 or rng:NextNumber(-1, 1)
			local oz = (i == 1) and 0 or rng:NextNumber(-1, 1)
			local color = (i % 2 == 1) and green or greenLight
			Build.brick(Vector3.new(s, s * 0.75, s), color, CFrame.new(ox, y + s * 0.375 - 0.5, oz), m, { name = "Leaves", studs = "topsides" })
			if variant == "snowy" then
				Build.brick(Vector3.new(s + 0.2, 0.6, s + 0.2), Palette.Snow, CFrame.new(ox, y + s * 0.75 - 0.5 + 0.3, oz), m, { name = "SnowCap", studs = "top" })
			end
			y += s * 0.75 - 0.6
		end
		-- a side clump so the silhouette is not a perfect stack
		Build.brick(Vector3.new(3, 3, 3), greenLight, CFrame.new(rng:NextInteger(0, 1) == 1 and 4.5 or -4.5, trunkH + 1.5, rng:NextNumber(-1.5, 1.5)), m, { name = "Leaves", studs = "topsides" })
	end
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- RockCluster: 3 to 5 grey cubes (1 to 3 studs) tilted a few degrees.
function Nature.RockCluster(cf: CFrame, options: any?)
	options = options or {}
	local rng = Build.rng(options.seed or 9)
	local m, root = Build.model("RockCluster", Vector3.new(4, 1, 4))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local n = rng:NextInteger(3, 5)
	local colorA = options.color or Palette.Rock
	local colorB = options.colorDark or Palette.RockDark
	for i = 1, n do
		local s = (options.scale or 1) * rng:NextNumber(1, 3)
		local x, z = rng:NextNumber(-1.8, 1.8), rng:NextNumber(-1.8, 1.8)
		Build.brick(Vector3.new(s, s * 0.8, s), (i % 2 == 0) and colorA or colorB, CFrame.new(x, s * 0.35, z) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-8, 8))), m, { name = "Rock", studs = "top" })
	end
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- LampPost: red/white striped pole 10 high, a star sign and a cluster of white bulbs.
function Nature.LampPost(cf: CFrame, options: any?)
	local m, root = Build.model("LampPost", Vector3.new(1, 1, 1))
	root.CFrame = CFrame.new(0, 0.5, 0)
	Build.brick(Vector3.new(2, 0.6, 2), Palette.Black, CFrame.new(0, 0.3, 0), m, { name = "Base" })
	for i = 0, 9 do
		Build.cylinder(0.8, 1, (i % 2 == 0) and Palette.StallRed or Palette.White, CFrame.new(0, 0.6 + i + 0.5, 0), m, { name = "Pole" })
	end
	-- star sign
	local sign = Build.brick(Vector3.new(2.4, 2.4, 0.3), Palette.Navy, CFrame.new(1.4, 8, 0), m, { name = "StarSign" })
	Build.surfaceText(sign, Enum.NormalId.Front, "★", Palette.Gold, { name = "Star" })
	Build.surfaceText(sign, Enum.NormalId.Back, "★", Palette.Gold, { name = "StarBack" })
	-- bulbs
	local bulbs = { { 0, 11.2, 0 }, { 0.7, 10.9, 0.3 }, { -0.7, 10.9, 0.3 }, { 0.3, 10.9, -0.7 }, { -0.4, 11.7, -0.3 } }
	local firstBulb: BasePart? = nil
	for _, b in bulbs do
		local bulb = Build.ball(0.8, Color3.fromHex("#FFF6D8"), CFrame.new(b[1], b[2], b[3]), m, { name = "Bulb", material = Enum.Material.Neon, decor = true, castShadow = false })
		firstBulb = firstBulb or bulb
	end
	if firstBulb then
		Build.light(firstBulb, Color3.fromHex("#FFE9B0"), 14, 1.2)
	end
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- WorldEntranceBillboard: a grey gate (two 2 x 14 x 2 posts and a crossbeam) with an
-- 18 x 5 header board in the world's color, showing the name and a small icon.
-- options.small = true builds the wooden side-zone sign (name only, like "Savanna").
function Nature.WorldEntranceBillboard(cf: CFrame, options: any?)
	options = options or {}
	local name = options.name or "LAVA BIOME"
	local color = options.color or Color3.fromHex("#C8501E")
	local icon = options.icon or "🌋"
	if options.small then
		local m, root = Build.model("WorldSign", Vector3.new(5, 1, 1))
		root.CFrame = CFrame.new(0, 0.5, 0)
		for _, x in { -2, 2 } do
			Build.brick(Vector3.new(0.6, 4, 0.6), Palette.WoodDark, CFrame.new(x, 2, 0), m, { name = "Post" })
		end
		local board = Build.brick(Vector3.new(5.4, 1.8, 0.4), Palette.WoodBrown:Lerp(Color3.new(0, 0, 0), 0.25), CFrame.new(0, 3.8, 0), m, { name = "Board" })
		Build.surfaceText(board, Enum.NormalId.Front, name, Palette.White, { name = "Name" })
		Build.surfaceText(board, Enum.NormalId.Back, name, Palette.White, { name = "NameBack" })
		m:PivotTo(cf * CFrame.new(0, 0.5, 0))
		return m
	end
	local m, root = Build.model("WorldEntranceBillboard", Vector3.new(20, 1, 2))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local grey = Color3.fromHex("#8C8F99")
	for _, x in { -9, 9 } do
		Build.brick(Vector3.new(2.6, 1, 2.6), grey:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(x, 0.5, 0), m, { name = "PostBase" })
		Build.brick(Vector3.new(2, 14, 2), grey, CFrame.new(x, 7, 0), m, { name = "Post", studs = "all" })
	end
	Build.brick(Vector3.new(20, 1.5, 2), grey, CFrame.new(0, 14.75, 0), m, { name = "Crossbeam", studs = "top" })
	local board = Build.brick(Vector3.new(18, 5, 0.6), color, CFrame.new(0, 11.5, -0.2), m, { name = "Header", studs = "top" })
	Build.part(Vector3.new(18.6, 5.6, 0.4), Color3.fromHex("#3A2A1E"), CFrame.new(0, 11.5, 0.15), m, { name = "HeaderFrame" })
	local text = string.upper(name) .. "  " .. icon
	Build.surfaceText(board, Enum.NormalId.Front, text, Color3.fromHex("#FFE9B0"), { name = "Name", strokeColor = Color3.fromHex("#3A1A0A") })
	Build.surfaceText(board, Enum.NormalId.Back, text, Color3.fromHex("#FFE9B0"), { name = "NameBack", strokeColor = Color3.fromHex("#3A1A0A") })
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- LaneMarker: options.kind = "centerLine" (white 1 x 0.1 x 16) or "sideStrip" (tan checker 6 x 0.5 x 16).
function Nature.LaneMarker(cf: CFrame, options: any?)
	options = options or {}
	local kind = options.kind or "centerLine"
	local len = options.length or 16
	if kind == "sideStrip" then
		local m = Build.checker(Vector3.new(6, 0.5, len), Palette.PathTan, Palette.PathTanDark, 4, CFrame.new(0, 0.25, 0), nil, { name = "SideStrip" })
		m.Name = "LaneMarker"
		m:PivotTo(cf * CFrame.new(0, 0.25, 0))
		return m
	end
	local m, root = Build.model("LaneMarker", Vector3.new(1, 0.1, len))
	root.CFrame = CFrame.new(0, 0.05, 0)
	Build.part(Vector3.new(1, 0.1, len), Palette.White, CFrame.new(0, 0.05, 0), m, { name = "CenterLine", castShadow = false })
	m:PivotTo(cf * CFrame.new(0, 0.05, 0))
	return m
end

return Nature

-- Pens (prompt 4, section 3): one PetPen per player, about 40 x 30 studs, no fixed slots or pads.
-- Pets are placed anywhere on PenFloor and roam inside PenBounds (prompt 1, section 7.12).
-- The gate gap (4 studs) is in the middle of the -Z side.

local Build = require(script.Parent.Build)
local Palette = require(script.Parent.Parent.Palette)

local Pens = {}

Pens.RarityColors = {
	Common = Color3.fromHex("#B0B7C3"),
	Uncommon = Color3.fromHex("#5BD15B"),
	Rare = Color3.fromHex("#3C8DE0"),
	Epic = Color3.fromHex("#9C5BD4"),
	Legendary = Color3.fromHex("#F5A623"),
	Mythic = Color3.fromHex("#FF4D6D"),
	Secret = Color3.fromHex("#14161C"),
	Divine = Color3.fromHex("#FFF27A"),
	Celestial = Color3.fromHex("#7FE8FF"),
	Eternal = Color3.fromHex("#FF7AE0"),
	Cosmic = Color3.fromHex("#6C3BFF"),
	Supreme = Color3.fromHex("#FF2B2B"),
	Sovereign = Color3.fromHex("#FFD54A"),
	Astral = Color3.fromHex("#FFFFFF"),
}

-- One straight fence segment from a to b (local XZ), in the blue picket or brown rail style.
local function fenceSegment(parent: Instance, a: Vector3, b: Vector3, style: string, cornerA: boolean, cornerB: boolean)
	local d = b - a
	local len = d.Magnitude
	if len < 0.5 then
		return
	end
	local mid = CFrame.new((a + b) / 2) * CFrame.Angles(0, math.atan2(d.X, d.Z), 0)
	if style == "blue" then
		local color = Palette.FenceBlue
		-- posts 0.8 x 4 x 0.8 every ~6 studs, corner posts 1 stud taller
		local nPosts = math.max(1, math.floor(len / 6 + 0.5))
		for i = 0, nPosts do
			local z = -len / 2 + i * len / nPosts
			local corner = (i == 0 and cornerA) or (i == nPosts and cornerB)
			local h = corner and 5 or 4
			Build.brick(Vector3.new(0.8, h, 0.8), color, mid * CFrame.new(0, h / 2, z), parent, { name = "Post", studs = "top" })
		end
		-- two rails 0.5 x 0.5
		for _, y in { 1.0, 2.6 } do
			Build.brick(Vector3.new(0.5, 0.5, len), color, mid * CFrame.new(0, y, 0), parent, { name = "Rail", studs = "top" })
		end
		-- pickets 0.6 x 3 x 0.3 every 1.2 studs (merged in pairs to stay under the part budget)
		local n = math.floor(len / 2.4)
		for i = 0, n - 1 do
			local z = -len / 2 + 1.2 + i * 2.4
			Build.brick(Vector3.new(0.3, 3, 0.6), color:Lerp(Color3.new(1, 1, 1), 0.08), mid * CFrame.new(0, 1.5, z), parent, { name = "Picket", studs = "top" })
		end
	else
		local color = Palette.FenceBrown
		local nPosts = math.max(1, math.floor(len / 5 + 0.5))
		for i = 0, nPosts do
			local z = -len / 2 + i * len / nPosts
			local corner = (i == 0 and cornerA) or (i == nPosts and cornerB)
			local h = corner and 5.5 or 4.5
			Build.brick(Vector3.new(1, h, 1), color, mid * CFrame.new(0, h / 2, z), parent, { name = "Post", studs = "top" })
		end
		for _, y in { 1.6, 3.4 } do
			Build.brick(Vector3.new(0.5, 0.7, len), color:Lerp(Color3.new(0, 0, 0), 0.08), mid * CFrame.new(0, y, 0), parent, { name = "Rail", studs = "top" })
		end
	end
end

-- PenSign: a blue studded signpost, board 5 x 3.5 with a paw pictogram, two posts.
function Pens.PenSign(cf: CFrame, options: any?)
	options = options or {}
	local m, root = Build.model("PenSign", Vector3.new(5, 1, 1))
	root.CFrame = CFrame.new(0, 0.5, 0)
	for _, x in { -1.8, 1.8 } do
		Build.brick(Vector3.new(0.6, 5, 0.6), Palette.FenceBlue:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(x, 2.5, 0), m, { name = "Post" })
	end
	local board = Build.brick(Vector3.new(5, 3.5, 0.5), Palette.FenceBlue, CFrame.new(0, 5.5, 0), m, { name = "Board", studs = "top" })
	Build.surfaceText(board, Enum.NormalId.Front, options.icon or "🐾", Palette.White, { name = "Pictogram" })
	Build.surfaceText(board, Enum.NormalId.Back, options.icon or "🐾", Palette.White, { name = "PictogramBack" })
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- PetPen: options.fence = "blue" | "brown", options.owner = name for the sign,
-- options.width / options.depth (default 40 x 30).
function Pens.PetPen(cf: CFrame, options: any?)
	options = options or {}
	local W = options.width or 40
	local D = options.depth or 30
	local style = options.fence or "blue"
	local m, root = Build.model("PetPen", Vector3.new(W, 1, D))
	root.CFrame = CFrame.new(0, 0.5, 0)

	-- visible floor patch (green checker), PenFloor (placement surface), PenBounds (region)
	Build.checker(Vector3.new(W, 0.4, D), Palette.GrassLight:Lerp(Palette.GrassHighlight, 0.25), Palette.GrassLight, 5, CFrame.new(0, 0.2, 0), m, { name = "FloorPatch" })
	local floor = Build.invisible("PenFloor", Vector3.new(W - 1, 0.2, D - 1), CFrame.new(0, 0.42, 0), m)
	floor.CanQuery = true -- the client raycasts against it for the red placement circle
	local bounds = Build.invisible("PenBounds", Vector3.new(W - 2, 12, D - 2), CFrame.new(0, 6.4, 0), m)
	bounds.CanQuery = false

	-- fence with one 4-stud gate gap in the middle of the -Z side
	local fence = Instance.new("Model")
	fence.Name = "Fence"
	local hw, hd = W / 2, D / 2
	local y = 0.4
	fenceSegment(fence, Vector3.new(-hw, y, -hd), Vector3.new(-2, y, -hd), style, true, false)
	fenceSegment(fence, Vector3.new(2, y, -hd), Vector3.new(hw, y, -hd), style, false, true)
	fenceSegment(fence, Vector3.new(hw, y, -hd), Vector3.new(hw, y, hd), style, true, true)
	fenceSegment(fence, Vector3.new(hw, y, hd), Vector3.new(-hw, y, hd), style, true, true)
	fenceSegment(fence, Vector3.new(-hw, y, hd), Vector3.new(-hw, y, -hd), style, true, true)
	fence.Parent = m

	-- sign at the gate with the owner's name
	local sign = Pens.PenSign(CFrame.new(-5, 0.4, -hd - 1.2) * CFrame.Angles(0, math.rad(180), 0))
	sign.Parent = m
	-- lihfolk-ignore: findfirstchild-chain (checked with `if board` right below)
	local board = sign:FindFirstChild("Board") :: BasePart?
	if board then
		Build.billboard(board, { { name = "Owner", text = options.owner or "EMPTY PEN", color = Palette.White } }, { name = "OwnerTag", width = 10, height = 1.6, offset = Vector3.new(0, 2.8, 0) })
	end

	-- pets placed here are parented to this folder by the client roaming system
	local pets = Instance.new("Folder")
	pets.Name = "Pets"
	pets.Parent = m

	m:SetAttribute("Owner", options.ownerUserId or 0)
	m:SetAttribute("Capacity", options.capacity or 4)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- PlacementCircle: small red glowing ring (radius 1.5) shown under the cursor while a pet is held.
function Pens.PlacementCircle(cf: CFrame, options: any?)
	local m, root = Build.model("PlacementCircle", Vector3.new(3, 0.2, 3))
	root.CFrame = CFrame.new(0, 0.1, 0)
	local ring = Build.ring(1.5, 0.3, 0.12, Palette.PlacementRed, CFrame.new(0, 0.08, 0), m, { name = "Ring", neon = true, segments = 16 })
	ring:SetAttribute("Pulse", true)
	Build.cylinder(2.6, 0.04, Palette.PlacementRed, CFrame.new(0, 0.03, 0), m, { name = "Fill", decor = true, transparency = 0.75, castShadow = false })
	Build.decorAll(m)
	m:PivotTo(cf * CFrame.new(0, 0.1, 0))
	return m
end

-- PetNameTag: BillboardGui with the pet name and variant words, colored by rarity.
function Pens.petNameTag(adornee: BasePart, name: string, variantWords: string?, rarity: string?, height: number?)
	local color = Pens.RarityColors[rarity or "Common"] or Color3.new(1, 1, 1)
	local lines = {}
	if variantWords and variantWords ~= "" then
		table.insert(lines, { name = "Variant", text = variantWords, color = Palette.Gold, size = 0.4 })
	end
	table.insert(lines, { name = "PetName", text = name, color = Color3.new(1, 1, 1), size = 0.6 })
	local gui = Build.billboard(adornee, lines, { name = "PetNameTag", width = 8, height = 2, offset = Vector3.new(0, (height or 4) / 2 + 1.5, 0), maxDistance = 60 })
	local rarityStroke = gui:FindFirstChild("PetName", true)
	if rarityStroke then
		local stroke = rarityStroke:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = color:Lerp(Color3.new(0, 0, 0), 0.45)
		end
	end
	return gui
end

function Pens.PetNameTag(cf: CFrame, options: any?)
	options = options or {}
	local m, root = Build.model("PetNameTag", Vector3.new(1, 1, 1))
	root.CFrame = CFrame.new(0, 0.5, 0)
	Pens.petNameTag(root, options.name or "Pet 1", options.variant or "GIANT GOLD", options.rarity or "Legendary", 1)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

return Pens

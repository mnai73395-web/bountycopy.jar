-- ModelLibrary (prompt 4): every 3D model of the game behind one entry point.
--
--   local ModelLibrary = require(ReplicatedStorage.Shared.ModelLibrary)
--   local chest = ModelLibrary.build("GolfTreasureChest", CFrame.new(0, 0, 0), { tier = 3 })
--
-- Every builder returns a Model whose PrimaryPart is an invisible part called Root, placed so
-- that `cframe` is the point where the model stands on the ground (its base centre).
-- Pets are not built here: makePet lives in the lucky system (prompt 3) and is plugged in with
-- ModelLibrary.setPetBuilder(fn). Until then a simple blocky placeholder is used.

local RunService = game:GetService("RunService")

local Build = require(script.Build)
local Golf = require(script.Golf)
local Station = require(script.PracticeStation)
local Stalls = require(script.Stalls)
local Pens = require(script.Pens)
local Landmarks = require(script.Landmarks)
local Characters = require(script.Characters)
local Nature = require(script.Nature)
local WorldKits = require(script.WorldKits)
local PetModels = require(script.PetModels)
local Palette = require(script.Parent.Palette)

local ModelLibrary = {}

ModelLibrary.Build = Build
ModelLibrary.Palette = Palette
ModelLibrary.Golf = Golf
ModelLibrary.Station = Station
ModelLibrary.Pens = Pens
ModelLibrary.Landmarks = Landmarks
ModelLibrary.WorldKits = WorldKits

-- name -> builder(cframe, options) -> Model
local builders: { [string]: (CFrame, any?) -> Model } = {
	GolfTreasureChest = Golf.GolfTreasureChest,
	PracticeChest = Golf.PracticeChest,
	GolfClub = Golf.GolfClub,
	GolfBall = Golf.GolfBall,
	Tee = Golf.Tee,
	GolfPracticeStation = Station.GolfPracticeStation,
	SellStall = Stalls.SellStall,
	TreasureChestShop = Stalls.TreasureChestShop,
	PetPen = Pens.PetPen,
	PenSign = Pens.PenSign,
	PlacementCircle = Pens.PlacementCircle,
	PetNameTag = Pens.PetNameTag,
	EventFreezeCapsule = Landmarks.EventFreezeCapsule,
	QuestNpcDesk = Landmarks.QuestNpcDesk,
	LeaderboardWall = Landmarks.LeaderboardWall,
	AdventCalendarHouse = Landmarks.AdventCalendarHouse,
	DailyRewardStation = Landmarks.DailyRewardStation,
	FreePetGiftBox = Landmarks.FreePetGiftBox,
	PlotSign = Landmarks.PlotSign,
	BlueCrate = Landmarks.BlueCrate,
	Bench = Landmarks.Bench,
	BrickStack = Landmarks.BrickStack,
	NoobNpc = Characters.NoobNpc,
	QuestNpc = Characters.QuestNpc,
	VoxelTree = Nature.VoxelTree,
	RockCluster = Nature.RockCluster,
	LampPost = Nature.LampPost,
	WorldEntranceBillboard = Nature.WorldEntranceBillboard,
	LaneMarker = Nature.LaneMarker,
}

-- World kit props are reachable by name too (e.g. "AcaciaTree", "FerrisWheel").
for _, worldName in WorldKits.Order do
	for _, entry in WorldKits.worldKit(worldName) do
		if not builders[entry.name] then
			builders[entry.name] = function(cf: CFrame, options: any?)
				return entry.build(cf, (options and options.seed) or 1)
			end
		end
	end
end

function ModelLibrary.build(name: string, cframe: CFrame?, options: any?): Model
	local fn = builders[name]
	if not fn then
		error("ModelLibrary.build: unknown model '" .. tostring(name) .. "'")
	end
	local model = fn(cframe or CFrame.new(), options)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

function ModelLibrary.has(name: string): boolean
	return builders[name] ~= nil
end

function ModelLibrary.names(): { string }
	local list = {}
	for name in builders do
		table.insert(list, name)
	end
	table.sort(list)
	return list
end

-- Re-exported model functions (prompt 4 names them explicitly)
ModelLibrary.chestSkin = Golf.chestSkin
ModelLibrary.applyChestSkin = Golf.applyChestSkin
ModelLibrary.setSilhouette = Golf.setSilhouette
ModelLibrary.setHeight = Golf.setHeight
ModelLibrary.openChest = Golf.openChest
ModelLibrary.clubSkin = Golf.clubSkin
ModelLibrary.attachClub = Golf.attachClub
ModelLibrary.detachClub = Golf.detachClub
ModelLibrary.applyLevel = Station.applyLevel
ModelLibrary.setStationBillboard = Station.setBillboard
ModelLibrary.dropGift = Landmarks.dropGift
ModelLibrary.openGift = Landmarks.openGift
ModelLibrary.petNameTag = Pens.petNameTag
ModelLibrary.worldKit = WorldKits.worldKit
ModelLibrary.stall = Stalls.stall

----------------------------------------------------------------------------------------
-- Pets: placeholder until the lucky system (prompt 3) registers makePet
----------------------------------------------------------------------------------------
local petBuilder: ((number, any?) -> Model)? = function(petId: number, variant: any?): Model
	-- the 500 generated pets (prompt 3); unknown ids fall back to the placeholder
	local Catalog = require(script.Parent.PetCatalog)
	local pet = Catalog.get(petId)
	if pet then
		return PetModels.make(pet, variant)
	end
	return nil :: any
end

function ModelLibrary.setPetBuilder(fn: (number, any?) -> Model)
	petBuilder = fn
end

local function placeholderPet(petId: number, variant: any?): Model
	local m, root = Build.model("Pet " .. tostring(petId), Vector3.new(3, 3, 4))
	root.CFrame = CFrame.new(0, 2, 0)
	local hue = (petId * 0.137) % 1
	local col = Color3.fromHSV(hue, 0.55, 0.95)
	Build.brick(Vector3.new(3, 2.4, 4), col, CFrame.new(0, 2, 0), m, { name = "Body" })
	Build.brick(Vector3.new(2.4, 2.2, 2.2), col:Lerp(Color3.new(1, 1, 1), 0.15), CFrame.new(0, 3.6, -2.2), m, { name = "Head" })
	for _, x in { -0.55, 0.55 } do
		Build.part(Vector3.new(0.45, 0.6, 0.1), Palette.Black, CFrame.new(x, 3.8, -3.32), m, { name = "Eye", decor = true })
	end
	for _, x in { -1, 1 } do
		for _, z in { -1.3, 1.3 } do
			Build.brick(Vector3.new(0.9, 1, 0.9), col:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(x, 0.5, z), m, { name = "Leg" })
		end
	end
	return m
end

function ModelLibrary.makePet(petId: number, variant: any?): Model
	if petBuilder then
		local m = petBuilder(petId, variant)
		if m then
			return m
		end
	end
	return placeholderPet(petId, variant)
end

-- petIcon: a ViewportFrame with the pet model on a transparent background,
-- slowly rotating while hovered. Used by the inventory bar, Holding panel and Index.
function ModelLibrary.petIcon(petId: number, variant: any?, options: any?): ViewportFrame
	options = options or {}
	local vpf = Instance.new("ViewportFrame")
	vpf.Name = "PetIcon"
	vpf.BackgroundTransparency = 1
	vpf.Size = options.size or UDim2.fromScale(1, 1)
	vpf.Ambient = Color3.fromRGB(200, 200, 210)
	vpf.LightColor = Color3.fromRGB(255, 255, 255)
	vpf.LightDirection = Vector3.new(-1, -2, -1)
	local world = Instance.new("WorldModel")
	world.Parent = vpf
	local pet = ModelLibrary.makePet(petId, variant)
	pet:PivotTo(CFrame.new())
	pet.Parent = world
	if options.silhouette then
		for _, d in pet:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = Color3.new(0, 0, 0)
				d.Material = Enum.Material.SmoothPlastic
			elseif d:IsA("Texture") or d:IsA("Decal") then
				d.Transparency = 1
			end
		end
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local cf, size = pet:GetBoundingBox()
	local radius = size.Magnitude / 2
	local dist = radius / math.tan(math.rad(cam.FieldOfView / 2)) * 1.05
	local center = cf.Position
	local angle = math.rad(options.angle or 200)
	local function place(a: number)
		local eye = center + Vector3.new(math.sin(a) * dist, dist * 0.35, math.cos(a) * dist)
		cam.CFrame = CFrame.lookAt(eye, center)
	end
	place(angle)
	cam.Parent = vpf
	vpf.CurrentCamera = cam
	if RunService:IsClient() and options.spinOnHover ~= false then
		local conn: RBXScriptConnection? = nil
		vpf.MouseEnter:Connect(function()
			if conn then
				return
			end
			conn = RunService.RenderStepped:Connect(function(dt)
				angle += dt * 1.2
				place(angle)
			end)
		end)
		vpf.MouseLeave:Connect(function()
			if conn then
				conn:Disconnect()
				conn = nil
			end
		end)
		vpf.Destroying:Connect(function()
			if conn then
				conn:Disconnect()
			end
		end)
	end
	return vpf
end

----------------------------------------------------------------------------------------
-- ModelShowcase: places every model once on a grid with a floating name label.
----------------------------------------------------------------------------------------
ModelLibrary.ShowcaseOrder = {
	-- golf set
	{ "GolfTreasureChest", {} }, { "PracticeChest", {} }, { "GolfClub", {}, 5.4 }, { "GolfBall", {} }, { "Tee", {} },
	{ "GolfPracticeStation", {} },
	-- shops and pens
	{ "SellStall", {} }, { "TreasureChestShop", {} },
	{ "PetPen", { fence = "blue", owner = "BLUE PEN" } }, { "PetPen", { fence = "brown", owner = "BROWN PEN" }, nil, "PetPen (brown)" },
	{ "PenSign", {} }, { "PlacementCircle", {} }, { "PetNameTag", {} },
	-- landmarks
	{ "EventFreezeCapsule", {} }, { "QuestNpcDesk", {} }, { "LeaderboardWall", {} }, { "AdventCalendarHouse", {} },
	{ "DailyRewardStation", { ticked = 3 } }, { "FreePetGiftBox", {} }, { "PlotSign", {} }, { "BlueCrate", {} }, { "Bench", {} }, { "BrickStack", {} },
	-- characters and nature
	{ "NoobNpc", {} }, { "QuestNpc", { seated = false } },
	{ "VoxelTree", {} }, { "VoxelTree", { variant = "bush" }, nil, "VoxelTree (bush)" }, { "VoxelTree", { variant = "snowy" }, nil, "VoxelTree (snowy)" },
	{ "RockCluster", {} }, { "LampPost", {} },
	{ "WorldEntranceBillboard", { name = "LAVA BIOME", icon = "🌋" } }, { "WorldEntranceBillboard", { small = true, name = "Savanna" }, nil, "WorldSign (small)" },
	{ "LaneMarker", { kind = "centerLine" } }, { "LaneMarker", { kind = "sideStrip" }, nil, "LaneMarker (side strip)" },
}

-- Builds the showcase under `parent` (default workspace). Returns the folder.
-- options.includeKits (default true) adds one row per world kit.
function ModelLibrary.buildShowcase(parent: Instance?, options: any?): Folder
	options = options or {}
	local folder = Instance.new("Folder")
	folder.Name = "ModelShowcase"
	local spacing = options.spacing or 48
	local perRow = options.perRow or 6
	local origin = options.origin or CFrame.new(0, 0, 0)
	local report = {}
	local function place(index: number, row: number, name: string, opts: any, label: string)
		local col = index % perRow
		local cf = origin * CFrame.new(col * spacing, 0, row * spacing)
		local ok, model = pcall(ModelLibrary.build, name, cf, opts)
		if not ok then
			warn("[ModelShowcase] " .. name .. " failed: " .. tostring(model))
			return
		end
		model.Parent = folder
		local anchor = Build.invisible("ShowcaseLabel", Vector3.new(1, 1, 1), CFrame.new(), model)
		local bbcf, size = model:GetBoundingBox()
		anchor.CFrame = CFrame.new(bbcf.X, bbcf.Y + size.Y / 2 + 3, bbcf.Z)
		Build.billboard(anchor, { { text = label, color = Color3.new(1, 1, 1) } }, { name = "ShowcaseName", width = 16, height = 2.4 })
		local parts = Build.partCount(model) - 2 -- Root and label anchor do not count
		table.insert(report, string.format("%-28s %4d parts%s", label, parts, parts > 300 and "  <-- over 300" or ""))
	end
	local i = 0
	for _, entry in ModelLibrary.ShowcaseOrder do
		local row = math.floor(i / perRow)
		place(i, row, entry[1], entry[2] or {}, entry[4] or entry[1])
		i += 1
	end
	if options.includeKits ~= false then
		local row = math.floor((i - 1) / perRow) + 2
		for _, worldName in WorldKits.Order do
			local k = 0
			for _, prop in WorldKits.worldKit(worldName) do
				place(k, row, prop.name, { seed = k + 1 }, worldName .. ": " .. prop.name)
				k += 1
				if k % perRow == 0 then
					row += 1
				end
			end
			row += 1
			if k % perRow == 0 then
				row -= 1
			end
		end
	end
	folder.Parent = parent or workspace
	print("[ModelShowcase] part counts\n" .. table.concat(report, "\n"))
	return folder
end

return ModelLibrary

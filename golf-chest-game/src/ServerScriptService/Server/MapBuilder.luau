-- MapBuilder (prompt 1, sections 1-5): generates Workspace.Map from parts.
--   Map/Hub, Map/Lane, Map/Biomes/<World>, Map/ExtraWorlds (empty until section 4)
-- Coordinates: plaza floor at y = 0, plaza centre at the origin, north (the gap and the lane) is -Z.
-- Run from the command bar to bake it into the place:
--   require(game.ServerScriptService.Server.MapBuilder).build()

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage.Shared
local ML = require(Shared.ModelLibrary)
local MapConfig = require(Shared.Config.MapConfig)
local Build = ML.Build
local Pal = ML.Palette

local MapBuilder = {}

local H = MapConfig.Hub
local L = MapConfig.Lane

----------------------------------------------------------------------------------------
-- helpers
----------------------------------------------------------------------------------------
local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- one checkered face of a wall (tiles only on the face that points along -Z of cf)
local function wallFace(parent: Instance, cf: CFrame, width: number, height: number, tile: number, a: Color3, b: Color3)
	local nx = math.max(1, math.floor(width / tile + 0.5))
	local ny = math.max(1, math.floor(height / tile + 0.5))
	local tx, ty = width / nx, height / ny
	for iy = 0, ny - 1 do
		for ix = 0, nx - 1 do
			if (ix + iy) % 2 == 1 then
				Build.part(Vector3.new(tx, ty, 0.1), b, cf * CFrame.new(-width / 2 + (ix + 0.5) * tx, -height / 2 + (iy + 0.5) * ty, -0.06), parent, {
					name = "Tile", decor = true, castShadow = false, studs = { Enum.NormalId.Front },
				})
			end
		end
	end
	local _ = a
end

-- a solid dirt block with a checkered inner face, a grass cap and jagged grass drips
-- (the stair-step rim of reference g.PNG). The inner face points along -Z of cf.
local function grassWall(parent: Instance, cf: CFrame, length: number, height: number, thick: number, seed: number)
	local m = Instance.new("Model")
	m.Name = "Wall"
	Build.brick(Vector3.new(length, height, thick), Pal.CliffA, cf * CFrame.new(0, height / 2, thick / 2), m, { name = "Dirt", studs = { Enum.NormalId.Front } })
	wallFace(m, cf * CFrame.new(0, height / 2, 0), length, height, 8, Pal.CliffA, Pal.CliffB)
	Build.brick(Vector3.new(length, 2, thick), Pal.GrassLight, cf * CFrame.new(0, height + 1, thick / 2), m, { name = "GrassCap", studs = "top" })
	-- drips: 4-stud columns hanging 1 to 2 steps down the inner face
	local rng = Random.new(seed)
	local n = math.floor(length / 4)
	for i = 0, n - 1 do
		local steps = rng:NextInteger(0, 2)
		if steps > 0 then
			local h = steps * 4
			Build.brick(Vector3.new(4, h, 1), (i % 2 == 0) and Pal.GrassLight or Pal.GrassDark, cf * CFrame.new(-length / 2 + 2 + i * 4, height - h / 2, -0.5), m, { name = "Drip", studs = { Enum.NormalId.Front }, decor = true })
		end
	end
	m.Parent = parent
	return m
end

local function place(model: Model, parent: Instance, name: string?)
	if name then
		model.Name = name
	end
	model.Parent = parent
	return model
end

----------------------------------------------------------------------------------------
-- Hub (square island, reference_3_hub_square)
----------------------------------------------------------------------------------------
function MapBuilder.buildHub(map: Instance)
	local hub = folder("Hub", map)
	local S, P2, T, WH = H.size, H.plaza, H.wallThickness, H.wallHeight
	local half, ph = S / 2, P2 / 2

	-- island body: one block under everything, checkered dirt cliff on the four outer faces
	local body = Build.part(Vector3.new(S, H.cliffDepth, S), Pal.CliffA, CFrame.new(0, -H.cliffDepth / 2 - 0.5, 0), hub, { name = "IslandBody" })
	local cliffs = Instance.new("Model")
	cliffs.Name = "Cliffs"
	for k = 0, 3 do
		local rot = CFrame.Angles(0, k * math.pi / 2, 0)
		wallFace(cliffs, rot * CFrame.new(0, (WH - H.cliffDepth) / 2, half) * CFrame.Angles(0, math.pi, 0), S, WH + H.cliffDepth, 8, Pal.CliffA, Pal.CliffB)
	end
	cliffs.Parent = hub
	local _ = body

	-- sunken plaza: green checker
	place(Build.checker(Vector3.new(P2, 1, P2), Pal.GrassLight, Pal.GrassDark, 8, CFrame.new(0, -0.5, 0), nil, { name = "Plaza" }), hub)

	-- ring wall (30 thick, 20 high) with the gap on the north side
	local ring = folder("RingWall", hub)
	local gap = H.gapWidth
	-- south, east, west walls: full length; inner face toward the plaza
	grassWall(ring, CFrame.new(0, 0, ph) , S, WH, T, 1)
	grassWall(ring, CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, 0, ph), P2, WH, T, 2)
	grassWall(ring, CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(0, 0, ph), P2, WH, T, 3)
	-- north wall in two pieces around the gap
	local seg = (S - gap) / 2
	grassWall(ring, CFrame.Angles(0, math.pi, 0) * CFrame.new(-(gap / 2 + seg / 2), 0, ph), seg, WH, T, 4)
	grassWall(ring, CFrame.Angles(0, math.pi, 0) * CFrame.new(gap / 2 + seg / 2, 0, ph), seg, WH, T, 5)
	-- the gap's side faces
	for _, side in { -1, 1 } do
		local cf = CFrame.new(side * gap / 2, 0, -(ph + T / 2)) * CFrame.Angles(0, side * math.rad(90), 0)
		wallFace(ring, cf * CFrame.new(0, WH / 2, 0), T, WH, 8, Pal.CliffA, Pal.CliffB)
	end

	-- tan checker path from the station to the gap, continuing as the lane bridge
	place(Build.checker(Vector3.new(gap, 0.4, ph - 18 + T), Pal.PathTan, Pal.PathTanDark, 8, CFrame.new(0, 0.2, -(18 + (ph - 18 + T) / 2)), nil, { name = "Path" }), hub)

	-- props (positions relative to the plaza centre; stalls face south toward the spawn)
	local props = folder("Props", hub)
	local south = CFrame.Angles(0, math.pi, 0)
	place(ML.build("GolfPracticeStation", CFrame.new(0, 0, 0)), props)
	place(ML.build("SellStall", CFrame.new(-50, 0, 52) * south), props)
	place(ML.build("TreasureChestShop", CFrame.new(46, 0, 52) * south), props)
	place(ML.build("EventFreezeCapsule", CFrame.new(66, 0, 44)), props)
	place(ML.build("QuestNpcDesk", CFrame.new(66, 0, 28) * south), props)
	place(ML.build("AdventCalendarHouse", CFrame.new(-36, 0, -32) * south), props)
	-- daily rewards are GUI only (the Daily button on the left rail), no station in the world
	place(ML.build("LeaderboardWall", CFrame.new(-30, 0, -78) * south), props)
	for i, p in { { 48, 64 }, { 74, 62 }, { 58, 70 } } do
		place(ML.build("BlueCrate", CFrame.new(p[1], 0, p[2]) * CFrame.Angles(0, i * 0.4, 0)), props)
	end
	place(ML.build("Bench", CFrame.new(20, 0, 66) * south), props)
	place(ML.build("BrickStack", CFrame.new(-70, 0, 70)), props)
	-- snowflakes drifting near the event area
	local snow = Build.invisible("SnowArea", Vector3.new(30, 1, 30), CFrame.new(64, 30, 40), props)
	Build.particles(snow, { name = "Snow", rate = 8, speedMin = 1, speedMax = 2, lifeMin = 8, lifeMax = 12, size = 0.4, spread = 30, acceleration = Vector3.new(0, -0.5, 0), lightEmission = 0.3 })

	-- trees on the ring wall
	local trees = folder("Trees", hub)
	local rng = Random.new(42)
	for i = 1, 16 do
		local k = (i - 1) % 4
		local along = rng:NextNumber(-S / 2 + 12, S / 2 - 12)
		local depth = ph + rng:NextNumber(6, T - 6)
		local pos = CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(along, WH + 2, depth)
		if not (k == 2 and math.abs(along) < gap) then
			place(ML.build("VoxelTree", pos, { seed = i }), trees)
		end
	end

	-- pens: four along the back, four along the sides (rotated), all empty until owned
	local pens = folder("Pens", hub)
	local pw, pd = 32, 24
	local spots = {
		{ -28, -62, 0 }, { 28, -62, 0 }, { -62, -62, 0 }, { 62, -62, 0 },
		{ -66, -26, 90 }, { 66, -26, 90 }, { -66, 8, 90 }, { 66, 8, 90 },
	}
	for i = 1, math.min(H.maxPens, #spots) do
		local s = spots[i]
		local pen = ML.build("PetPen", CFrame.new(s[1], 0, s[2]) * CFrame.Angles(0, math.rad(s[3]), 0), {
			fence = (i % 2 == 0) and "brown" or "blue", width = pw, depth = pd, owner = "EMPTY PEN",
		})
		pen.Name = "Pen" .. i
		pen:SetAttribute("OwnerUserId", 0)
		pen.Parent = pens
	end

	-- spawn: plaza centre, slightly south of the practice station
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(0, 0.1, 30)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = hub
	return hub
end

----------------------------------------------------------------------------------------
-- Lane and worlds (reference_6_lane): green road with a white line, worlds in side zones
----------------------------------------------------------------------------------------
function MapBuilder.laneStartZ(): number
	return -(H.plaza / 2 + H.wallThickness)
end

function MapBuilder.zoneRange(worldIndex: number): (number, number)
	local z0 = MapBuilder.laneStartZ() - L.startBridge - (worldIndex - 1) * L.zoneLength
	return z0, z0 - L.zoneLength
end

function MapBuilder.buildLane(map: Instance)
	local lane = folder("Lane", map)
	local biomes = folder("Biomes", map)
	local z0 = MapBuilder.laneStartZ()
	local W, strip, Z = L.width, L.sideStrip, L.sideZoneWidth
	local worlds = MapConfig.Worlds
	local total = L.startBridge + #worlds * L.zoneLength
	local laneEndZ = z0 - total

	-- swing spot on the start bridge: a tee with the Golf Treasure Chest (the chest you hit)
	local swing = Instance.new("Model")
	swing.Name = "SwingSpot"
	local teeCf = CFrame.new(3, 0, z0 - 24)
	local tee = ML.build("Tee", teeCf)
	tee.Parent = swing
	local chest = ML.build("GolfTreasureChest", teeCf * CFrame.new(0, tee:GetAttribute("TopY") or 1.8, 0) * CFrame.Angles(0, math.pi, 0), { scale = 0.6 })
	chest.Name = "TeeChest"
	chest.Parent = swing
	local pad = Build.invisible("PromptPart", Vector3.new(8, 4, 8), CFrame.new(0, 2, z0 - 18), swing)
	Build.prompt(pad, "Swing", "Swing", swing)
	swing.PrimaryPart = pad
	swing.Parent = lane

	-- start bridge: tan checker, as wide as the lane plus strips
	place(Build.checker(Vector3.new(W + strip * 2, 1, L.startBridge), Pal.PathTan, Pal.PathTanDark, 8, CFrame.new(0, -0.5, z0 - L.startBridge / 2), nil, { name = "StartBridge" }), lane)

	local function sideX(side: number, inner: number, width: number): number
		return side * (W / 2 + inner + width / 2)
	end

	for i, w in worlds do
		local za, zb = MapBuilder.zoneRange(i)
		local len = za - zb
		local mid = (za + zb) / 2
		local segment = folder(string.format("%02d_%s", i, w.name), lane)
		-- road
		local roadA = MapConfig.Lane.laneTintByWorld and w.ground[1] or Pal.GrassLight
		local roadB = MapConfig.Lane.laneTintByWorld and w.ground[2] or Pal.GrassDark
		place(Build.checker(Vector3.new(W, 1, len), roadA, roadB, 10, CFrame.new(0, -0.5, mid), nil, { name = "Road" }), segment)
		Build.part(Vector3.new(1, 0.12, len), Pal.White, CFrame.new(0, 0.06, mid), segment, { name = "CenterLine", castShadow = false })
		for _, side in { -1, 1 } do
			place(Build.checker(Vector3.new(strip, 1, len), Pal.PathTan, Pal.PathTanDark, 6, CFrame.new(sideX(side, 0, strip), -0.4, mid), nil, { name = "SideStrip" }), segment)
		end
		-- world zone on its side, plain grass zone on the other side
		local biome = folder(w.name, biomes)
		biome:SetAttribute("WorldIndex", i)
		biome:SetAttribute("ZoneStart", za)
		biome:SetAttribute("ZoneEnd", zb)
		biome:SetAttribute("Sky", w.sky)
		for _, side in { -1, 1 } do
			local own = side == w.side
			local a = own and w.ground[1] or Pal.GrassLight
			local b = own and w.ground[2] or Pal.GrassDark
			place(Build.checker(Vector3.new(Z, 1, len), a, b, 10, CFrame.new(sideX(side, strip, Z), -0.6, mid), nil, { name = own and "ZoneGround" or "GrassGround" }), own and biome or segment)
			-- canyon wall beyond the zone, inner face toward the lane
			local wallX = side * (W / 2 + strip + Z)
			grassWall(segment, CFrame.new(wallX, -0.5, mid) * CFrame.Angles(0, side * math.rad(90), 0), len, L.wallHeight, L.wallThickness, i * 10 + side)
		end
		-- props from the world kit, scattered in the zone
		local kit = ML.worldKit(w.name)
		local weighted, landmarks = {}, {}
		for _, prop in kit do
			if prop.landmark then
				table.insert(landmarks, prop)
			else
				for _ = 1, prop.weight do
					table.insert(weighted, prop)
				end
			end
		end
		local rng = Random.new(1000 + i)
		local zoneX = sideX(w.side, strip, Z)
		if #weighted > 0 then
			for n = 1, 14 do
				local prop = weighted[rng:NextInteger(1, #weighted)]
				local x = zoneX + rng:NextNumber(-Z / 2 + 6, Z / 2 - 6)
				local z = za - 30 - rng:NextNumber(0, len - 60)
				place(prop.build(CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), n), biome)
			end
		end
		for n, prop in landmarks do
			local z = zb + 40 + (n - 1) * 70
			place(prop.build(CFrame.new(zoneX, 0, z) * CFrame.Angles(0, math.rad(90 * w.side), 0), n), biome)
		end
		-- a few trees on the plain side
		for n = 1, 4 do
			local x = sideX(-w.side, strip, Z) + rng:NextNumber(-Z / 2 + 6, Z / 2 - 6)
			place(ML.build("VoxelTree", CFrame.new(x, 0, za - 40 - n * 60), { seed = i * 7 + n }), segment)
		end
		-- wooden sign at the zone start, entrance billboard over the lane
		place(ML.build("WorldEntranceBillboard", CFrame.new(zoneX + w.side * 4, 0, za - 8) * CFrame.Angles(0, math.pi, 0), { small = true, name = w.name }), biome)
		local anchor = Build.invisible("EntranceLabel", Vector3.new(1, 1, 1), CFrame.new(0, 18, za), segment)
		Build.billboard(anchor, { { text = w.name .. " " .. w.icon, color = Pal.White } }, { name = "WorldName", width = 30, height = 5, maxDistance = 400 })
	end
	-- end cap
	Build.brick(Vector3.new(W + 2 * (strip + Z), 30, 10), Pal.CliffA, CFrame.new(0, 14, laneEndZ - 5), lane, { name = "EndWall", studs = "all" })
	lane:SetAttribute("StartZ", z0)
	lane:SetAttribute("EndZ", laneEndZ)
	return lane
end

----------------------------------------------------------------------------------------
-- Lighting (bright daytime, saturated, slight bloom) and the void kill plane
----------------------------------------------------------------------------------------
function MapBuilder.applyLighting()
	local cfg = MapConfig.Lighting
	Lighting.ClockTime = cfg.clockTime
	Lighting.Brightness = cfg.brightness
	Lighting.GlobalShadows = true
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 150, 170)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.3
	local function ensure(class: string, name: string)
		local e = Lighting:FindFirstChild(name)
		if not e then
			e = Instance.new(class)
			e.Name = name
			e.Parent = Lighting
		end
		return e
	end
	local bloom = ensure("BloomEffect", "MapBloom") :: BloomEffect
	bloom.Intensity = cfg.bloomIntensity
	bloom.Size = 24
	bloom.Threshold = cfg.bloomThreshold
	local cc = ensure("ColorCorrectionEffect", "MapColor") :: ColorCorrectionEffect
	cc.Saturation = cfg.saturation
	cc.Contrast = 0.08
	local atmo = ensure("Atmosphere", "MapAtmosphere") :: Atmosphere
	atmo.Density = cfg.atmosphereDensity
	atmo.Color = cfg.atmosphereColor
	atmo.Decay = Color3.fromRGB(92, 140, 220)
	atmo.Haze = 0.6
	atmo.Glare = 0.2
	local sky = ensure("Sky", "MapSky") :: Sky
	sky.SunAngularSize = 14
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not clouds then
		clouds = Instance.new("Clouds")
		clouds.Parent = workspace.Terrain
	end
	clouds.Cover = 0.55
	clouds.Density = 0.75
	clouds.Color = Color3.fromRGB(255, 255, 255)
	workspace.FallenPartsDestroyHeight = cfg.killPlaneY
end

function MapBuilder.build(): Instance
	local old = workspace:FindFirstChild("Map")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	MapBuilder.buildHub(map)
	MapBuilder.buildLane(map)
	folder("ExtraWorlds", map)
	-- kill plane under the island (the void): touching it resets the character
	local kill = Build.invisible("KillPlane", Vector3.new(4000, 4, 6000), CFrame.new(0, MapConfig.Lighting.killPlaneY + 20, -2000), map)
	kill.CanTouch = true
	kill.Touched:Connect(function(hit)
		local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = 0
		end
	end)
	map.Parent = workspace
	MapBuilder.applyLighting()
	return map
end

return MapBuilder

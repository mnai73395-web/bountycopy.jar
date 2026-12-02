-- Build: the low-level helpers every model uses (prompt 4, section 0).
-- brick(), checker(), stairRim(), labels, prompts and decoration flags live here so that
-- every model gets the same stud look, collision rules and interaction hooks.

local CollectionService = game:GetService("CollectionService")

local Palette = require(script.Parent.Parent.Palette)

local Build = {}

local FACES = { Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
local SIDE_FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }

-- Adds the tiled stud texture to the given faces of a part.
-- studs = "top" (default), "all", "sides", "front" or a list of NormalIds.
function Build.studs(part: BasePart, studs: any?)
	local faces
	if studs == nil or studs == "top" then
		faces = { Enum.NormalId.Top }
	elseif studs == "all" then
		faces = FACES
	elseif studs == "sides" then
		faces = SIDE_FACES
	elseif studs == "topsides" then
		faces = { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
	elseif studs == "front" then
		faces = { Enum.NormalId.Front }
	elseif type(studs) == "table" then
		faces = studs
	else
		return
	end
	for _, face in faces do
		local t = Instance.new("Texture")
		t.Name = "Studs"
		t.Texture = Palette.StudTexture
		t.Face = face
		t.StudsPerTileU = Palette.StudsPerTile
		t.StudsPerTileV = Palette.StudsPerTile
		t.Transparency = Palette.StudTransparency
		t.Parent = part
	end
end

-- Plain anchored part. shape: "Block" (default), "Cylinder", "Ball", "Wedge", "CornerWedge".
function Build.part(size: Vector3, color: Color3, cf: CFrame, parent: Instance?, opts: any?): BasePart
	opts = opts or {}
	local p: BasePart
	if opts.shape == "Wedge" then
		p = Instance.new("WedgePart")
	elseif opts.shape == "CornerWedge" then
		p = Instance.new("CornerWedgePart")
	else
		local block = Instance.new("Part")
		if opts.shape == "Cylinder" then
			block.Shape = Enum.PartType.Cylinder
		elseif opts.shape == "Ball" then
			block.Shape = Enum.PartType.Ball
		end
		p = block
	end
	p.Name = opts.name or "Part"
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = opts.material or Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = opts.castShadow ~= false
	if opts.transparency then
		p.Transparency = opts.transparency
	end
	if opts.reflectance then
		p.Reflectance = opts.reflectance
	end
	if opts.decor then
		Build.decor(p)
	end
	if opts.studs then
		Build.studs(p, opts.studs)
	end
	p.Parent = parent
	return p
end

-- The standard studded brick (prompt 4: "brick(size, color, cframe, parent)").
-- Top face is always studded; opts.studs can widen it ("all", "sides", ...).
function Build.brick(size: Vector3, color: Color3, cf: CFrame, parent: Instance?, opts: any?): BasePart
	opts = opts or {}
	if opts.studs == nil then
		opts.studs = "top"
	end
	return Build.part(size, color, cf, parent, opts)
end

-- Neon strip: glows, never collides, casts no shadow.
function Build.neon(size: Vector3, color: Color3, cf: CFrame, parent: Instance?, opts: any?): BasePart
	opts = opts or {}
	opts.material = Enum.Material.Neon
	opts.decor = true
	opts.castShadow = false
	local p = Build.part(size, color, cf, parent, opts)
	p:SetAttribute("Neon", true)
	return p
end

-- Upright cylinder (Roblox cylinders run along X, so rotate them to stand on Y).
function Build.cylinder(diameter: number, height: number, color: Color3, cf: CFrame, parent: Instance?, opts: any?): BasePart
	opts = opts or {}
	opts.shape = "Cylinder"
	return Build.part(Vector3.new(height, diameter, diameter), color, cf * CFrame.Angles(0, 0, math.rad(90)), parent, opts)
end

function Build.ball(diameter: number, color: Color3, cf: CFrame, parent: Instance?, opts: any?): BasePart
	opts = opts or {}
	opts.shape = "Ball"
	return Build.part(Vector3.new(diameter, diameter, diameter), color, cf, parent, opts)
end

-- Ring of small segments (no torus part in Roblox). Lies flat on the XZ plane.
function Build.ring(radius: number, thickness: number, height: number, color: Color3, cf: CFrame, parent: Instance?, opts: any?): Model
	opts = opts or {}
	local m = Instance.new("Model")
	m.Name = opts.name or "Ring"
	local segments = opts.segments or 16
	local gap = opts.gap or 0
	local arc = (2 * math.pi * radius) / segments
	for i = 0, segments - 1 do
		local a = (i + 0.5) / segments * math.pi * 2
		local seg = cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -radius)
		local overlap = (gap > 0) and thickness * 0.3 or thickness * 0.9
		local size = Vector3.new(arc * (1 - gap) + overlap, height, thickness)
		if opts.neon then
			Build.neon(size, color, seg, m, { transparency = opts.transparency })
		else
			Build.part(size, color, seg, m, { decor = true, material = opts.material, transparency = opts.transparency })
		end
	end
	m.Parent = parent
	return m
end

-- Two-tone checker (prompt 4: "checker(size, colorA, colorB, tile = 8)").
-- Uses one base part plus tiles of colorB; runs of the same tile in a row are merged
-- so a W x D floor costs about (W/tile * D/tile) / 2 parts. With Palette.CheckerTexture
-- set, it costs a single part.
function Build.checker(size: Vector3, colorA: Color3, colorB: Color3, tile: number?, cf: CFrame, parent: Instance?, opts: any?): Model
	opts = opts or {}
	local t = tile or 8
	local m = Instance.new("Model")
	m.Name = opts.name or "Checker"
	local base = Build.brick(size, colorA, cf, m, { name = "Base", studs = opts.studs or "top", material = opts.material })
	if Palette.CheckerTexture ~= "" and not opts.forceTiles then
		local tex = Instance.new("Texture")
		tex.Name = "Checker"
		tex.Texture = Palette.CheckerTexture
		tex.Face = Enum.NormalId.Top
		tex.Color3 = colorB
		tex.StudsPerTileU = t * 2
		tex.StudsPerTileV = t * 2
		tex.Parent = base
	else
		local nx = math.max(1, math.floor(size.X / t + 0.5))
		local nz = math.max(1, math.floor(size.Z / t + 0.5))
		local tx, tz = size.X / nx, size.Z / nz
		local lift = opts.lift or 0.02
		for iz = 0, nz - 1 do
			for ix = 0, nx - 1 do
				if (ix + iz) % 2 == 1 then
					local x = -size.X / 2 + (ix + 0.5) * tx
					local z = -size.Z / 2 + (iz + 0.5) * tz
					Build.part(
						Vector3.new(tx, 0.05, tz),
						colorB,
						cf * CFrame.new(x, size.Y / 2 + lift, z),
						m,
						{ name = "Tile", decor = true, studs = opts.studs or "top", castShadow = false, material = opts.material }
					)
				end
			end
		end
	end
	m.PrimaryPart = base
	m.Parent = parent
	return m
end

-- Vertical checker on a wall face (front = -Z of cf). Used for dirt cliffs.
function Build.checkerWall(width: number, height: number, depth: number, colorA: Color3, colorB: Color3, tile: number?, cf: CFrame, parent: Instance?): Model
	local t = tile or 4
	local m = Instance.new("Model")
	m.Name = "CheckerWall"
	Build.brick(Vector3.new(width, height, depth), colorA, cf, m, { name = "Base", studs = "all" })
	local nx = math.max(1, math.floor(width / t + 0.5))
	local ny = math.max(1, math.floor(height / t + 0.5))
	local tx, ty = width / nx, height / ny
	for iy = 0, ny - 1 do
		for ix = 0, nx - 1 do
			if (ix + iy) % 2 == 1 then
				local x = -width / 2 + (ix + 0.5) * tx
				local y = -height / 2 + (iy + 0.5) * ty
				for _, side in { -1, 1 } do
					Build.part(Vector3.new(tx, ty, 0.05), colorB, cf * CFrame.new(x, y, side * (depth / 2 + 0.02)), m, {
						name = "Tile",
						decor = true,
						castShadow = false,
						studs = { side < 0 and Enum.NormalId.Front or Enum.NormalId.Back },
					})
				end
			end
		end
	end
	m.Parent = parent
	return m
end

-- Jagged stair-step rim (prompt 4: "stairRim(length, height, step = 4)").
-- A row of step x step columns along local X whose heights zig-zag in whole steps,
-- so the edge reads as a pixel staircase, never a straight line.
function Build.stairRim(length: number, height: number, step: number?, cf: CFrame, parent: Instance?, opts: any?): Model
	opts = opts or {}
	local s = step or 4
	local m = Instance.new("Model")
	m.Name = opts.name or "StairRim"
	local rng = Random.new(opts.seed or 7)
	local n = math.max(1, math.floor(length / s + 0.5))
	local w = length / n
	local colorA = opts.colorA or Palette.GrassLight
	local colorB = opts.colorB or Palette.GrassDark
	local maxDrop = opts.maxDrop or 2
	local drop = 0
	for i = 0, n - 1 do
		-- random walk of the drop, so the rim climbs and falls like a staircase
		local r = rng:NextInteger(-1, 1)
		drop = math.clamp(drop + r, 0, maxDrop)
		local h = math.max(s, height - drop * s)
		local x = -length / 2 + (i + 0.5) * w
		Build.brick(Vector3.new(w, h, s), (i % 2 == 0) and colorA or colorB, cf * CFrame.new(x, h / 2, 0), m, { name = "Step", studs = "topsides" })
	end
	m.Parent = parent
	return m
end

-- Decoration: no collision, no queries, no touches (prompt 4, section 0).
function Build.decor(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- Makes every part of a model decoration.
function Build.decorAll(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			Build.decor(d)
		end
	end
end

-- Invisible helper part (hitboxes, regions, prompt parts).
function Build.invisible(name: string, size: Vector3, cf: CFrame, parent: Instance?): BasePart
	local p = Build.part(size, Color3.new(1, 1, 1), cf, parent, { name = name, transparency = 1, castShadow = false })
	p.CanCollide = false
	return p
end

-- Floating label (prompt 4: BillboardGui, dark UIStroke outline, bold rounded font,
-- max distance 120). lines = { {text, color, size(scale 0-1)}, ... } top to bottom.
function Build.billboard(adornee: BasePart, lines: { any }, opts: any?): BillboardGui
	opts = opts or {}
	local gui = Instance.new("BillboardGui")
	gui.Name = opts.name or "Label"
	gui.Size = UDim2.fromScale(opts.width or 14, opts.height or 4)
	gui.StudsOffsetWorldSpace = opts.offset or Vector3.new(0, 0, 0)
	gui.MaxDistance = opts.maxDistance or 120
	gui.LightInfluence = 0
	gui.AlwaysOnTop = opts.alwaysOnTop == true
	gui.ResetOnSpawn = false
	gui.Adornee = adornee
	local container: Instance = gui
	if opts.background then
		local frame = Instance.new("Frame")
		frame.Name = "Background"
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = opts.background
		frame.BackgroundTransparency = opts.backgroundTransparency or 0.1
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.2, 0)
		corner.Parent = frame
		if opts.border then
			local border = Instance.new("UIStroke")
			border.Color = opts.border
			border.Thickness = 3
			border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			border.Parent = frame
		end
		frame.Parent = gui
		container = frame
	end
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Vertical
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = container
	for i, line in lines do
		local label = Instance.new("TextLabel")
		label.Name = line.name or ("Line" .. i)
		label.LayoutOrder = i
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, line.size or (1 / #lines))
		label.Text = line.text
		label.TextColor3 = line.color or Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Font = line.font or Enum.Font.FredokaOne
		label.Parent = container
		local stroke = Instance.new("UIStroke")
		stroke.Color = line.stroke or Color3.fromRGB(20, 20, 30)
		stroke.Thickness = line.strokeThickness or 3
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
	end
	gui.Parent = adornee
	return gui
end

-- Text painted on one face of a part (signs, boards, emblems).
function Build.surfaceText(part: BasePart, face: Enum.NormalId, text: string, color: Color3, opts: any?): (SurfaceGui, TextLabel)
	opts = opts or {}
	local gui = Instance.new("SurfaceGui")
	gui.Name = opts.name or "SurfaceText"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = opts.pixelsPerStud or 40
	gui.LightInfluence = opts.lightInfluence or 0
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Font = opts.font or Enum.Font.FredokaOne
	label.Parent = gui
	if opts.stroke ~= false then
		local stroke = Instance.new("UIStroke")
		stroke.Color = opts.strokeColor or Color3.fromRGB(20, 20, 30)
		stroke.Thickness = opts.strokeThickness or 3
		stroke.Parent = label
	end
	gui.Parent = part
	return gui, label
end

-- Interaction hook (prompt 4: ProximityPrompt on PromptPart, tag Interactable, attribute Action).
function Build.prompt(promptPart: BasePart, action: string, actionText: string, model: Model?)
	promptPart.Name = "PromptPart"
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = actionText
	pp.ObjectText = ""
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = promptPart
	local target = model or promptPart
	CollectionService:AddTag(target, "Interactable")
	target:SetAttribute("Action", action)
	return pp
end

-- Particles with the built-in sparkle texture (no external assets).
function Build.particles(parent: Instance, opts: any?): ParticleEmitter
	opts = opts or {}
	local e = Instance.new("ParticleEmitter")
	e.Name = opts.name or "Particles"
	e.Texture = opts.texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(opts.color or Color3.new(1, 1, 1))
	e.LightEmission = opts.lightEmission or 1
	e.Rate = opts.rate or 8
	e.Lifetime = NumberRange.new(opts.lifeMin or 0.8, opts.lifeMax or 1.6)
	e.Speed = NumberRange.new(opts.speedMin or 0.5, opts.speedMax or 2)
	e.SpreadAngle = Vector2.new(opts.spread or 180, opts.spread or 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, opts.size or 0.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(opts.transparency or 0.1)
	e.Acceleration = opts.acceleration or Vector3.new(0, 0, 0)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Enabled = opts.enabled ~= false
	e.Parent = parent
	return e
end

function Build.light(parent: Instance, color: Color3, range: number?, brightness: number?): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 8
	l.Brightness = brightness or 1
	l.Shadows = false
	l.Parent = parent
	return l
end

-- A new model with an anchored, invisible Root at the model origin (prompt 4: PrimaryPart = Root).
function Build.model(name: string, rootSize: Vector3?): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = name
	local root = Build.invisible("Root", rootSize or Vector3.new(1, 1, 1), CFrame.new(), m)
	root.CanQuery = false
	root.CanTouch = false
	m.PrimaryPart = root
	return m, root
end

-- Counts parts of a model (prompt 4: at most 300 parts per model).
function Build.partCount(model: Instance): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- Deterministic small helpers for props
function Build.rng(seed: number?)
	return Random.new(seed or 1)
end

function Build.lerpColor(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end

return Build

-- Golf set (prompt 4, section 1): GolfTreasureChest + PracticeChest, GolfClub, GolfBall, Tee.
-- The practice station itself lives in PracticeStation.luau.

local RunService = game:GetService("RunService")

local Build = require(script.Parent.Build)
local Palette = require(script.Parent.Parent.Palette)

local Golf = {}

----------------------------------------------------------------------------------------
-- Chest skins (looks only; the shop names stay neutral)
----------------------------------------------------------------------------------------
local function c(h: string): Color3
	return Color3.fromHex(h)
end

Golf.ChestSkins = {
	{ name = "Wooden", wood = c("#8B5A3C"), woodDark = c("#5E3A24"), trim = c("#F2C14E"), trimMaterial = Enum.Material.Plastic, glow = c("#FFD27A"), wingScale = 1.0, sparkles = false },
	{ name = "Iron", wood = c("#6E7681"), woodDark = c("#3F454E"), trim = c("#C9CED6"), trimMaterial = Enum.Material.Metal, glow = c("#DDE6F2"), wingScale = 1.0, sparkles = false },
	{ name = "Bronze", wood = c("#7A4A2A"), woodDark = c("#4E2E19"), trim = c("#CD7F32"), trimMaterial = Enum.Material.Metal, glow = c("#FFB37A"), wingScale = 1.05, sparkles = false },
	{ name = "Silver", wood = c("#9AA3AD"), woodDark = c("#5F6770"), trim = c("#EEF2F6"), trimMaterial = Enum.Material.Metal, glow = c("#FFFFFF"), wingScale = 1.1, sparkles = false },
	{ name = "Golden", wood = c("#B9822F"), woodDark = c("#7A5318"), trim = c("#FFD54A"), trimMaterial = Enum.Material.Metal, glow = c("#FFE07A"), wingScale = 1.15, sparkles = true },
	{ name = "Emerald", wood = c("#2E7D4F"), woodDark = c("#1B4D30"), trim = c("#7CF2A8"), trimMaterial = Enum.Material.Plastic, glow = c("#5CFF9D"), wingScale = 1.2, sparkles = true },
	{ name = "Ruby", wood = c("#A3263A"), woodDark = c("#661624"), trim = c("#FF8FA3"), trimMaterial = Enum.Material.Plastic, glow = c("#FF4D6D"), wingScale = 1.25, sparkles = true },
	{ name = "Sapphire", wood = c("#1F4FA3"), woodDark = c("#122F66"), trim = c("#8FC8FF"), trimMaterial = Enum.Material.Plastic, glow = c("#4DA3FF"), wingScale = 1.3, sparkles = true },
	{ name = "Crystal", wood = c("#BDEFFF"), woodDark = c("#7FC7E0"), trim = c("#FFFFFF"), trimMaterial = Enum.Material.Glass, glow = c("#CFF6FF"), wingScale = 1.4, sparkles = true },
	{ name = "Cosmic", wood = c("#3B1F6E"), woodDark = c("#1E0F3D"), trim = c("#C77DFF"), trimMaterial = Enum.Material.Neon, glow = c("#B15CFF"), wingScale = 1.5, sparkles = true },
}

function Golf.chestSkin(tier: number?)
	local t = math.clamp(math.floor(tier or 1), 1, #Golf.ChestSkins)
	return Golf.ChestSkins[t]
end

----------------------------------------------------------------------------------------
-- GolfTreasureChest
----------------------------------------------------------------------------------------
-- Chest frame (scale 1): body 4 x 3 x 3 from y = 0 to 3, lid 4 x 1.6 x 3 from y = 3 to 4.6.
-- Front (lock side) faces -Z. Every part carries attribute Section = Body / Lid / Wing
-- so setHeight() and openChest() can move them.
local BODY_H = 3
local LID_H = 1.6

local function section(p: Instance, name: string)
	p:SetAttribute("Section", name)
	return p
end

local function buildChest(name: string, options: any)
	options = options or {}
	local s = options.scale or 1
	local skin = Golf.chestSkin(options.tier or 1)
	local lite = options.lite == true
	local m, root = Build.model(name, Vector3.new(4, 4.6, 3) * s)
	root.CFrame = CFrame.new(0, 2.3 * s, 0)
	local function v(x, y, z)
		return Vector3.new(x * s, y * s, z * s)
	end
	local function at(x, y, z)
		return CFrame.new(x * s, y * s, z * s)
	end
	local trimOpts = { material = skin.trimMaterial }

	if lite then
		-- decorative low-part chest (stacks, shop displays): 9 parts
		local body = Build.brick(v(4, 3, 3), skin.wood, at(0, 1.5, 0), m, { name = "Plank", studs = false })
		section(body, "Body")
		section(Build.brick(v(4, 0.9, 3), skin.wood:Lerp(skin.woodDark, 0.12), at(0, 3.45, 0), m, { name = "LidBase", studs = "top" }), "Lid")
		section(Build.brick(v(4, 0.7, 1.6), skin.wood, at(0, 4.25, 0), m, { name = "LidTop", studs = "top" }), "Lid")
		for _, x in { -1.05, 1.05 } do
			section(Build.part(v(0.45, 4.62, 3.1), skin.trim, at(x, 2.31, 0), m, { name = "Band", material = skin.trimMaterial }), "Body")
		end
		section(Build.part(v(1.1, 1.3, 0.22), skin.trim, at(0, 2.8, -1.6), m, { name = "Lock", material = skin.trimMaterial }), "Lock")
		for _, side in { -1, 1 } do
			local cf = at(side * 2.05, 2.8, 0.4) * CFrame.Angles(0, 0, math.rad(24) * side) * CFrame.new(side * 1.8 * s / 2, 0, 0)
			section(Build.part(Vector3.new(1.8 * s, 0.7 * s, 0.28 * s), Palette.White, cf, m, { name = "Wing", decor = true }), "Wing")
		end
		m:SetAttribute("Tier", options.tier or 1)
		m:SetAttribute("Scale", s)
		m:SetAttribute("BodyHeight", BODY_H * s)
		m:SetAttribute("LidHeight", LID_H * s)
		return m, root
	end

	-- body: dark core with three planks, the gaps between planks read as plank lines
	local core = Build.part(v(3.8, 2.9, 2.8), skin.woodDark, at(0, 1.5, 0), m, { name = "Core" })
	section(core, "Body")
	do
		for i = 0, 2 do
			local tone = (i % 2 == 0) and skin.wood or skin.wood:Lerp(skin.woodDark, 0.18)
			section(Build.brick(v(4, 0.92, 3), tone, at(0, 0.46 + i, 0), m, { name = "Plank", studs = false }), "Body")
		end
	end

	-- lid: three stepped layers so the top reads as curved
	section(Build.part(v(4.04, 0.12, 3.04), skin.woodDark, at(0, 3.0, 0), m, { name = "Seam" }), "Lid")
	section(Build.brick(v(4, 0.6, 3), skin.wood, at(0, 3.3, 0), m, { name = "LidBase", studs = "topsides" }), "Lid")
	section(Build.brick(v(4, 0.5, 2.4), skin.wood:Lerp(skin.woodDark, 0.1), at(0, 3.85, 0), m, { name = "LidMid", studs = "topsides" }), "Lid")
	section(Build.brick(v(4, 0.5, 1.4), skin.wood, at(0, 4.35, 0), m, { name = "LidTop", studs = "topsides" }), "Lid")

	-- gold corner posts on the body and the lid base
	for _, x in { -1.9, 1.9 } do
		for _, z in { -1.4, 1.4 } do
			section(Build.part(v(0.4, 3.02, 0.4), skin.trim, at(x, 1.5, z), m, { name = "Trim", material = trimOpts.material }), "Body")
			if not lite then
				section(Build.part(v(0.4, 0.62, 0.4), skin.trim, at(x, 3.3, z), m, { name = "Trim", material = trimOpts.material }), "Lid")
			end
		end
	end
	-- two vertical gold bands wrapping body and lid (the reference photos show two bands)
	for _, x in { -1.05, 1.05 } do
		section(Build.part(v(0.45, 3.02, 3.1), skin.trim, at(x, 1.5, 0), m, { name = "Band", material = trimOpts.material }), "Body")
		section(Build.part(v(0.45, 0.64, 3.1), skin.trim, at(x, 3.3, 0), m, { name = "Band", material = trimOpts.material }), "Lid")
		if not lite then
			section(Build.part(v(0.45, 0.54, 2.5), skin.trim, at(x, 3.85, 0), m, { name = "Band", material = trimOpts.material }), "Lid")
			section(Build.part(v(0.45, 0.54, 1.5), skin.trim, at(x, 4.35, 0), m, { name = "Band", material = trimOpts.material }), "Lid")
		end
	end
	-- gold rim along the lid seam (front and back)
	if not lite then
		for _, z in { -1.52, 1.52 } do
			section(Build.part(v(4.1, 0.28, 0.12), skin.trim, at(0, 2.95, z), m, { name = "Rim", material = trimOpts.material }), "Body")
		end
	end

	-- lock plate with keyhole and a white "?"
	local lock = section(Build.part(v(1.1, 1.3, 0.22), skin.trim, at(0, 2.8, -1.6), m, { name = "Lock", material = trimOpts.material }), "Lock")
	if not lite then
		section(Build.part(v(0.2, 0.36, 0.06), Palette.Black, at(0, 2.45, -1.73), m, { name = "Keyhole", decor = true }), "Lock")
		section(Build.ball(0.3, Palette.Black, at(0, 2.66, -1.72), m, { name = "Keyhole", decor = true }), "Lock")
		local _, label = Build.surfaceText(lock, Enum.NormalId.Front, "?", Palette.White, { name = "Mark", strokeThickness = 2 })
		label.Size = UDim2.fromScale(1, 0.55)
		label.Position = UDim2.fromScale(0, 0)
	end

	-- small white wings on both sides (bigger on higher tiers)
	local ws = skin.wingScale * (options.wingScale or 1)
	for _, side in { -1, 1 } do
		local feathers = lite and { { 1.8, 0.2 } } or { { 2.2, 0.45 }, { 1.8, 0.0 }, { 1.3, -0.45 } }
		for i, f in feathers do
			local len, dy = f[1] * ws, f[2] * ws
			local tilt = math.rad(18 + i * 6) * side
			local cf = at(side * 2.05, 2.6 + dy, 0.4) * CFrame.Angles(0, 0, tilt) * CFrame.new(side * len * s / 2, 0, 0)
			local p = Build.part(Vector3.new(len * s, 0.42 * s * ws, 0.28 * s), Palette.White, cf, m, { name = "Wing", decor = true })
			section(p, "Wing")
		end
	end

	-- soft glow
	local light = Build.light(core, skin.glow, 8 * s, 0.8)
	light.Name = "Glow"
	if skin.sparkles and not lite then
		Build.particles(core, { name = "Sparkles", color = skin.glow, rate = 4, size = 0.3 * s })
	end

	m:SetAttribute("Tier", options.tier or 1)
	m:SetAttribute("Scale", s)
	m:SetAttribute("BodyHeight", BODY_H * s)
	m:SetAttribute("LidHeight", LID_H * s)
	return m, root
end

function Golf.GolfTreasureChest(cf: CFrame, options: any?)
	local m = buildChest("GolfTreasureChest", options)
	m:PivotTo(cf * CFrame.new(0, 2.3 * ((options or {}).scale or 1), 0))
	return m
end

-- PracticeChest: the same chest at 0.45 scale (about 1.4 studs high without the lid steps).
function Golf.PracticeChest(cf: CFrame, options: any?)
	options = table.clone(options or {})
	options.scale = 0.45 * (options.scale or 1)
	local m = buildChest("PracticeChest", options)
	m:PivotTo(cf * CFrame.new(0, 2.3 * options.scale, 0))
	return m
end

-- Recolors an existing chest to another skin (used by the shop display and the Swing cutscene).
function Golf.applyChestSkin(chest: Model, tier: number)
	local old = Golf.chestSkin(chest:GetAttribute("Tier") or 1)
	local new = Golf.chestSkin(tier)
	for _, p in chest:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			if p.Name == "Trim" or p.Name == "Band" or p.Name == "Rim" or p.Name == "Lock" then
				p.Color = new.trim
				p.Material = new.trimMaterial
			elseif p.Color == old.woodDark then
				p.Color = new.woodDark
			elseif p.Name == "Plank" or p.Name:sub(1, 3) == "Lid" then
				p.Color = new.wood
			end
		elseif p:IsA("PointLight") then
			p.Color = new.glow
		end
	end
	chest:SetAttribute("Tier", tier)
end

-- setSilhouette: every part pure black, textures and labels hidden, white Highlight outline.
function Golf.setSilhouette(chest: Model, on: boolean)
	for _, d in chest:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Root" then
			if on then
				if d:GetAttribute("OrigColor") == nil then
					d:SetAttribute("OrigColor", d.Color)
					d:SetAttribute("OrigMaterial", d.Material.Name)
					d:SetAttribute("OrigReflectance", d.Reflectance)
				end
				d.Color = Color3.new(0, 0, 0)
				d.Material = Enum.Material.SmoothPlastic
				d.Reflectance = 0
			elseif d:GetAttribute("OrigColor") ~= nil then
				d.Color = d:GetAttribute("OrigColor")
				d.Material = (Enum.Material :: any)[d:GetAttribute("OrigMaterial")]
				d.Reflectance = d:GetAttribute("OrigReflectance") or 0
			end
		elseif d:IsA("Texture") then
			if on then
				if d:GetAttribute("OrigTransparency") == nil then
					d:SetAttribute("OrigTransparency", d.Transparency)
				end
				d.Transparency = 1
			elseif d:GetAttribute("OrigTransparency") ~= nil then
				d.Transparency = d:GetAttribute("OrigTransparency")
			end
		elseif d:IsA("SurfaceGui") or d:IsA("Light") or d:IsA("ParticleEmitter") then
			d.Enabled = not on
		end
	end
	local h = chest:FindFirstChild("Silhouette")
	if on and not h then
		local hl = Instance.new("Highlight")
		hl.Name = "Silhouette"
		hl.FillColor = Color3.new(0, 0, 0)
		hl.FillTransparency = 0
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = chest
		hl.Parent = chest
	elseif not on and h then
		h:Destroy()
	end
end

-- Remembers each part's size and offset from Root the first time the chest is reshaped.
local function rememberBase(chest: Model)
	local root = chest.PrimaryPart :: BasePart
	for _, p in chest:GetDescendants() do
		if p:IsA("BasePart") and p ~= root and p:GetAttribute("BaseSize") == nil then
			p:SetAttribute("BaseSize", p.Size)
			p:SetAttribute("BaseOffset", root.CFrame:ToObjectSpace(p.CFrame))
		end
	end
	if chest:GetAttribute("BaseRoot") == nil then
		chest:SetAttribute("BaseRoot", root.CFrame)
	end
end

-- setHeight: stretches the chest upward into a tall tower (body stretches, lid rides on top).
-- studs = total height; widthScale (default 1, the growth phase uses about 1.4) widens it.
function Golf.setHeight(chest: Model, studs: number, widthScale: number?)
	rememberBase(chest)
	local root = chest.PrimaryPart :: BasePart
	local w = widthScale or 1
	local s = chest:GetAttribute("Scale") or 1
	local bodyH = BODY_H * s
	local lidH = LID_H * s * w
	local newBody = math.max(bodyH * 0.25, studs - lidH)
	local sy = newBody / bodyH
	-- root sits at the old centre (2.3 * s above the floor); keep the floor fixed
	local floorY = -2.3 * s
	for _, p in chest:GetDescendants() do
		if p:IsA("BasePart") and p ~= root then
			local base: CFrame = p:GetAttribute("BaseOffset")
			local size: Vector3 = p:GetAttribute("BaseSize")
			local sec = p:GetAttribute("Section") or "Body"
			local pos = base.Position
			local y = pos.Y - floorY -- height above the floor
			local newPos, newSize
			if sec == "Body" then
				newPos = Vector3.new(pos.X * w, floorY + y * sy, pos.Z * w)
				newSize = Vector3.new(size.X * w, size.Y * sy, size.Z * w)
			else
				-- lid, lock and wings ride on the top of the stretched body
				local above = y - bodyH
				local yy = floorY + newBody + above * w
				if sec == "Lock" then
					yy = floorY + newBody + (y - bodyH) * w
				end
				newPos = Vector3.new(pos.X * w, yy, pos.Z * w)
				newSize = size * w
			end
			p.Size = newSize
			p.CFrame = root.CFrame * CFrame.new(newPos) * base.Rotation
		end
	end
	chest:SetAttribute("CurrentHeight", studs)
	chest:SetAttribute("CurrentWidth", w)
end

-- openChest: the lid hinges open (mode "hinge", default) or blasts off (mode "blast"),
-- and a column of white light shoots up. Returns the light column part.
function Golf.openChest(chest: Model, options: any?)
	options = options or {}
	local root = chest.PrimaryPart :: BasePart
	local s = chest:GetAttribute("Scale") or 1
	local w = chest:GetAttribute("CurrentWidth") or 1
	local h = chest:GetAttribute("CurrentHeight") or (BODY_H + LID_H) * s
	local bodyTop = -2.3 * s + (h - LID_H * s * w)
	local hinge = root.CFrame * CFrame.new(0, bodyTop, 1.5 * s * w)
	local lidParts = {}
	for _, p in chest:GetDescendants() do
		if p:IsA("BasePart") and (p:GetAttribute("Section") == "Lid") then
			table.insert(lidParts, { part = p, rel = hinge:ToObjectSpace(p.CFrame) })
		end
	end
	local duration = options.duration or 0.35
	local mode = options.mode or "hinge"
	local function apply(alpha: number)
		for _, e in lidParts do
			if mode == "blast" then
				local lift = CFrame.new(0, alpha * 30 * s, -alpha * 8 * s) * CFrame.Angles(alpha * math.rad(220), alpha * math.rad(40), 0)
				e.part.CFrame = hinge * lift * e.rel
				e.part.Transparency = math.clamp(alpha * 1.2 - 0.2, 0, 1)
			else
				e.part.CFrame = hinge * CFrame.Angles(math.rad(110) * alpha, 0, 0) * e.rel
			end
		end
	end
	-- light column
	local column = Build.cylinder(1.6 * s * w, 60, Palette.White, root.CFrame * CFrame.new(0, bodyTop + 30, 0), chest, { name = "LightColumn", material = Enum.Material.Neon, decor = true, transparency = 0.25, castShadow = false })
	Build.light(column, Color3.new(1, 1, 1), 20, 3)
	if options.instant or not RunService:IsRunning() then
		apply(1)
	else
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local a = math.clamp((os.clock() - t0) / duration, 0, 1)
			apply(1 - (1 - a) * (1 - a))
			if a >= 1 then
				conn:Disconnect()
			end
		end)
	end
	return column
end

----------------------------------------------------------------------------------------
-- GolfClub (driver): a visual prop only, never a Tool, never in the inventory.
----------------------------------------------------------------------------------------
Golf.ClubSkins = {
	{ minLevel = 0, name = "Silver", head = Palette.MetalGrey, headMaterial = Enum.Material.Metal, shaft = Palette.ShaftBrown, accent = nil },
	{ minLevel = 10, name = "RedTrim", head = Palette.MetalGrey, headMaterial = Enum.Material.Metal, shaft = Palette.ShaftBrown, accent = Palette.BullseyeRed },
	{ minLevel = 25, name = "Gold", head = Palette.Gold, headMaterial = Enum.Material.Metal, shaft = c("#B8862B"), accent = Palette.White },
	{ minLevel = 50, name = "CyanGlass", head = Palette.IceCyan, headMaterial = Enum.Material.Glass, shaft = c("#2B6F8A"), accent = Palette.White },
}

function Golf.clubSkin(level: number?)
	local lv = level or 0
	local best = Golf.ClubSkins[1]
	for _, skin in Golf.ClubSkins do
		if lv >= skin.minLevel then
			best = skin
		end
	end
	return best
end

-- Club frame: Root at the top of the grip, the shaft runs down -Y, the head points +X (toe).
function Golf.GolfClub(cf: CFrame, options: any?)
	options = options or {}
	local s = options.scale or 1
	local skin = options.skin or Golf.clubSkin(options.level or 0)
	local m, root = Build.model("GolfClub", Vector3.new(0.4, 0.4, 0.4) * s)
	local function at(x, y, z)
		return CFrame.new(x * s, y * s, z * s)
	end
	Build.cylinder(0.35 * s, 1.2 * s, Palette.Black, at(0, -0.6, 0), m, { name = "Grip", decor = true })
	Build.cylinder(0.25 * s, 4.2 * s, skin.shaft, at(0, -2.4, 0), m, { name = "Shaft", decor = true })
	local head = Build.brick(Vector3.new(1.6, 0.9, 1.2) * s, skin.head, at(0.45, -4.95, 0), m, { name = "Head", decor = true, material = skin.headMaterial, studs = "top" })
	if skin.headMaterial == Enum.Material.Glass then
		head.Transparency = 0.2
	end
	for i = -1, 1 do
		if options.lite then
			break
		end
		Build.part(Vector3.new(1.3, 0.06, 0.04) * s, Palette.Black, at(0.45, -4.95 + i * 0.22, -0.62), m, { name = "Groove", decor = true })
	end
	if skin.accent and not options.lite then
		Build.part(Vector3.new(1.62, 0.16, 1.22) * s, skin.accent, at(0.45, -4.55, 0), m, { name = "Accent", decor = true })
	end
	m:SetAttribute("Skin", skin.name)
	m:PivotTo(cf)
	return m
end

-- attachClub: welds a club to the character's right hand with a Motor6D and pops it in (0.2 s).
function Golf.attachClub(character: Model, level: number?): Model?
	Golf.detachClub(character)
	local hand = (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if not hand then
		return nil
	end
	local club = Golf.GolfClub(hand.CFrame, { level = level })
	club.Name = "GolfClubProp"
	local root = club.PrimaryPart :: BasePart
	for _, p in club:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			if p ~= root then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = p
				weld.Parent = p
			end
		end
	end
	local motor = Instance.new("Motor6D")
	motor.Name = "ClubGrip"
	motor.Part0 = hand
	motor.Part1 = root
	-- grip in the fist, shaft pointing forward and down from the hand
	motor.C0 = CFrame.new(0, -hand.Size.Y / 2, 0) * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, 0.6, 0)
	motor.Parent = hand
	club.Parent = character
	if RunService:IsRunning() then
		club:ScaleTo(0.05)
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if not club.Parent then
				conn:Disconnect()
				return
			end
			local a = math.clamp((os.clock() - t0) / 0.2, 0, 1)
			local back = 1 + 2.7 * (a - 1) ^ 3 + 1.7 * (a - 1) ^ 2 -- ease-out-back
			club:ScaleTo(math.max(0.05, back))
			if a >= 1 then
				club:ScaleTo(1)
				conn:Disconnect()
			end
		end)
	end
	return club
end

function Golf.detachClub(character: Model)
	local club = character:FindFirstChild("GolfClubProp")
	if club then
		club:Destroy()
	end
	for _, d in character:GetDescendants() do
		if d:IsA("Motor6D") and d.Name == "ClubGrip" then
			d:Destroy()
		end
	end
end

----------------------------------------------------------------------------------------
-- GolfBall and Tee
----------------------------------------------------------------------------------------
function Golf.GolfBall(cf: CFrame, options: any?)
	options = options or {}
	local m, root = Build.model("GolfBall", Vector3.new(0.9, 0.9, 0.9))
	root.CFrame = CFrame.new(0, 0.45, 0)
	Build.ball(0.9, Palette.White, CFrame.new(0, 0.45, 0), m, { name = "Ball", studs = "all" })
	m:PivotTo(cf * CFrame.new(0, 0.45, 0))
	return m
end

-- Tee: a red stepped cone, wide at the bottom, with a flat top for the chest.
-- options.height scales it (the aim photo shows a tall tee; default 1.8).
function Golf.Tee(cf: CFrame, options: any?)
	options = options or {}
	local hgt = options.height or 1.8
	local k = hgt / 1.8
	local m, root = Build.model("Tee", Vector3.new(2, hgt, 2))
	root.CFrame = CFrame.new(0, hgt / 2, 0)
	local red = Palette.BullseyeRed
	local layers = { { 2.2, 0.3 }, { 1.8, 0.35 }, { 1.4, 0.35 }, { 1.0, 0.4 }, { 0.7, 0.25 } }
	local y = 0
	for i, l in layers do
		local hh = l[2] * k
		Build.cylinder(l[1], hh, red:Lerp(Color3.new(0.5, 0, 0), (i - 1) * 0.04), CFrame.new(0, y + hh / 2, 0), m, { name = "Cone" })
		y += hh
	end
	Build.cylinder(1.4, 0.15 * k, red, CFrame.new(0, y + 0.075 * k, 0), m, { name = "TopPlate" })
	m:SetAttribute("TopY", y + 0.15 * k)
	m:PivotTo(cf * CFrame.new(0, hgt / 2, 0))
	return m
end

return Golf

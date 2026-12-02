-- World prop kits (prompt 4, section 7): worldKit(name) returns a list of
-- { name = string, build = function(cframe, seed) -> Model, weight = number } for the lane builder
-- to scatter. Same blocky, studded style everywhere; sizes in studs.

local Build = require(script.Parent.Build)
local Nature = require(script.Parent.Nature)
local Golf = require(script.Parent.Golf)
local Palette = require(script.Parent.Parent.Palette)

local Kits = {}

local function c(h: string): Color3
	return Color3.fromHex(h)
end

local function prop(name: string): (Model, BasePart)
	local m, root = Build.model(name, Vector3.new(1, 1, 1))
	root.CFrame = CFrame.new(0, 0.5, 0)
	return m, root
end

local function finish(m: Model, cf: CFrame): Model
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- Adds a light to the first visible part of a prop (if it has one).
local function lightOn(m: Model, color: Color3, range: number, brightness: number)
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") and d.Name ~= "Root" then
			Build.light(d, color, range, brightness)
			return
		end
	end
end

local B = Build.brick
local P = Build.part
local CY = Build.cylinder

----------------------------------------------------------------------------------------
-- Shared prop shapes
----------------------------------------------------------------------------------------
local function arch(name: string, width: number, height: number, thick: number, color: Color3, mat: Enum.Material?, transparency: number?)
	local m = prop(name)
	local blocks = 9
	local r = width / 2
	for i = 0, blocks do
		local a = math.pi * i / blocks
		local x = math.cos(a) * r
		local y = math.sin(a) * (height - thick)
		local cf = CFrame.new(x, y + thick / 2, 0) * CFrame.Angles(0, 0, a - math.pi / 2)
		B(Vector3.new(thick, thick * 1.3, thick), color, cf, m, { name = "ArchBlock", material = mat, transparency = transparency, studs = "top" })
	end
	-- legs down to the ground
	for _, x in { -r, r } do
		B(Vector3.new(thick, thick, thick), color, CFrame.new(x, thick / 2, 0), m, { name = "ArchFoot", material = mat, transparency = transparency })
	end
	return m
end

local function pine(name: string, height: number, snowy: boolean, seed: number)
	local m = prop(name)
	local tiers = 4
	B(Vector3.new(1.6, height * 0.25, 1.6), Palette.Trunk, CFrame.new(0, height * 0.125, 0), m, { name = "Trunk" })
	local y = height * 0.2
	for i = 0, tiers - 1 do
		local w = 9 - i * 2
		local h = height * 0.2
		B(Vector3.new(w, h, w), (i % 2 == 0) and c("#1F6B3A") or c("#2A8048"), CFrame.new(0, y + h / 2, 0) * CFrame.Angles(0, math.rad(i * 45), 0), m, { name = "Tier", studs = "topsides" })
		if snowy then
			B(Vector3.new(w + 0.2, 0.5, w + 0.2), Palette.Snow, CFrame.new(0, y + h + 0.25, 0) * CFrame.Angles(0, math.rad(i * 45), 0), m, { name = "Snow", studs = "top" })
		end
		y += h * 0.85
	end
	B(Vector3.new(1, 1.5, 1), snowy and Palette.Snow or c("#2A8048"), CFrame.new(0, y + 0.75, 0), m, { name = "Tip" })
	local _ = seed
	return m
end

local function crystal(parent: Instance, cf: CFrame, h: number, color: Color3, neon: boolean?)
	local opts = { name = "Crystal", material = neon and Enum.Material.Neon or Enum.Material.Glass, transparency = neon and 0.1 or 0.2, decor = true }
	P(Vector3.new(h * 0.32, h, h * 0.32), color, cf * CFrame.new(0, h / 2, 0), parent, opts)
	P(Vector3.new(h * 0.22, h * 0.22, h * 0.22), color:Lerp(Color3.new(1, 1, 1), 0.3), cf * CFrame.new(0, h + h * 0.05, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), parent, opts)
end

local function crystalCluster(name: string, colors: { Color3 }, seed: number, neon: boolean?, scale: number?)
	local m = prop(name)
	local rng = Build.rng(seed)
	local s = scale or 1
	for i = 1, 5 do
		local h = rng:NextNumber(2, 6) * s
		crystal(m, CFrame.new(rng:NextNumber(-1.5, 1.5) * s, 0, rng:NextNumber(-1.5, 1.5) * s) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)), h, colors[(i - 1) % #colors + 1], neon)
	end
	return m
end

local function stripedCylinder(parent: Instance, cf: CFrame, d: number, h: number, a: Color3, b: Color3, band: number)
	local n = math.max(1, math.floor(h / band))
	for i = 0, n - 1 do
		CY(d, h / n, (i % 2 == 0) and a or b, cf * CFrame.new(0, (i + 0.5) * h / n, 0), parent, { name = "Stripe" })
	end
end

local function radiationSign(parent: Instance, cf: CFrame, size: number)
	local sign = B(Vector3.new(size, size, 0.3), c("#FFD400"), cf, parent, { name = "RadiationSign" })
	Build.surfaceText(sign, Enum.NormalId.Front, "☢", Palette.Black, { name = "Symbol", stroke = false })
	Build.surfaceText(sign, Enum.NormalId.Back, "☢", Palette.Black, { name = "SymbolBack", stroke = false })
	return sign
end

local function hazardBar(parent: Instance, cf: CFrame, len: number, thick: number)
	local n = math.max(2, math.floor(len / 2))
	for i = 0, n - 1 do
		B(Vector3.new(len / n, thick, thick), (i % 2 == 0) and c("#FFD400") or Palette.Black, cf * CFrame.new(-len / 2 + (i + 0.5) * len / n, 0, 0), parent, { name = "Hazard" })
	end
end

----------------------------------------------------------------------------------------
-- Savanna
----------------------------------------------------------------------------------------
local function acacia(cf: CFrame, seed: number)
	local m = prop("AcaciaTree")
	local rng = Build.rng(seed)
	local lean = math.rad(rng:NextNumber(-10, 10))
	B(Vector3.new(1.6, 9, 1.6), c("#6B4226"), CFrame.new(0, 4.5, 0) * CFrame.Angles(0, 0, lean), m, { name = "Trunk", studs = "sides" })
	B(Vector3.new(1, 4, 1), c("#6B4226"), CFrame.new(1.6, 9, 0) * CFrame.Angles(0, 0, math.rad(-40)), m, { name = "Branch" })
	B(Vector3.new(12, 1.6, 10), c("#7DA83A"), CFrame.new(0.5, 11.5, 0), m, { name = "Canopy", studs = "topsides" })
	B(Vector3.new(8, 1.4, 7), c("#93C04A"), CFrame.new(rng:NextNumber(-1, 2), 13, rng:NextNumber(-1, 1)), m, { name = "Canopy", studs = "topsides" })
	B(Vector3.new(5, 1, 4), c("#6E9832"), CFrame.new(-4, 10.6, 2), m, { name = "Canopy", studs = "top" })
	return finish(m, cf)
end

local function grassTufts(cf: CFrame, seed: number, color: Color3?)
	local m = prop("GrassTufts")
	local rng = Build.rng(seed)
	for _ = 1, 6 do
		local h = rng:NextNumber(0.8, 1.8)
		P(Vector3.new(0.3, h, 0.3), color or c("#5BBE3A"), CFrame.new(rng:NextNumber(-1.5, 1.5), h / 2, rng:NextNumber(-1.5, 1.5)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)), m, { name = "Blade", decor = true })
	end
	return finish(m, cf)
end

local function flowers(cf: CFrame, seed: number)
	local m = prop("WhiteFlowers")
	local rng = Build.rng(seed)
	for _ = 1, 5 do
		local x, z = rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5)
		P(Vector3.new(0.2, 1, 0.2), c("#4E9A2E"), CFrame.new(x, 0.5, z), m, { name = "Stem", decor = true })
		P(Vector3.new(0.6, 0.3, 0.6), Palette.White, CFrame.new(x, 1.1, z), m, { name = "Petals", decor = true })
		P(Vector3.new(0.25, 0.32, 0.25), c("#FFD83D"), CFrame.new(x, 1.12, z), m, { name = "Center", decor = true })
	end
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Ocean
----------------------------------------------------------------------------------------
local function seaweed(cf: CFrame, seed: number)
	local m = prop("Seaweed")
	local rng = Build.rng(seed)
	for s = 1, 3 do
		local x, z = rng:NextNumber(-1.2, 1.2), rng:NextNumber(-1.2, 1.2)
		local h = rng:NextNumber(6, 10)
		local segs = math.floor(h / 1.5)
		for i = 0, segs - 1 do
			local off = math.sin(i * 0.9 + s) * 0.35
			B(Vector3.new(0.6, 1.5, 0.6), (i % 2 == 0) and c("#2E9E5B") or c("#3BB86B"), CFrame.new(x + off, 0.75 + i * 1.5, z), m, { name = "Weed", decor = true, studs = false })
		end
	end
	return finish(m, cf)
end

local function coral(cf: CFrame, seed: number)
	local m = prop("CoralBlock")
	local rng = Build.rng(seed)
	local color = (seed % 2 == 0) and c("#FF6FAE") or c("#FF9A3C")
	B(Vector3.new(3, 1.5, 3), color:Lerp(Color3.new(0, 0, 0), 0.15), CFrame.new(0, 0.75, 0), m, { name = "Base" })
	for _ = 1, 4 do
		local h = rng:NextNumber(1.5, 4)
		B(Vector3.new(0.9, h, 0.9), color, CFrame.new(rng:NextNumber(-1, 1), 1.5 + h / 2, rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)), m, { name = "Branch" })
	end
	return finish(m, cf)
end

local function shells(cf: CFrame, seed: number)
	local m = prop("Shells")
	local rng = Build.rng(seed)
	for _ = 1, 3 do
		local x, z = rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5)
		P(Vector3.new(1, 0.5, 1), c("#FFE1C8"), CFrame.new(x, 0.25, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), m, { name = "Shell", shape = "Wedge" })
		P(Vector3.new(0.6, 0.3, 0.6), c("#FFB89A"), CFrame.new(x, 0.55, z), m, { name = "ShellTop", decor = true })
	end
	return finish(m, cf)
end

local function smallChest(cf: CFrame, seed: number)
	local m = Golf.GolfTreasureChest(cf, { tier = 1 + seed % 3, scale = 0.5, lite = true })
	m.Name = "SmallChest"
	return m
end

----------------------------------------------------------------------------------------
-- Desert / Volcano
----------------------------------------------------------------------------------------
local function cactus(cf: CFrame, seed: number)
	local m = prop("Cactus")
	local g = c("#3E9A3A")
	B(Vector3.new(1.6, 8, 1.6), g, CFrame.new(0, 4, 0), m, { name = "Trunk", studs = "all" })
	for _, side in { -1, 1 } do
		local y = (side < 0) and 3.5 or 5
		B(Vector3.new(1.6, 1.2, 1.2), g, CFrame.new(side * 1.5, y, 0), m, { name = "ArmOut" })
		B(Vector3.new(1.2, 2.6, 1.2), g, CFrame.new(side * 2.1, y + 1.7, 0), m, { name = "ArmUp", studs = "top" })
	end
	local _ = seed
	return finish(m, cf)
end

local function sandBlocks(cf: CFrame, seed: number)
	local m = prop("SandBlocks")
	local rng = Build.rng(seed)
	for i = 1, 3 do
		local s = rng:NextNumber(2, 3.5)
		B(Vector3.new(s, s * 0.7, s), (i % 2 == 0) and c("#E8C877") or c("#D9B25E"), CFrame.new(rng:NextNumber(-2, 2), s * 0.35, rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, 1), 0), m, { name = "Sand" })
	end
	return finish(m, cf)
end

local function pyramid(cf: CFrame, seed: number)
	local m = prop("Pyramid")
	local steps = 9
	for i = 0, steps - 1 do
		local w = 26 - i * 2.8
		B(Vector3.new(w, 2, w), (i % 2 == 0) and c("#E3C27A") or c("#D4AE62"), CFrame.new(0, 1 + i * 2, 0), m, { name = "Step", studs = "topsides" })
	end
	B(Vector3.new(2, 1, 2), Palette.Gold, CFrame.new(0, steps * 2 + 0.5, 0), m, { name = "Cap", material = Enum.Material.Metal })
	local _ = seed
	return finish(m, cf)
end

local function bones(cf: CFrame, seed: number)
	local m = prop("Bones")
	local rng = Build.rng(seed)
	for _ = 1, 3 do
		local a = rng:NextNumber(0, 6)
		local base = CFrame.new(rng:NextNumber(-1, 1), 0.25, rng:NextNumber(-1, 1)) * CFrame.Angles(0, a, 0)
		P(Vector3.new(2.4, 0.35, 0.35), c("#F1EBDD"), base, m, { name = "Bone", decor = true })
		for _, x in { -1.2, 1.2 } do
			P(Vector3.new(0.5, 0.5, 0.7), c("#F1EBDD"), base * CFrame.new(x, 0, 0), m, { name = "BoneEnd", decor = true })
		end
	end
	return finish(m, cf)
end

local function blackRocks(cf: CFrame, seed: number)
	return Nature.RockCluster(cf, { seed = seed, color = c("#2B2B30"), colorDark = c("#1A1A1F"), scale = 1.4 })
end

local function lavaChannel(cf: CFrame, seed: number)
	local m = prop("LavaChannel")
	B(Vector3.new(7, 0.8, 16), c("#1A1A1F"), CFrame.new(0, 0.4, 0), m, { name = "Rock" })
	Build.neon(Vector3.new(4, 0.3, 16.2), c("#FF7A1A"), CFrame.new(0, 0.85, 0), m, { name = "Lava" })
	Build.light(Build.invisible("LavaLight", Vector3.new(1, 1, 1), CFrame.new(0, 2, 0), m), c("#FF7A1A"), 16, 1.5)
	local _ = seed
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Hell
----------------------------------------------------------------------------------------
local function obelisk(cf: CFrame, seed: number)
	local m = prop("Obelisk")
	local black = c("#111114")
	B(Vector3.new(4, 1, 4), black, CFrame.new(0, 0.5, 0), m, { name = "Base" })
	B(Vector3.new(2.6, 8, 2.6), black, CFrame.new(0, 5, 0), m, { name = "Shaft", studs = "sides" })
	B(Vector3.new(1.6, 2.4, 1.6), black, CFrame.new(0, 10.2, 0), m, { name = "Upper" })
	P(Vector3.new(1, 1.6, 1), black, CFrame.new(0, 12.2, 0) * CFrame.Angles(0, math.rad(45), 0), m, { name = "Spike" })
	-- spikes sticking out
	for i = 0, 3 do
		local a = i * math.pi / 2
		P(Vector3.new(0.5, 0.5, 2), black, CFrame.new(0, 7, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -1.8) * CFrame.Angles(math.rad(-25), 0, 0), m, { name = "SideSpike" })
	end
	Build.neon(Vector3.new(0.3, 6, 2.7), c("#FF4A1A"), CFrame.new(0, 5, 0), m, { name = "Crack" })
	local _ = seed
	return finish(m, cf)
end

local function torch(cf: CFrame, seed: number)
	local m = prop("Torch")
	B(Vector3.new(0.8, 5, 0.8), c("#4A2E1C"), CFrame.new(0, 2.5, 0), m, { name = "Post" })
	B(Vector3.new(1.6, 0.8, 1.6), Palette.Black, CFrame.new(0, 5.2, 0), m, { name = "Bowl" })
	-- stepped flame: wide base, narrow tip, small glow core
	Build.neon(Vector3.new(1.2, 0.8, 1.2), c("#FF7A1A"), CFrame.new(0, 5.9, 0), m, { name = "Flame" })
	Build.neon(Vector3.new(0.8, 0.8, 0.8), c("#FFB02E"), CFrame.new(0, 6.6, 0), m, { name = "Flame" })
	Build.neon(Vector3.new(0.4, 0.6, 0.4), c("#FFE27A"), CFrame.new(0, 7.2, 0), m, { name = "Flame" })
	local anchor = Build.invisible("FireAnchor", Vector3.new(1, 1, 1), CFrame.new(0, 6.2, 0), m)
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 6
	fire.Color = c("#FF7A1A")
	fire.SecondaryColor = c("#FFD23A")
	fire.Parent = anchor
	Build.light(anchor, c("#FF8A2A"), 14, 1.6)
	local _ = seed
	return finish(m, cf)
end

local function redPillar(cf: CFrame, seed: number)
	local m = prop("RedWrappedPillar")
	B(Vector3.new(2.6, 10, 2.6), c("#2A1A1A"), CFrame.new(0, 5, 0), m, { name = "Pillar", studs = "sides" })
	for i = 0, 3 do
		P(Vector3.new(2.8, 0.7, 2.8), c("#C81E1E"), CFrame.new(0, 1.5 + i * 2.4, 0) * CFrame.Angles(0, 0, math.rad(12)), m, { name = "Wrap", decor = true })
	end
	local _ = seed
	return finish(m, cf)
end

local function tombstone(cf: CFrame, seed: number, color: Color3?)
	local m = prop("Tombstone")
	local col = color or c("#8C8F99")
	B(Vector3.new(2.6, 3.2, 0.8), col, CFrame.new(0, 1.6, 0), m, { name = "Stone" })
	B(Vector3.new(1.8, 0.8, 0.8), col, CFrame.new(0, 3.6, 0), m, { name = "Top" })
	B(Vector3.new(3.2, 0.4, 1.6), col:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(0, 0.2, -0.3), m, { name = "Base" })
	P(Vector3.new(0.3, 1.4, 0.1), col:Lerp(Color3.new(0, 0, 0), 0.4), CFrame.new(0, 2.2, -0.42), m, { name = "Cross", decor = true })
	P(Vector3.new(1, 0.3, 0.1), col:Lerp(Color3.new(0, 0, 0), 0.4), CFrame.new(0, 2.5, -0.42), m, { name = "Cross", decor = true })
	local _ = seed
	return finish(m, cf)
end

local function deadTree(cf: CFrame, seed: number)
	local m = prop("DeadTree")
	local rng = Build.rng(seed)
	local col = c("#2B211C")
	B(Vector3.new(1.2, 7, 1.2), col, CFrame.new(0, 3.5, 0), m, { name = "Trunk" })
	for i = 1, 4 do
		local y = 3 + i * 1.1
		local side = (i % 2 == 0) and 1 or -1
		B(Vector3.new(0.6, rng:NextNumber(2, 3.5), 0.6), col, CFrame.new(side * 1, y, rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(0, 0, math.rad(-40 * side)), m, { name = "Branch" })
	end
	return finish(m, cf)
end

local function marbleColumn(cf: CFrame, seed: number)
	local m = prop("MarbleColumn")
	local w = c("#F3F1EA")
	B(Vector3.new(3, 1, 3), w, CFrame.new(0, 0.5, 0), m, { name = "Base" })
	CY(2.2, 8, w, CFrame.new(0, 5, 0), m, { name = "Shaft" })
	B(Vector3.new(3, 1, 3), w, CFrame.new(0, 9.5, 0), m, { name = "Capital" })
	local _ = seed
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Mythical Paradise / Shadow Realm
----------------------------------------------------------------------------------------
local function crystalTree(cf: CFrame, seed: number)
	local m = prop("CrystalTree")
	local rng = Build.rng(seed)
	B(Vector3.new(1.4, 6, 1.4), c("#E8E8FF"), CFrame.new(0, 3, 0), m, { name = "Trunk" })
	local cols = { c("#5CB8FF"), c("#FF7AD9"), c("#9B7CFF") }
	for i = 1, 6 do
		local s = rng:NextNumber(2, 3.5)
		P(Vector3.new(s, s, s), cols[(i - 1) % 3 + 1], CFrame.new(rng:NextNumber(-2.5, 2.5), 6 + rng:NextNumber(0, 4), rng:NextNumber(-2.5, 2.5)) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 1), 0), m, { name = "Crystal", material = Enum.Material.Glass, transparency = 0.15 })
	end
	lightOn(m, c("#9BD8FF"), 12, 1)
	return finish(m, cf)
end

local function floatingCrystal(cf: CFrame, seed: number)
	local m = prop("FloatingCrystal")
	local col = (seed % 2 == 0) and c("#7AE8FF") or c("#FF8AE6")
	local core = P(Vector3.new(1.6, 3.2, 1.6), col, CFrame.new(0, 6, 0) * CFrame.Angles(0, math.rad(45), 0), m, { name = "Crystal", material = Enum.Material.Neon, decor = true, transparency = 0.1 })
	P(Vector3.new(1.1, 1.1, 1.1), col, CFrame.new(0, 7.9, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), m, { name = "Tip", material = Enum.Material.Neon, decor = true })
	P(Vector3.new(1.1, 1.1, 1.1), col, CFrame.new(0, 4.1, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), m, { name = "Tip", material = Enum.Material.Neon, decor = true })
	Build.light(core, col, 12, 1.2)
	m:SetAttribute("Bob", 0.8)
	m:SetAttribute("Spin", 20)
	return finish(m, cf)
end

local function mushroom(cf: CFrame, seed: number)
	local m = prop("GlowingMushroom")
	local col = (seed % 2 == 0) and c("#B15CFF") or c("#3FE0FF")
	B(Vector3.new(1.2, 3, 1.2), c("#F2EEDD"), CFrame.new(0, 1.5, 0), m, { name = "Stem" })
	B(Vector3.new(4, 1.2, 4), col, CFrame.new(0, 3.5, 0), m, { name = "Cap", studs = "top" })
	B(Vector3.new(2.6, 0.8, 2.6), col, CFrame.new(0, 4.5, 0), m, { name = "CapTop" })
	for _, p in { { 1.2, 4.2, -1.2 }, { -1.3, 3.9, 0.8 }, { 0.4, 4.95, 0.6 } } do
		Build.neon(Vector3.new(0.6, 0.3, 0.6), Palette.White, CFrame.new(p[1], p[2], p[3]), m, { name = "Spot" })
	end
	return finish(m, cf)
end

local function icicleFringe(cf: CFrame, seed: number)
	local m = prop("IcicleFringe")
	local rng = Build.rng(seed)
	B(Vector3.new(12, 1, 2), Palette.Snow, CFrame.new(0, 6, 0), m, { name = "Ledge", studs = "top" })
	for i = 0, 10 do
		local h = rng:NextNumber(0.8, 2.6)
		P(Vector3.new(0.6, h, 0.6), c("#CFF6FF"), CFrame.new(-5.5 + i * 1.1, 5.5 - h / 2, -0.5), m, { name = "Icicle", material = Enum.Material.Ice, decor = true, transparency = 0.1 })
	end
	return finish(m, cf)
end

local function ghostSpire(cf: CFrame, seed: number)
	local m = prop("GhostSpire")
	local rng = Build.rng(seed)
	local col = c("#EAF2FF")
	local y = 0
	for i = 0, 5 do
		local w = 3.2 - i * 0.45
		local h = 2.6
		P(Vector3.new(w, h, w), col, CFrame.new(rng:NextNumber(-0.2, 0.2), y + h / 2, 0) * CFrame.Angles(0, math.rad(i * 20), 0), m, { name = "Spire", material = Enum.Material.Glass, transparency = 0.25 })
		y += h - 0.3
	end
	lightOn(m, col, 10, 0.8)
	return finish(m, cf)
end

local function pylon(cf: CFrame, seed: number)
	local m = prop("PowerPylon")
	local steel = c("#5E6670")
	local H = 16
	for _, x in { -2, 2 } do
		for _, z in { -2, 2 } do
			B(Vector3.new(0.5, H, 0.5), steel, CFrame.new(x * 0.7, H / 2, z * 0.7) * CFrame.Angles(math.rad(-z * 1.5), 0, math.rad(x * 1.5)), m, { name = "Leg", studs = false })
		end
	end
	for i = 1, 4 do
		local y = i * (H / 5)
		local w = 3.2 - i * 0.35
		for _, rot in { 0, 90 } do
			B(Vector3.new(w, 0.3, 0.3), steel, CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(rot), 0) * CFrame.new(0, 0, w / 2 - 0.15), m, { name = "Brace", studs = false })
		end
	end
	for _, y in { H - 2, H - 0.5 } do
		B(Vector3.new(10, 0.5, 0.5), steel, CFrame.new(0, y, 0), m, { name = "Arm", studs = false })
	end
	for _, x in { -4.6, 4.6 } do
		P(Vector3.new(0.15, 14, 0.15), Palette.Black, CFrame.new(x, H - 2.5, -7) * CFrame.Angles(math.rad(80), 0, 0), m, { name = "Cable", decor = true })
	end
	local _ = seed
	return finish(m, cf)
end

local function fogPatch(cf: CFrame, seed: number)
	local m = prop("FogPatch")
	local anchor = Build.invisible("FogAnchor", Vector3.new(14, 1, 14), CFrame.new(0, 0.5, 0), m)
	Build.particles(anchor, { name = "Fog", texture = "rbxasset://textures/particles/smoke_main.dds", color = c("#B8C4E0"), size = 6, rate = 3, lifeMin = 5, lifeMax = 8, speedMin = 0.2, speedMax = 0.6, spread = 90, transparency = 0.75, lightEmission = 0 })
	local _ = seed
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Harvest Fields / Phantom Harbor
----------------------------------------------------------------------------------------
local function cornstalks(cf: CFrame, seed: number)
	local m = prop("Cornstalks")
	local rng = Build.rng(seed)
	for i = 1, 7 do
		local x, z = rng:NextNumber(-2.5, 2.5), rng:NextNumber(-2.5, 2.5)
		local h = rng:NextNumber(4.5, 6.5)
		P(Vector3.new(0.4, h, 0.4), c("#D8B46A"), CFrame.new(x, h / 2, z), m, { name = "Stalk" })
		P(Vector3.new(1.6, 0.2, 0.5), c("#C9A257"), CFrame.new(x + 0.6, h * 0.6, z) * CFrame.Angles(0, 0, math.rad(-25)), m, { name = "Leaf", decor = true })
		if i % 2 == 0 then
			P(Vector3.new(0.5, 1.1, 0.5), c("#E8C24A"), CFrame.new(x - 0.35, h * 0.7, z), m, { name = "Cob", decor = true })
		end
	end
	return finish(m, cf)
end

local function scarecrow(cf: CFrame, seed: number)
	local m = prop("Scarecrow")
	B(Vector3.new(0.6, 7, 0.6), c("#6B4226"), CFrame.new(0, 3.5, 0), m, { name = "Pole" })
	B(Vector3.new(6, 0.5, 0.5), c("#6B4226"), CFrame.new(0, 5.2, 0), m, { name = "Cross" })
	B(Vector3.new(2.6, 2.6, 1.2), c("#7A4A9E"), CFrame.new(0, 4.6, 0), m, { name = "Shirt" })
	for _, x in { -2, 2 } do
		B(Vector3.new(1.6, 0.9, 0.9), c("#7A4A9E"), CFrame.new(x, 5.2, 0), m, { name = "Sleeve" })
		P(Vector3.new(0.6, 0.8, 0.3), c("#E8C24A"), CFrame.new(x * 1.45, 5, 0), m, { name = "Straw", decor = true })
	end
	B(Vector3.new(1.8, 1.8, 1.8), c("#F08A24"), CFrame.new(0, 6.8, 0), m, { name = "PumpkinHead" })
	for _, x in { -0.45, 0.45 } do
		Build.neon(Vector3.new(0.4, 0.4, 0.1), c("#FFD23A"), CFrame.new(x, 7, -0.92), m, { name = "Eye" })
	end
	B(Vector3.new(2.6, 0.3, 2.6), c("#5A3A1E"), CFrame.new(0, 7.8, 0), m, { name = "HatBrim" })
	B(Vector3.new(1.4, 1.2, 1.4), c("#5A3A1E"), CFrame.new(0, 8.5, 0), m, { name = "Hat" })
	local _ = seed
	return finish(m, cf)
end

local function hayBale(cf: CFrame, seed: number)
	local m = prop("HayBale")
	B(Vector3.new(4, 2.4, 2.6), c("#E8C24A"), CFrame.new(0, 1.2, 0), m, { name = "Hay", studs = "topsides" })
	for _, x in { -1.1, 1.1 } do
		P(Vector3.new(0.25, 2.45, 2.65), c("#9E7A2A"), CFrame.new(x, 1.2, 0), m, { name = "Band", decor = true })
	end
	local _ = seed
	return finish(m, cf)
end

local function shortFence(cf: CFrame, seed: number)
	local m = prop("ShortFence")
	for _, x in { -4, 0, 4 } do
		B(Vector3.new(0.8, 3, 0.8), Palette.FenceBrown, CFrame.new(x, 1.5, 0), m, { name = "Post" })
	end
	for _, y in { 1, 2.2 } do
		B(Vector3.new(8.4, 0.5, 0.4), Palette.FenceBrown:Lerp(Color3.new(0, 0, 0), 0.1), CFrame.new(0, y, 0), m, { name = "Rail" })
	end
	local _ = seed
	return finish(m, cf)
end

local function dockCrane(cf: CFrame, seed: number)
	local m = prop("DockCrane")
	local col = c("#C9503A")
	B(Vector3.new(5, 1, 5), Palette.Black, CFrame.new(0, 0.5, 0), m, { name = "Base" })
	B(Vector3.new(2, 18, 2), col, CFrame.new(0, 10, 0), m, { name = "Tower", studs = "sides" })
	B(Vector3.new(3, 2.4, 3), c("#E8E2D0"), CFrame.new(0, 19.6, 0), m, { name = "Cab" })
	B(Vector3.new(16, 1, 1.2), col, CFrame.new(-6, 20.6, 0), m, { name = "Boom" })
	P(Vector3.new(0.15, 7, 0.15), Palette.Black, CFrame.new(-13, 17, 0), m, { name = "Cable", decor = true })
	B(Vector3.new(1.2, 1.2, 1.2), c("#FFD400"), CFrame.new(-13, 13, 0), m, { name = "Hook" })
	local _ = seed
	return finish(m, cf)
end

local function mast(cf: CFrame, seed: number)
	local m = prop("Mast")
	local wood = c("#5E3A24")
	CY(1, 18, wood, CFrame.new(0, 9, 0), m, { name = "Mast" })
	for _, y in { 8, 13, 16.5 } do
		B(Vector3.new(8 - y * 0.25, 0.5, 0.5), wood, CFrame.new(0, y, 0), m, { name = "Yard" })
	end
	-- rigging lines
	for _, side in { -1, 1 } do
		P(Vector3.new(0.1, 18.5, 0.1), c("#D9D2C0"), CFrame.new(side * 2.5, 9, 0) * CFrame.Angles(0, 0, math.rad(side * 8)), m, { name = "Rigging", decor = true })
	end
	P(Vector3.new(5, 4, 0.1), c("#E8E2D0"), CFrame.new(0, 10.5, 0.3), m, { name = "Sail", decor = true, transparency = 0.2 })
	local _ = seed
	return finish(m, cf)
end

local function container(cf: CFrame, seed: number)
	local m = prop("Container")
	local cols = { c("#C9D6E0"), c("#E0D3C0"), c("#B8C9D9") }
	local col = cols[seed % #cols + 1]
	B(Vector3.new(8, 4, 4), col, CFrame.new(0, 2, 0), m, { name = "Box", studs = "top" })
	for i = 0, 6 do
		P(Vector3.new(0.25, 4.05, 4.05), col:Lerp(Color3.new(0, 0, 0), 0.15), CFrame.new(-3.6 + i * 1.2, 2, 0), m, { name = "Rib", decor = true })
	end
	return finish(m, cf)
end

local function ghostTree(cf: CFrame, seed: number)
	local m = Nature.VoxelTree(cf, { seed = seed, leaf = c("#BFF8FF"), leafLight = c("#E6FCFF") })
	m.Name = "GhostTree"
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Leaves" then
			p.Material = Enum.Material.Neon
			p.Transparency = 0.35
		elseif p:IsA("BasePart") and p.Name == "Trunk" then
			p.Color = c("#3A4A5A")
		end
	end
	return m
end

local function hazardGantry(cf: CFrame, seed: number)
	local m = prop("HazardGantry")
	for _, x in { -11, 11 } do
		B(Vector3.new(1.6, 14, 1.6), Palette.Black, CFrame.new(x, 7, 0), m, { name = "Leg" })
		hazardBar(m, CFrame.new(x, 7, -0.85) * CFrame.Angles(0, 0, math.rad(90)), 14, 0.3)
	end
	hazardBar(m, CFrame.new(0, 14.6, 0), 24, 1.4)
	radiationSign(m, CFrame.new(0, 12, -0.4), 4)
	local _ = seed
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Nuclear Wasteland
----------------------------------------------------------------------------------------
local function skyscraper(cf: CFrame, seed: number)
	local m = prop("Skyscraper")
	local rng = Build.rng(seed)
	local h = rng:NextInteger(18, 34)
	local body = c("#3A4656")
	B(Vector3.new(8, h, 8), body, CFrame.new(0, h / 2, 0), m, { name = "Tower", studs = "top" })
	B(Vector3.new(6, 2, 6), body:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(0, h + 1, 0), m, { name = "Roof" })
	-- green lit windows on the front and one side (a few rows, merged per row)
	for row = 0, math.floor((h - 4) / 3) do
		local y = 3 + row * 3
		for _, f in { { CFrame.new(0, y, -4.05), Vector3.new(6.4, 1, 0.1) }, { CFrame.new(4.05, y, 0), Vector3.new(0.1, 1, 6.4) } } do
			if rng:NextNumber() > 0.25 then
				Build.neon(f[2], c("#7CFF6B"), f[1], m, { name = "Windows", transparency = 0.2 })
			end
		end
	end
	return finish(m, cf)
end

local function clockTower(cf: CFrame, seed: number)
	local m = prop("ClockTower")
	local stone = c("#4A5262")
	B(Vector3.new(7, 20, 7), stone, CFrame.new(0, 10, 0), m, { name = "Tower", studs = "top" })
	B(Vector3.new(8, 1, 8), stone:Lerp(Color3.new(0, 0, 0), 0.2), CFrame.new(0, 20.5, 0), m, { name = "Ledge" })
	B(Vector3.new(5, 3.5, 5), stone, CFrame.new(0, 22.75, 0), m, { name = "Spire" })
	local face = P(Vector3.new(0.3, 5, 5), c("#F3F1EA"), CFrame.new(0, 16, -3.6) * CFrame.Angles(0, math.rad(90), 0), m, { name = "ClockFace", shape = "Cylinder" })
	local _ = face
	P(Vector3.new(0.3, 2, 0.1), Palette.Black, CFrame.new(0, 16.8, -3.8), m, { name = "Hand", decor = true })
	P(Vector3.new(1.5, 0.3, 0.1), Palette.Black, CFrame.new(0.6, 16, -3.8), m, { name = "Hand", decor = true })
	radiationSign(m, CFrame.new(0, 9, -3.7), 3)
	local _2 = seed
	return finish(m, cf)
end

local function overpass(cf: CFrame, seed: number)
	local m = prop("OverpassBridge")
	local concrete = c("#7A8090")
	for _, x in { -10, 10 } do
		B(Vector3.new(2.5, 12, 2.5), concrete, CFrame.new(x, 6, 0), m, { name = "Pillar" })
	end
	B(Vector3.new(26, 1.5, 8), concrete, CFrame.new(0, 12.75, 0), m, { name = "Deck", studs = "top" })
	for _, z in { -3.8, 3.8 } do
		B(Vector3.new(26, 1, 0.4), c("#C9CED6"), CFrame.new(0, 14, z), m, { name = "Rail" })
	end
	local _ = seed
	return finish(m, cf)
end

local function rustyCar(cf: CFrame, seed: number)
	local m = prop("RustyCar")
	local yellow = c("#C9A227")
	B(Vector3.new(4, 1.6, 8), yellow, CFrame.new(0, 1.6, 0), m, { name = "Body", studs = "top" })
	B(Vector3.new(3.6, 1.4, 4), yellow:Lerp(c("#8A4A1E"), 0.3), CFrame.new(0, 3.1, 0.5), m, { name = "Cabin" })
	P(Vector3.new(3.4, 1, 0.1), c("#2A3440"), CFrame.new(0, 3.2, -1.55), m, { name = "Windshield", decor = true })
	for _, x in { -2, 2 } do
		for _, z in { -2.6, 2.6 } do
			P(Vector3.new(0.8, 1.8, 1.8), Palette.Black, CFrame.new(x, 0.9, z), m, { name = "Wheel", shape = "Cylinder" })
		end
	end
	P(Vector3.new(1.6, 0.8, 0.1), c("#8A4A1E"), CFrame.new(1, 1.6, -4.05), m, { name = "Rust", decor = true })
	local _ = seed
	return finish(m, cf)
end

local function hazardBarrel(cf: CFrame, seed: number)
	local m = prop("HazardBarrel")
	CY(2.4, 3.4, c("#FFD400"), CFrame.new(0, 1.7, 0), m, { name = "Barrel" })
	for _, y in { 0.6, 2.8 } do
		CY(2.5, 0.35, Palette.Black, CFrame.new(0, y, 0), m, { name = "Band" })
	end
	radiationSign(m, CFrame.new(0, 1.7, -1.25), 1.2)
	Build.neon(Vector3.new(1.6, 0.1, 1.6), c("#7CFF6B"), CFrame.new(0, 3.45, 0), m, { name = "Ooze" })
	local _ = seed
	return finish(m, cf)
end

local function greenCrystal(cf: CFrame, seed: number)
	local m = crystalCluster("NeonCrystal", { c("#5CFF5C"), c("#A8FF3E") }, seed, true, 1)
	lightOn(m, c("#7CFF6B"), 14, 1.2)
	return finish(m, cf)
end

local function glowPipe(cf: CFrame, seed: number)
	local m = prop("GlowPipe")
	P(Vector3.new(16, 1.6, 1.6), c("#5CFF5C"), CFrame.new(0, 1.6, 0), m, { name = "Pipe", shape = "Cylinder", material = Enum.Material.Neon, transparency = 0.1 })
	for _, x in { -6, 0, 6 } do
		B(Vector3.new(0.8, 2.6, 2.2), c("#3A4656"), CFrame.new(x, 1.3, 0), m, { name = "Bracket" })
	end
	local _ = seed
	return finish(m, cf)
end

local function coolingFactory(cf: CFrame, seed: number)
	local m = prop("CoolingTowerFactory")
	B(Vector3.new(18, 8, 10), c("#4A5262"), CFrame.new(0, 4, 0), m, { name = "Factory", studs = "top" })
	B(Vector3.new(2, 10, 2), c("#3A4040"), CFrame.new(6, 13, 2), m, { name = "Chimney" })
	for _, x in { -14, -24 } do
		local layers = { { 10, 3 }, { 9, 3 }, { 8, 3 }, { 8.4, 3 }, { 9, 2 } }
		local y = 0
		for _, l in layers do
			CY(l[1], l[2], c("#B8BCC6"), CFrame.new(x, y + l[2] / 2, 0), m, { name = "CoolingTower" })
			y += l[2]
		end
		radiationSign(m, CFrame.new(x, 6, -4.6), 2.5)
	end
	local _ = seed
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Cursed Carnival
----------------------------------------------------------------------------------------
local function bigTop(cf: CFrame, seed: number)
	local m = prop("BigTopTent")
	local red, white = c("#D83A3A"), Palette.White
	-- striped wall: alternating vertical panels around a circle
	local n = 12
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		B(Vector3.new(4.4, 7, 0.6), (i % 2 == 0) and red or white, CFrame.new(0, 3.5, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -8), m, { name = "Wall", studs = false })
	end
	-- stepped cone roof
	local y = 7
	for i, d in { 17, 13, 9, 5 } do
		CY(d, 2, (i % 2 == 0) and white or red, CFrame.new(0, y + 1, 0), m, { name = "Roof" })
		y += 2
	end
	B(Vector3.new(0.4, 3, 0.4), Palette.Black, CFrame.new(0, y + 1.5, 0), m, { name = "FlagPole" })
	P(Vector3.new(1.8, 1.1, 0.1), c("#FFD400"), CFrame.new(0.9, y + 2.4, 0), m, { name = "Flag", decor = true })
	-- entrance
	B(Vector3.new(4, 5, 0.2), c("#2A1A30"), CFrame.new(0, 2.5, -8.3), m, { name = "Entrance" })
	local _ = seed
	return finish(m, cf)
end

local function ferrisWheel(cf: CFrame, seed: number)
	local m = prop("FerrisWheel")
	local R = 12
	local hub = CFrame.new(0, R + 3, 0)
	local rim = c("#E8E2F5")
	for _, z in { -0.8, 0.8 } do
		Build.ring(R, 0.6, 0.6, rim, hub * CFrame.new(0, 0, z) * CFrame.Angles(math.rad(90), 0, 0), m, { name = "Rim", segments = 20 })
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		P(Vector3.new(0.4, R, 0.4), c("#B9A8E0"), hub * CFrame.Angles(0, 0, a) * CFrame.new(0, R / 2, 0), m, { name = "Spoke", decor = true })
		local gpos = hub * CFrame.Angles(0, 0, a) * CFrame.new(0, R, 0)
		B(Vector3.new(2.2, 1.8, 2.2), (i % 2 == 0) and c("#FF6FAE") or c("#7AE8FF"), CFrame.new(gpos.Position - Vector3.new(0, 1.4, 0)), m, { name = "Gondola" })
	end
	CY(2, 2.4, Palette.Gold, hub * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, 0, 0), m, { name = "Hub" })
	for _, side in { -1, 1 } do
		B(Vector3.new(1, R + 4, 1), c("#5A4A70"), CFrame.new(side * 4, (R + 3) / 2, -2) * CFrame.Angles(0, 0, math.rad(side * 16)), m, { name = "Support" })
		B(Vector3.new(1, R + 4, 1), c("#5A4A70"), CFrame.new(side * 4, (R + 3) / 2, 2) * CFrame.Angles(0, 0, math.rad(side * 16)), m, { name = "Support" })
	end
	m:SetAttribute("Spin", 0) -- rotating wheel is optional; the client can spin "Rim"/"Spoke"
	local _ = seed
	return finish(m, cf)
end

local function drum(cf: CFrame, seed: number)
	local m = prop("Drum")
	CY(3.2, 2.4, c("#C81E1E"), CFrame.new(0, 1.2, 0), m, { name = "Shell" })
	CY(3.3, 0.3, Palette.Gold, CFrame.new(0, 0.15, 0), m, { name = "Rim" })
	CY(3.3, 0.3, Palette.Gold, CFrame.new(0, 2.25, 0), m, { name = "Rim" })
	CY(3.1, 0.1, c("#F3F1EA"), CFrame.new(0, 2.42, 0), m, { name = "Skin" })
	local _ = seed
	return finish(m, cf)
end

local function whiteCart(cf: CFrame, seed: number)
	local m = prop("WhiteCart")
	B(Vector3.new(4, 2.4, 3), Palette.White, CFrame.new(0, 2, 0), m, { name = "Cart", studs = "top" })
	B(Vector3.new(4.4, 0.4, 3.4), c("#C81E1E"), CFrame.new(0, 3.4, 0), m, { name = "Trim" })
	for _, x in { -1.6, 1.6 } do
		P(Vector3.new(0.5, 1.6, 1.6), Palette.Black, CFrame.new(x, 0.8, -1.6), m, { name = "Wheel", shape = "Cylinder" })
		P(Vector3.new(0.5, 1.6, 1.6), Palette.Black, CFrame.new(x, 0.8, 1.6), m, { name = "Wheel", shape = "Cylinder" })
	end
	B(Vector3.new(0.3, 3, 0.3), Palette.White, CFrame.new(0, 5, 0), m, { name = "Pole" })
	B(Vector3.new(4.6, 0.4, 3.6), c("#7A4A9E"), CFrame.new(0, 6.6, 0), m, { name = "Canopy", studs = "top" })
	local _ = seed
	return finish(m, cf)
end

local function faceGate(cf: CFrame, seed: number)
	local m = prop("FaceGate")
	local face = c("#F0E6D2")
	B(Vector3.new(30, 22, 4), face, CFrame.new(0, 11, 0), m, { name = "Face", studs = "top" })
	-- mouth opening = the gate (dark), eyes glow
	B(Vector3.new(14, 10, 4.2), c("#1A0F22"), CFrame.new(0, 5, 0), m, { name = "Mouth" })
	for _, x in { -6.5, 6.5 } do
		B(Vector3.new(5, 4, 0.4), Palette.Black, CFrame.new(x, 15, -2.1), m, { name = "EyeSocket" })
		Build.neon(Vector3.new(2, 2, 0.2), c("#FF3BD6"), CFrame.new(x, 15, -2.35), m, { name = "Eye" })
	end
	for i = 0, 5 do
		B(Vector3.new(2, 1.6, 0.6), Palette.White, CFrame.new(-6 + i * 2.4, 9.2, -2.2), m, { name = "Tooth" })
	end
	B(Vector3.new(32, 2, 5), c("#7A4A9E"), CFrame.new(0, 23, 0), m, { name = "Hat" })
	local _ = seed
	return finish(m, cf)
end

local function bunting(cf: CFrame, seed: number)
	local m = prop("FlagBunting")
	local len = 20
	P(Vector3.new(len, 0.12, 0.12), Palette.Black, CFrame.new(0, 8, 0), m, { name = "Rope", decor = true })
	local cols = { c("#FF3B3B"), c("#FFD400"), c("#3C8DE0"), c("#5BD15B"), c("#B15CFF") }
	for i = 0, 9 do
		local x = -len / 2 + 1 + i * 2
		P(Vector3.new(0.1, 1.4, 1.4), cols[i % #cols + 1], CFrame.new(x, 7.2, 0) * CFrame.Angles(0, math.rad(90), math.rad(180)), m, { name = "Pennant", shape = "Wedge", decor = true })
	end
	for _, x in { -len / 2, len / 2 } do
		B(Vector3.new(0.5, 8.5, 0.5), c("#5A4A70"), CFrame.new(x, 4.25, 0), m, { name = "Pole" })
	end
	local _ = seed
	return finish(m, cf)
end

local function victorian(cf: CFrame, seed: number)
	local m = prop("VictorianBuilding")
	local rng = Build.rng(seed)
	local h = rng:NextInteger(14, 20)
	local white, purple = c("#F0ECF5"), c("#6B3FA0")
	B(Vector3.new(10, h, 8), white, CFrame.new(0, h / 2, 0), m, { name = "Body", studs = "top" })
	for row = 0, math.floor((h - 4) / 4) do
		for _, x in { -2.8, 2.8 } do
			B(Vector3.new(2, 2.4, 0.4), purple, CFrame.new(x, 3 + row * 4, -4.1), m, { name = "Window" })
			Build.neon(Vector3.new(1.4, 1.8, 0.1), c("#FFE08A"), CFrame.new(x, 3 + row * 4, -4.35), m, { name = "Light" })
		end
	end
	-- stepped roof and a tower cap
	B(Vector3.new(11, 1.5, 9), purple, CFrame.new(0, h + 0.75, 0), m, { name = "Roof", studs = "top" })
	B(Vector3.new(7, 1.5, 6), purple, CFrame.new(0, h + 2.25, 0), m, { name = "Roof", studs = "top" })
	B(Vector3.new(3, 4, 3), white, CFrame.new(3, h + 3, -1.5), m, { name = "Turret" })
	B(Vector3.new(3.6, 1.2, 3.6), purple, CFrame.new(3, h + 5.6, -1.5), m, { name = "TurretCap" })
	return finish(m, cf)
end

----------------------------------------------------------------------------------------
-- Starfall Heights / Frozen
----------------------------------------------------------------------------------------
local function floatingIsland(cf: CFrame, seed: number)
	local m = prop("FloatingIsland")
	local rng = Build.rng(seed)
	local y = 10
	B(Vector3.new(12, 1.5, 12), c("#5A3FA0"), CFrame.new(0, y, 0), m, { name = "Top", studs = "top" })
	B(Vector3.new(12.2, 0.6, 12.2), c("#8FE48D"), CFrame.new(0, y + 1, 0), m, { name = "Grass", studs = "top" })
	for i, w in { 10, 7, 4 } do
		B(Vector3.new(w, 2.5, w), c("#3E2A70"):Lerp(Color3.new(0, 0, 0), i * 0.08), CFrame.new(rng:NextNumber(-0.6, 0.6), y - 0.75 - i * 2.5 + 1.25, rng:NextNumber(-0.6, 0.6)), m, { name = "Rock", studs = "sides" })
	end
	m:SetAttribute("Bob", 1.2)
	return finish(m, cf)
end

local function starPillar(cf: CFrame, seed: number)
	local m = prop("StarPillar")
	B(Vector3.new(3, 12, 3), c("#2A1F5A"), CFrame.new(0, 6, 0), m, { name = "Pillar", studs = "sides" })
	local star = Build.invisible("StarAnchor", Vector3.new(1, 1, 1), CFrame.new(0, 14, 0), m)
	Build.billboard(star, { { name = "Star", text = "★", color = c("#FFE27A"), stroke = c("#7A5A00") } }, { name = "StarGlyph", width = 5, height = 5 })
	Build.light(star, c("#FFE27A"), 16, 1.5)
	Build.particles(star, { name = "Twinkle", color = c("#FFF3B0"), rate = 6, size = 0.6 })
	local _ = seed
	return finish(m, cf)
end

local function fallingStars(cf: CFrame, seed: number)
	local m = prop("FallingStars")
	local anchor = Build.invisible("SkyAnchor", Vector3.new(30, 1, 30), CFrame.new(0, 40, 0), m)
	Build.particles(anchor, { name = "FallingStars", color = c("#FFF3B0"), rate = 3, size = 0.8, lifeMin = 2, lifeMax = 3, speedMin = 18, speedMax = 26, spread = 15, acceleration = Vector3.new(-6, -10, 0) })
	local _ = seed
	return finish(m, cf)
end

local function snowDrift(cf: CFrame, seed: number)
	local m = prop("SnowDrift")
	local rng = Build.rng(seed)
	for _ = 1, 3 do
		local s = rng:NextNumber(2, 4)
		B(Vector3.new(s * 1.5, s * 0.5, s), Palette.Snow, CFrame.new(rng:NextNumber(-1.5, 1.5), s * 0.25, rng:NextNumber(-1.5, 1.5)), m, { name = "Snow", studs = "top" })
	end
	return finish(m, cf)
end

local function frozenTree(cf: CFrame, seed: number)
	local m = Nature.VoxelTree(cf, { seed = seed, variant = "snowy", leaf = c("#9FD8F0"), leafLight = c("#C9F0FF") })
	m.Name = "FrozenTree"
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Leaves" then
			p.Material = Enum.Material.Ice
		end
	end
	return m
end

----------------------------------------------------------------------------------------
-- The kits
----------------------------------------------------------------------------------------
local function wrap(fn)
	return function(cf: CFrame, seed: number?)
		return fn(cf, seed or 1)
	end
end

Kits.Kits = {
	Savanna = {
		{ name = "AcaciaTree", build = wrap(acacia), weight = 3 },
		{ name = "RockCluster", build = wrap(function(cf, s) return Nature.RockCluster(cf, { seed = s }) end), weight = 2 },
		{ name = "GrassTufts", build = wrap(grassTufts), weight = 3 },
		{ name = "WhiteFlowers", build = wrap(flowers), weight = 2 },
	},
	Ocean = {
		{ name = "Seaweed", build = wrap(seaweed), weight = 3 },
		{ name = "CoralBlock", build = wrap(coral), weight = 3 },
		{ name = "Shells", build = wrap(shells), weight = 2 },
		{ name = "SmallChest", build = wrap(smallChest), weight = 1 },
		{ name = "StoneArch", build = wrap(function(cf) local m = arch("StoneArch", 20, 16, 2.4, c("#9AA3AD")) return finish(m, cf) end), weight = 0, landmark = true },
	},
	Taiga = {
		{ name = "SnowyPine", build = wrap(function(cf, s) return finish(pine("SnowyPine", 16, true, s), cf) end), weight = 4 },
		{ name = "SnowyRocks", build = wrap(function(cf, s) return Nature.RockCluster(cf, { seed = s, color = c("#E6EEF5"), colorDark = c("#AEB8C4") }) end), weight = 2 },
		{ name = "IceArch", build = wrap(function(cf) local m = arch("IceArch", 22, 24, 3, c("#BFEFFF"), Enum.Material.Ice, 0.1) return finish(m, cf) end), weight = 0, landmark = true },
	},
	Desert = {
		{ name = "Cactus", build = wrap(cactus), weight = 3 },
		{ name = "SandBlocks", build = wrap(sandBlocks), weight = 2 },
		{ name = "Pyramid", build = wrap(pyramid), weight = 0, landmark = true },
		{ name = "Bones", build = wrap(bones), weight = 2 },
	},
	Volcano = {
		{ name = "BlackRocks", build = wrap(blackRocks), weight = 3 },
		{ name = "LavaChannel", build = wrap(lavaChannel), weight = 2 },
		{ name = "AshTree", build = wrap(function(cf, s) local m = Nature.VoxelTree(cf, { seed = s, leaf = c("#6E6E73"), leafLight = c("#8E8E94") }) m.Name = "AshTree" for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Name == "Trunk" then p.Color = c("#1A1A1F") end end return m end), weight = 2 },
	},
	Hell = {
		{ name = "Obelisk", build = wrap(obelisk), weight = 3 },
		{ name = "Torch", build = wrap(torch), weight = 3 },
		{ name = "RedWrappedPillar", build = wrap(redPillar), weight = 2 },
		{ name = "Tombstone", build = wrap(function(cf, s) return tombstone(cf, s) end), weight = 2 },
		{ name = "DeadTree", build = wrap(deadTree), weight = 2 },
		{ name = "MarbleColumn", build = wrap(marbleColumn), weight = 2 },
	},
	["Mythical Paradise"] = {
		{ name = "CrystalTree", build = wrap(crystalTree), weight = 3 },
		{ name = "FloatingCrystal", build = wrap(floatingCrystal), weight = 2 },
		{ name = "GlowingMushroom", build = wrap(mushroom), weight = 3 },
		{ name = "IcicleFringe", build = wrap(icicleFringe), weight = 1 },
	},
	["Shadow Realm"] = {
		{ name = "GhostSpire", build = wrap(ghostSpire), weight = 3 },
		{ name = "PowerPylon", build = wrap(pylon), weight = 1 },
		{ name = "Gravestone", build = wrap(function(cf, s) return tombstone(cf, s, c("#2A2E3A")) end), weight = 3 },
		{ name = "FogPatch", build = wrap(fogPatch), weight = 1 },
	},
	["Harvest Fields"] = {
		{ name = "Cornstalks", build = wrap(cornstalks), weight = 4 },
		{ name = "Scarecrow", build = wrap(scarecrow), weight = 1 },
		{ name = "HayBale", build = wrap(hayBale), weight = 2 },
		{ name = "ShortFence", build = wrap(shortFence), weight = 2 },
	},
	["Phantom Harbor"] = {
		{ name = "DockCrane", build = wrap(dockCrane), weight = 1 },
		{ name = "Mast", build = wrap(mast), weight = 2 },
		{ name = "Container", build = wrap(container), weight = 3 },
		{ name = "GhostTree", build = wrap(ghostTree), weight = 2 },
		{ name = "HazardGantry", build = wrap(hazardGantry), weight = 0, landmark = true },
	},
	["Nuclear Wasteland"] = {
		{ name = "Skyscraper", build = wrap(skyscraper), weight = 3 },
		{ name = "ClockTower", build = wrap(clockTower), weight = 0, landmark = true },
		{ name = "OverpassBridge", build = wrap(overpass), weight = 1 },
		{ name = "RustyCar", build = wrap(rustyCar), weight = 2 },
		{ name = "HazardBarrel", build = wrap(hazardBarrel), weight = 3 },
		{ name = "NeonCrystal", build = wrap(greenCrystal), weight = 2 },
		{ name = "GlowPipe", build = wrap(glowPipe), weight = 2 },
		{ name = "CoolingTowerFactory", build = wrap(coolingFactory), weight = 0, landmark = true },
	},
	["Cursed Carnival"] = {
		{ name = "LampPost", build = wrap(function(cf) return Nature.LampPost(cf) end), weight = 3 },
		{ name = "BigTopTent", build = wrap(bigTop), weight = 2 },
		{ name = "FerrisWheel", build = wrap(ferrisWheel), weight = 0, landmark = true },
		{ name = "Drum", build = wrap(drum), weight = 2 },
		{ name = "WhiteCart", build = wrap(whiteCart), weight = 2 },
		{ name = "FaceGate", build = wrap(faceGate), weight = 0, landmark = true },
		{ name = "FlagBunting", build = wrap(bunting), weight = 2 },
		{ name = "VictorianBuilding", build = wrap(victorian), weight = 2 },
	},
	["Starfall Heights"] = {
		{ name = "FloatingIsland", build = wrap(floatingIsland), weight = 2 },
		{ name = "StarPillar", build = wrap(starPillar), weight = 3 },
		{ name = "FallingStars", build = wrap(fallingStars), weight = 1 },
	},
	Frozen = {
		{ name = "IceCrystalCluster", build = wrap(function(cf, s) return finish(crystalCluster("IceCrystalCluster", { c("#BFF4FF"), c("#7FD8FF") }, s, false, 1.2), cf) end), weight = 3 },
		{ name = "SnowDrift", build = wrap(snowDrift), weight = 3 },
		{ name = "FrozenTree", build = wrap(frozenTree), weight = 3 },
		{ name = "IceArch", build = wrap(function(cf) local m = arch("IceArch", 22, 24, 3, c("#D6F6FF"), Enum.Material.Ice, 0.1) return finish(m, cf) end), weight = 0, landmark = true },
	},
}

Kits.Order = { "Savanna", "Ocean", "Taiga", "Desert", "Volcano", "Hell", "Mythical Paradise", "Shadow Realm", "Harvest Fields", "Phantom Harbor", "Nuclear Wasteland", "Cursed Carnival", "Starfall Heights", "Frozen" }

function Kits.worldKit(name: string)
	return Kits.Kits[name] or {}
end

return Kits

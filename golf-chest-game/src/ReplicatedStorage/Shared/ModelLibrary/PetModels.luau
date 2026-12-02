-- PetModels: makePet(petId, variant) (prompt 3, Task 8). Builds a blocky studded voxel pet from
-- the pet's archetype, palette and features. No model files: Giant, Gold and Diamond are made in code.
-- A normal pet is about 4 to 8 studs tall, a Giant twice that. Faces -Z, stands on y = 0.

local Build = require(script.Parent.Build)
local Palette = require(script.Parent.Parent.Palette)

local PetModels = {}

local GOLD = Color3.fromHex("F2C14E")
local DIAMOND = Color3.fromHex("BFF4FF")
local BLACK = Color3.fromHex("14161C")
local WHITE = Color3.fromHex("FFFFFF")

-- size factor per archetype so every pet lands at 4 to 8 studs tall
local SCALE = {
	quadruped = 1.0, bird = 1.0, dragon = 1.15, fish = 1.0, blob = 1.0, insect = 1.0, robot = 1.15, reptile = 1.0,
	ghost = 1.1, plant = 1.0, crab = 1.0, snake = 1.0, bat = 1.0, bear = 1.25, cat = 1.0, dog = 1.05, rodent = 0.9,
	turtle = 1.1, whale = 1.2, jellyfish = 1.0, golem = 1.05, imp = 1.0, hydra = 0.95, phoenix = 1.05, sprite = 0.95,
}

type Ctx = { m: Model, c1: Color3, c2: Color3, c3: Color3, glow: boolean }

local function box(ctx: Ctx, size: Vector3, color: Color3, cf: CFrame, name: string?, opts: any?)
	opts = opts or {}
	opts.name = name or "Part"
	if opts.studs == nil then
		opts.studs = "top"
	end
	return Build.brick(size, color, cf, ctx.m, opts)
end

-- face on the front (-Z) of a head whose centre is `head` and size `hs`
local function face(ctx: Ctx, head: CFrame, hs: Vector3, eyeScale: number?)
	local e = (eyeScale or 1) * hs.X * 0.18
	local z = -hs.Z / 2 - 0.02
	for _, sx in { -1, 1 } do
		local eye = head * CFrame.new(sx * hs.X * 0.24, hs.Y * 0.08, z)
		if ctx.glow then
			Build.neon(Vector3.new(e, e * 1.2, 0.1), ctx.c3, eye, ctx.m, { name = "Eye" })
		else
			box(ctx, Vector3.new(e, e * 1.25, 0.12), BLACK, eye, "Eye", { studs = false, decor = true })
			box(ctx, Vector3.new(e * 0.4, e * 0.4, 0.06), WHITE, eye * CFrame.new(-e * 0.18, e * 0.25, -0.08), "Shine", { studs = false, decor = true })
		end
	end
	-- blush
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(e * 0.9, e * 0.4, 0.06), Color3.fromHex("FF8FA3"), head * CFrame.new(sx * hs.X * 0.33, -hs.Y * 0.15, z - 0.01), "Blush", { studs = false, decor = true })
	end
end

local function legs(ctx: Ctx, w: number, l: number, h: number, thick: number, color: Color3, count: number?)
	local n = count or 4
	if n == 4 then
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				box(ctx, Vector3.new(thick, h, thick), color, CFrame.new(sx * (w / 2 - thick / 2), h / 2, sz * (l / 2 - thick / 2)), "Leg")
			end
		end
	else
		for i = 0, n / 2 - 1 do
			for _, sx in { -1, 1 } do
				local z = -l / 2 + (i + 0.5) * l / (n / 2)
				box(ctx, Vector3.new(thick * 2.4, thick, thick), color, CFrame.new(sx * (w / 2 + thick), h, z) * CFrame.Angles(0, 0, math.rad(-35 * sx)), "Leg", { studs = false })
			end
		end
	end
end

local function wings(ctx: Ctx, at: CFrame, span: number, color: Color3)
	for _, sx in { -1, 1 } do
		for i = 0, 2 do
			local len = span * (1 - i * 0.22)
			box(ctx, Vector3.new(len, 0.45, 1.1 - i * 0.2), (i % 2 == 0) and color or color:Lerp(WHITE, 0.25), at * CFrame.new(sx * 0.4, -i * 0.42, i * 0.25) * CFrame.Angles(0, 0, math.rad(25 * sx)) * CFrame.new(sx * len / 2, 0, 0), "Wing", { decor = true })
		end
	end
end

----------------------------------------------------------------------------------------
-- body plans: each returns the head CFrame and head size (for features)
----------------------------------------------------------------------------------------
local Plans = {}

local function fourLegged(ctx: Ctx, o: any)
	local w, h, l, legH = o.body.X, o.body.Y, o.body.Z, o.legH
	box(ctx, o.body, ctx.c1, CFrame.new(0, legH + h / 2, 0), "Body", { studs = "topsides" })
	box(ctx, Vector3.new(w * 0.7, h * 0.35, l * 0.8), ctx.c3, CFrame.new(0, legH + h * 0.18 - 0.02, 0), "Belly", { studs = false })
	legs(ctx, w, l * 0.85, legH, o.legT or 0.9, ctx.c1:Lerp(BLACK, 0.15))
	local hs = o.head
	local head = CFrame.new(0, legH + h + hs.Y * 0.25, -l / 2 - hs.Z * 0.25)
	box(ctx, hs, ctx.c1, head, "Head", { studs = "topsides" })
	if o.snout then
		box(ctx, o.snout, ctx.c3, head * CFrame.new(0, -hs.Y * 0.22, -hs.Z / 2 - o.snout.Z / 2 + 0.05), "Snout", { studs = false })
		box(ctx, Vector3.new(o.snout.X * 0.35, o.snout.Y * 0.3, 0.1), BLACK, head * CFrame.new(0, -hs.Y * 0.1, -hs.Z / 2 - o.snout.Z), "Nose", { studs = false, decor = true })
	end
	if o.ears == "round" then
		for _, sx in { -1, 1 } do
			box(ctx, Vector3.new(hs.X * 0.3, hs.Y * 0.3, hs.Z * 0.2), ctx.c1, head * CFrame.new(sx * hs.X * 0.38, hs.Y * 0.6, 0.1), "Ear")
		end
	elseif o.ears == "pointy" then
		for _, sx in { -1, 1 } do
			box(ctx, Vector3.new(hs.X * 0.28, hs.Y * 0.55, hs.Z * 0.18), ctx.c2, head * CFrame.new(sx * hs.X * 0.32, hs.Y * 0.7, 0.1) * CFrame.Angles(0, 0, math.rad(-12 * sx)), "Ear")
		end
	elseif o.ears == "long" then
		for _, sx in { -1, 1 } do
			box(ctx, Vector3.new(hs.X * 0.22, hs.Y * 1.0, hs.Z * 0.18), ctx.c1, head * CFrame.new(sx * hs.X * 0.26, hs.Y * 0.95, 0.15), "Ear")
		end
	end
	if o.tail then
		box(ctx, o.tail, ctx.c2, CFrame.new(0, legH + h * 0.8, l / 2 + o.tail.Z / 2 - 0.1) * CFrame.Angles(math.rad(o.tailUp or 25), 0, 0), "Tail")
	end
	face(ctx, head, hs, o.eye)
	return head, hs, CFrame.new(0, legH + h, 0)
end

Plans.quadruped = function(ctx) return fourLegged(ctx, { body = Vector3.new(3, 2.4, 4.2), legH = 1.6, head = Vector3.new(2.3, 2.2, 2), snout = Vector3.new(1.4, 0.9, 0.8), ears = "pointy", tail = Vector3.new(0.6, 0.6, 1.4) }) end
Plans.bear = function(ctx) return fourLegged(ctx, { body = Vector3.new(3.6, 3, 4.4), legH = 1.4, legT = 1.2, head = Vector3.new(2.8, 2.5, 2.3), snout = Vector3.new(1.5, 1, 0.8), ears = "round" }) end
Plans.cat = function(ctx) return fourLegged(ctx, { body = Vector3.new(2.4, 2, 3.4), legH = 1.3, legT = 0.7, head = Vector3.new(2.6, 2.3, 2.1), ears = "pointy", tail = Vector3.new(0.5, 0.5, 2.2), tailUp = 55, eye = 1.2 }) end
Plans.dog = function(ctx) return fourLegged(ctx, { body = Vector3.new(2.6, 2.2, 3.6), legH = 1.4, legT = 0.8, head = Vector3.new(2.4, 2.2, 2.1), snout = Vector3.new(1.3, 0.9, 0.9), ears = "long", tail = Vector3.new(0.5, 0.5, 1.4), tailUp = 45 }) end
Plans.rodent = function(ctx) return fourLegged(ctx, { body = Vector3.new(2.6, 2.4, 3), legH = 0.8, legT = 0.7, head = Vector3.new(2.4, 2.2, 2), ears = "round", tail = Vector3.new(0.4, 0.4, 2.2), tailUp = 10, eye = 1.2 }) end
Plans.reptile = function(ctx) return fourLegged(ctx, { body = Vector3.new(2.6, 1.6, 4.4), legH = 0.9, legT = 0.8, head = Vector3.new(2, 1.5, 2.2), snout = Vector3.new(1.4, 0.7, 0.9), tail = Vector3.new(0.9, 0.7, 3), tailUp = -5 }) end
Plans.turtle = function(ctx)
	local head, hs, top = fourLegged(ctx, { body = Vector3.new(3, 1.4, 3.6), legH = 0.9, legT = 1, head = Vector3.new(1.8, 1.6, 1.8) })
	box(ctx, Vector3.new(3.8, 1.2, 4.2), ctx.c2, CFrame.new(0, 2.6, 0.2), "Shell", { studs = "topsides" })
	box(ctx, Vector3.new(2.6, 0.9, 3), ctx.c2:Lerp(WHITE, 0.15), CFrame.new(0, 3.5, 0.2), "ShellTop", { studs = "top" })
	return head, hs, top
end
Plans.dragon = function(ctx)
	local head, hs, top = fourLegged(ctx, { body = Vector3.new(3, 2.6, 4.4), legH = 1.5, legT = 1, head = Vector3.new(2.6, 2.3, 2.4), snout = Vector3.new(1.6, 1, 1), tail = Vector3.new(1, 0.9, 3), tailUp = 15 })
	wings(ctx, CFrame.new(0, 4.6, 0.3), 3.2, ctx.c2)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.4, 1.1, 0.4), ctx.c3, head * CFrame.new(sx * 0.7, hs.Y * 0.75, 0.4) * CFrame.Angles(math.rad(-25), 0, 0), "Horn")
	end
	return head, hs, top
end
Plans.hydra = function(ctx)
	box(ctx, Vector3.new(3.6, 2.6, 4), ctx.c1, CFrame.new(0, 2.6, 0.4), "Body", { studs = "topsides" })
	legs(ctx, 3.6, 3.2, 1.3, 1, ctx.c1:Lerp(BLACK, 0.15))
	local mainHead, mainHs
	for i, sx in { -1, 0, 1 } do
		local neck = CFrame.new(sx * 1.2, 4.2, -1.4) * CFrame.Angles(math.rad(-20), 0, math.rad(-20 * sx))
		box(ctx, Vector3.new(0.9, 2.6, 0.9), ctx.c2, neck * CFrame.new(0, 0.9, 0), "Neck")
		local hs = Vector3.new(1.6, 1.4, 1.8)
		local head = CFrame.new((neck * CFrame.new(0, 2.4, 0)).Position)
		box(ctx, hs, ctx.c1, head, "Head", { studs = "topsides" })
		face(ctx, head, hs)
		if i == 2 then
			mainHead, mainHs = head, hs
		end
	end
	box(ctx, Vector3.new(1, 0.9, 2.6), ctx.c2, CFrame.new(0, 2.4, 3.6), "Tail")
	return mainHead, mainHs, CFrame.new(0, 3.9, 0)
end
Plans.bird = function(ctx)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.35, 1.2, 0.35), Color3.fromHex("F2A33A"), CFrame.new(sx * 0.6, 0.6, 0), "Leg", { studs = false })
		box(ctx, Vector3.new(0.8, 0.25, 1), Color3.fromHex("F2A33A"), CFrame.new(sx * 0.6, 0.12, -0.25), "Foot", { studs = false })
	end
	box(ctx, Vector3.new(3, 3, 3.2), ctx.c1, CFrame.new(0, 2.7, 0), "Body", { studs = "topsides" })
	box(ctx, Vector3.new(2.2, 1.6, 0.3), ctx.c3, CFrame.new(0, 2.4, -1.62), "Chest", { studs = false })
	local hs = Vector3.new(2.6, 2.3, 2.4)
	local head = CFrame.new(0, 5.2, -0.3)
	box(ctx, hs, ctx.c1, head, "Head", { studs = "topsides" })
	box(ctx, Vector3.new(0.9, 0.6, 0.9), Color3.fromHex("FFB52E"), head * CFrame.new(0, -0.25, -1.55), "Beak", { studs = false })
	face(ctx, head, hs)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.5, 2, 2.2), ctx.c2, CFrame.new(sx * 1.72, 2.8, 0.2), "Wing")
	end
	box(ctx, Vector3.new(1.6, 0.6, 1.2), ctx.c2, CFrame.new(0, 2.2, 1.9) * CFrame.Angles(math.rad(20), 0, 0), "TailFeathers")
	return head, hs, CFrame.new(0, 4.2, 0)
end
Plans.phoenix = function(ctx)
	local head, hs, top = Plans.bird(ctx)
	wings(ctx, CFrame.new(0, 3.6, 0.4), 3.4, ctx.c2)
	for i = 0, 2 do
		Build.neon(Vector3.new(0.5, 1.4 - i * 0.3, 0.5), Color3.fromHex("FF8A1A"):Lerp(Color3.fromHex("FFE27A"), i / 2), head * CFrame.new((i - 1) * 0.6, hs.Y * 0.65, 0.3), ctx.m, { name = "Flame" })
	end
	return head, hs, top
end
Plans.bat = function(ctx)
	local hs = Vector3.new(2.6, 2.4, 2.3)
	local head = CFrame.new(0, 4, 0)
	box(ctx, Vector3.new(2.2, 2.2, 2), ctx.c1, CFrame.new(0, 2, 0.2), "Body", { studs = "topsides" })
	box(ctx, hs, ctx.c1, head, "Head", { studs = "topsides" })
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.6, 1.4, 0.4), ctx.c2, head * CFrame.new(sx * 0.9, 1.6, 0.2), "Ear")
	end
	wings(ctx, CFrame.new(0, 3, 0.4), 3, ctx.c2:Lerp(BLACK, 0.2))
	face(ctx, head, hs, 1.2)
	return head, hs, CFrame.new(0, 3.1, 0)
end
Plans.fish = function(ctx, big)
	local k = big and 1.4 or 1
	local y = 2.6 * k
	local body = Vector3.new(2.4, 2.8, 4) * k
	box(ctx, body, ctx.c1, CFrame.new(0, y, 0), "Body", { studs = "topsides" })
	box(ctx, Vector3.new(2.42, 1, 3.2) * k, ctx.c3, CFrame.new(0, y - 0.9 * k, 0), "Belly", { studs = false })
	box(ctx, Vector3.new(0.4, 2.4, 1.4) * k, ctx.c2, CFrame.new(0, y, body.Z / 2 + 0.6 * k), "TailFin")
	box(ctx, Vector3.new(0.3, 1.2, 1.6) * k, ctx.c2, CFrame.new(0, y + 1.8 * k, 0.2), "DorsalFin")
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.9, 0.3, 0.9) * k, ctx.c2, CFrame.new(sx * 1.4 * k, y - 0.6 * k, -0.4) * CFrame.Angles(0, 0, math.rad(-30 * sx)), "Fin")
	end
	-- the front of the body is the "head"
	local hs = Vector3.new(body.X, body.Y, body.Z * 0.5)
	local head = CFrame.new(0, y, -body.Z * 0.25)
	face(ctx, CFrame.new(0, y, 0) * CFrame.new(0, 0, -body.Z / 2 + hs.Z / 2), hs)
	box(ctx, Vector3.new(0.2, 0.6, 0.6) * k, Color3.new(0.85, 0.85, 0.9), CFrame.new(0, y - 0.1, -body.Z / 2), "Mouth", { studs = false, decor = true })
	return head, hs, CFrame.new(0, y + body.Y / 2, 0)
end
Plans.whale = function(ctx)
	local head, hs, top = Plans.fish(ctx, true)
	Build.neon(Vector3.new(0.3, 1.2, 0.3), Color3.fromHex("BFF4FF"), CFrame.new(0, top.Y + 0.7, -0.8), ctx.m, { name = "Spout", transparency = 0.3 })
	return head, hs, top
end
local function blobBody(ctx: Ctx, float: number, tail: boolean)
	local hs = Vector3.new(3.4, 3.2, 3)
	local head = CFrame.new(0, float + 1.8, 0)
	box(ctx, hs, ctx.c1, head, "Body", { studs = "topsides" })
	box(ctx, Vector3.new(2.6, 0.8, 2.4), ctx.c1:Lerp(WHITE, 0.15), head * CFrame.new(0, hs.Y / 2 + 0.4, 0), "Top", { studs = "top" })
	if tail then
		box(ctx, Vector3.new(2.4, 1, 2.2), ctx.c1:Lerp(WHITE, 0.1), head * CFrame.new(0, -hs.Y / 2 - 0.4, 0.2), "Tail", { transparency = 0.2 })
		box(ctx, Vector3.new(1.2, 0.8, 1.2), ctx.c1:Lerp(WHITE, 0.2), head * CFrame.new(0.4, -hs.Y / 2 - 1.1, 0.4), "TailTip", { transparency = 0.3 })
	end
	face(ctx, head, hs, 1.3)
	return head, hs, head * CFrame.new(0, hs.Y / 2, 0)
end
Plans.blob = function(ctx) return blobBody(ctx, 0, false) end
Plans.ghost = function(ctx)
	local head, hs, top = blobBody(ctx, 1.6, true)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.8, 1, 0.8), ctx.c1, head * CFrame.new(sx * 2, -0.4, 0) * CFrame.Angles(0, 0, math.rad(30 * sx)), "Arm")
	end
	return head, hs, top
end
Plans.jellyfish = function(ctx)
	local hs = Vector3.new(3.4, 2.4, 3.4)
	local head = CFrame.new(0, 4.4, 0)
	box(ctx, hs, ctx.c1, head, "Bell", { studs = "topsides", transparency = 0.15 })
	box(ctx, Vector3.new(2.4, 0.8, 2.4), ctx.c1:Lerp(WHITE, 0.2), head * CFrame.new(0, 1.6, 0), "BellTop", { transparency = 0.15 })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		box(ctx, Vector3.new(0.35, 2.6, 0.35), ctx.c2, head * CFrame.new(math.cos(a) * 1.1, -2.4, math.sin(a) * 1.1) * CFrame.Angles(0, 0, math.rad(math.sin(i) * 12)), "Tentacle", { studs = false })
	end
	face(ctx, head, hs, 1.2)
	return head, hs, head * CFrame.new(0, hs.Y / 2, 0)
end
Plans.sprite = function(ctx)
	local head, hs, top = blobBody(ctx, 1.4, false)
	wings(ctx, head * CFrame.new(0, 0, 1.2), 2.4, ctx.c3)
	local body = ctx.m:FindFirstChild("Body")
	if body and body:IsA("BasePart") then
		Build.particles(body, { name = "Dust", color = ctx.c3, rate = 3, size = 0.3 })
	end
	return head, hs, top
end
Plans.insect = function(ctx)
	box(ctx, Vector3.new(2.4, 1.8, 2.6), ctx.c1, CFrame.new(0, 1.6, 0.8), "Abdomen", { studs = "topsides" })
	box(ctx, Vector3.new(2, 1.6, 1.6), ctx.c2, CFrame.new(0, 1.7, -0.9), "Thorax", { studs = "topsides" })
	legs(ctx, 2, 3, 0.8, 0.35, BLACK, 6)
	local hs = Vector3.new(2.2, 2, 1.8)
	local head = CFrame.new(0, 2.6, -2.3)
	box(ctx, hs, ctx.c1, head, "Head", { studs = "topsides" })
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.2, 1.4, 0.2), BLACK, head * CFrame.new(sx * 0.5, 1.5, 0) * CFrame.Angles(math.rad(-20), 0, math.rad(-20 * sx)), "Antenna", { studs = false })
	end
	face(ctx, head, hs, 1.3)
	return head, hs, CFrame.new(0, 2.5, 0)
end
Plans.crab = function(ctx)
	box(ctx, Vector3.new(4, 1.8, 3), ctx.c1, CFrame.new(0, 1.8, 0), "Shell", { studs = "topsides" })
	legs(ctx, 3.6, 2.4, 0.9, 0.35, ctx.c1:Lerp(BLACK, 0.2), 6)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.5, 0.5, 1.4), ctx.c1, CFrame.new(sx * 1.8, 2, -1.8), "Arm")
		box(ctx, Vector3.new(1.2, 1, 1.2), ctx.c2, CFrame.new(sx * 1.9, 2.4, -2.7), "Claw")
	end
	local hs = Vector3.new(2.4, 1, 0.6)
	local head = CFrame.new(0, 2.4, -1.5)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.25, 1, 0.25), ctx.c1, CFrame.new(sx * 0.6, 3, -1.2), "Stalk", { studs = false })
	end
	face(ctx, CFrame.new(0, 3.4, -1.2), Vector3.new(2.2, 0.8, 0.2), 1.2)
	return head, hs, CFrame.new(0, 2.7, 0)
end
Plans.snake = function(ctx)
	-- a coil of three stacked rings and a raised head
	for i, r in { 2.2, 1.6, 1.1 } do
		local y = 0.5 + (i - 1) * 0.9
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			box(ctx, Vector3.new(1.2, 0.9, 1.2), (k % 2 == 0) and ctx.c1 or ctx.c2, CFrame.new(math.cos(a) * r * 0.8, y, math.sin(a) * r * 0.8 + 0.4), "Coil", { studs = "top" })
		end
	end
	box(ctx, Vector3.new(1.1, 2.4, 1.1), ctx.c1, CFrame.new(0, 3.6, -0.6), "Neck")
	local hs = Vector3.new(2, 1.5, 2.2)
	local head = CFrame.new(0, 5.2, -1)
	box(ctx, hs, ctx.c1, head, "Head", { studs = "topsides" })
	box(ctx, Vector3.new(0.15, 0.1, 0.7), Color3.fromHex("FF3B5C"), head * CFrame.new(0, -0.4, -1.4), "Tongue", { studs = false, decor = true })
	face(ctx, head, hs)
	return head, hs, CFrame.new(0, 3, 0)
end
local function biped(ctx: Ctx, o: any)
	local legH, torso = o.legH, o.torso
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(torso.X * 0.4, legH, torso.Z * 0.8), ctx.c2, CFrame.new(sx * torso.X * 0.25, legH / 2, 0), "Leg")
	end
	box(ctx, torso, ctx.c1, CFrame.new(0, legH + torso.Y / 2, 0), "Torso", { studs = "topsides" })
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(o.arm.X, o.arm.Y, o.arm.Z), ctx.c1:Lerp(BLACK, 0.1), CFrame.new(sx * (torso.X / 2 + o.arm.X / 2), legH + torso.Y - o.arm.Y / 2, 0), "Arm")
	end
	local hs = o.head
	local head = CFrame.new(0, legH + torso.Y + hs.Y / 2, 0)
	box(ctx, hs, o.headColor or ctx.c1, head, "Head", { studs = "topsides" })
	face(ctx, head, hs, o.eye)
	return head, hs, CFrame.new(0, legH + torso.Y, 0)
end
Plans.robot = function(ctx)
	local head, hs, top = biped(ctx, { legH = 1.6, torso = Vector3.new(2.8, 2.4, 2), arm = Vector3.new(0.8, 2, 0.8), head = Vector3.new(2.4, 2, 2), headColor = Color3.fromHex("9AA3AD"), eye = 1.2 })
	box(ctx, Vector3.new(0.2, 1, 0.2), BLACK, head * CFrame.new(0, hs.Y / 2 + 0.5, 0), "Antenna", { studs = false })
	Build.neon(Vector3.new(0.4, 0.4, 0.4), ctx.c3, head * CFrame.new(0, hs.Y / 2 + 1.1, 0), ctx.m, { name = "AntennaTip" })
	Build.neon(Vector3.new(1.2, 0.5, 0.1), ctx.c3, CFrame.new(0, 2.8, -1.05), ctx.m, { name = "ChestLight" })
	return head, hs, top
end
Plans.golem = function(ctx)
	local head, hs, top = biped(ctx, { legH = 1.4, torso = Vector3.new(3.6, 2.8, 2.4), arm = Vector3.new(1.2, 3, 1.2), head = Vector3.new(2, 1.6, 1.8) })
	for i = 1, 3 do
		Build.neon(Vector3.new(0.3, 0.3, 0.1), ctx.c3, CFrame.new((i - 2) * 0.9, 2 + i * 0.5, -1.25), ctx.m, { name = "Rune" })
	end
	return head, hs, top
end
Plans.imp = function(ctx)
	local head, hs, top = biped(ctx, { legH = 1.2, torso = Vector3.new(2, 1.8, 1.4), arm = Vector3.new(0.6, 1.4, 0.6), head = Vector3.new(2.6, 2.2, 2.2), eye = 1.2 })
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.35, 0.9, 0.35), ctx.c2, head * CFrame.new(sx * 0.8, hs.Y / 2 + 0.4, 0) * CFrame.Angles(0, 0, math.rad(-20 * sx)), "Horn", { studs = false })
	end
	wings(ctx, CFrame.new(0, 2.6, 0.8), 1.8, ctx.c2)
	return head, hs, top
end
Plans.plant = function(ctx)
	box(ctx, Vector3.new(2.6, 1.6, 2.6), Color3.fromHex("C9703A"), CFrame.new(0, 0.8, 0), "Pot", { studs = "topsides" })
	box(ctx, Vector3.new(0.6, 1.6, 0.6), Color3.fromHex("3E9A3A"), CFrame.new(0, 2.4, 0), "Stem", { studs = false })
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(1.4, 0.3, 0.8), Color3.fromHex("5BD15B"), CFrame.new(sx * 0.9, 2.3, 0) * CFrame.Angles(0, 0, math.rad(20 * sx)), "Leaf")
	end
	local hs = Vector3.new(2.8, 2.4, 2.4)
	local head = CFrame.new(0, 4.3, 0)
	box(ctx, hs, ctx.c1, head, "Bloom", { studs = "topsides" })
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + math.pi / 4
		box(ctx, Vector3.new(1.2, 1.2, 0.5), ctx.c2, head * CFrame.new(math.cos(a) * 1.6, math.sin(a) * 1.6, 0.4), "Petal")
	end
	face(ctx, head, hs)
	return head, hs, head * CFrame.new(0, hs.Y / 2, 0)
end

----------------------------------------------------------------------------------------
-- features
----------------------------------------------------------------------------------------
local Features = {}
Features.horns = function(ctx, head, hs)
	for _, sx in { -1, 1 } do
		box(ctx, Vector3.new(0.4, 1.2, 0.4), ctx.c3, head * CFrame.new(sx * hs.X * 0.3, hs.Y / 2 + 0.5, 0.2) * CFrame.Angles(0, 0, math.rad(-15 * sx)), "Horn", { studs = false })
	end
end
Features.antlers = function(ctx, head, hs)
	for _, sx in { -1, 1 } do
		local base = head * CFrame.new(sx * hs.X * 0.3, hs.Y / 2 + 0.6, 0.2)
		box(ctx, Vector3.new(0.3, 1.4, 0.3), Color3.fromHex("8B5A3C"), base, "Antler", { studs = false })
		box(ctx, Vector3.new(0.9, 0.3, 0.3), Color3.fromHex("8B5A3C"), base * CFrame.new(sx * 0.4, 0.4, 0), "Antler", { studs = false })
	end
end
Features.crown = function(ctx, head, hs)
	local cf = head * CFrame.new(0, hs.Y / 2 + 0.3, 0)
	box(ctx, Vector3.new(hs.X * 0.6, 0.5, hs.Z * 0.6), GOLD, cf, "Crown", { material = Enum.Material.Metal })
	for k = -1, 1 do
		box(ctx, Vector3.new(0.3, 0.5, 0.3), GOLD, cf * CFrame.new(k * hs.X * 0.22, 0.45, -hs.Z * 0.28), "CrownSpike", { material = Enum.Material.Metal, studs = false })
	end
end
Features.halo = function(ctx, head, hs)
	Build.ring(hs.X * 0.38, 0.25, 0.2, Color3.fromHex("FFF27A"), head * CFrame.new(0, hs.Y / 2 + 1.2, 0), ctx.m, { name = "Halo", neon = true, segments = 12 })
end
Features.spikes = function(ctx, _head, _hs, top)
	for k = -1, 1 do
		box(ctx, Vector3.new(0.5, 0.8, 0.5), ctx.c3, top * CFrame.new(0, 0.35, k * 1.1) * CFrame.Angles(0, math.rad(45), 0), "Spike", { studs = false })
	end
end
Features.wings = function(ctx, _head, _hs, top)
	wings(ctx, top * CFrame.new(0, 0.3, 0.5), 2.4, ctx.c2)
end
Features.tail = function(ctx, _head, _hs, top)
	box(ctx, Vector3.new(0.6, 0.6, 2), ctx.c2, top * CFrame.new(0, -0.6, 2.4) * CFrame.Angles(math.rad(30), 0, 0), "ExtraTail")
end
Features.shell = function(ctx, _head, _hs, top)
	box(ctx, Vector3.new(2.6, 0.9, 2.6), ctx.c2, top * CFrame.new(0, 0.45, 0.4), "BackShell", { studs = "topsides" })
end
Features.mane = function(ctx, head, hs)
	box(ctx, Vector3.new(hs.X * 1.25, hs.Y * 1.1, hs.Z * 0.5), ctx.c2, head * CFrame.new(0, 0, hs.Z * 0.45), "Mane")
end
Features.glowingEyes = function() end -- handled by the face

----------------------------------------------------------------------------------------
-- variants
----------------------------------------------------------------------------------------
local function applyVariant(m: Model, variant: any)
	if variant.gold or variant.diamond then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Root" and d.Name ~= "Eye" and d.Name ~= "Shine" then
				if variant.diamond then
					d.Color = DIAMOND:Lerp(d.Color, 0.1)
					d.Material = Enum.Material.Glass
					d.Transparency = math.max(d.Transparency, 0.25)
					d.Reflectance = 0.2
				else
					d.Color = GOLD:Lerp(d.Color, 0.12)
					d.Material = Enum.Material.Metal
					d.Reflectance = 0.1
				end
			end
		end
		local body = m.PrimaryPart
		if body then
			Build.particles(body, { name = "VariantSparkles", color = variant.diamond and DIAMOND or GOLD, rate = 6, size = 0.4 })
		end
	end
	if variant.giant then
		m:ScaleTo(m:GetScale() * 2)
	end
	m:SetAttribute("Giant", variant.giant == true)
	m:SetAttribute("Gold", variant.gold == true)
	m:SetAttribute("Diamond", variant.diamond == true)
end

function PetModels.make(pet: any, variant: any?): Model
	variant = variant or {}
	local m, root = Build.model(pet.name, Vector3.new(2, 2, 2))
	root.CFrame = CFrame.new(0, 2, 0)
	local pal = pet.palette or { "C0C0C0", "808080", "FFFFFF" }
	local hasGlow = table.find(pet.features or {}, "glowingEyes") ~= nil
	local ctx: Ctx = { m = m, c1 = Color3.fromHex(pal[1]), c2 = Color3.fromHex(pal[2]), c3 = Color3.fromHex(pal[3]), glow = hasGlow }
	local plan = Plans[pet.archetype] or Plans.quadruped
	local head, hs, top = plan(ctx)
	for _, f in pet.features or {} do
		local fn = Features[f]
		if fn and not (f == "wings" and (pet.archetype == "dragon" or pet.archetype == "bat" or pet.archetype == "phoenix" or pet.archetype == "imp")) then
			fn(ctx, head, hs, top)
		end
	end
	-- pets are cosmetic: no collision
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.Anchored = true
		end
	end
	local k = SCALE[pet.archetype] or 1
	if k ~= 1 then
		m:ScaleTo(k)
	end
	applyVariant(m, variant)
	m:SetAttribute("PetId", pet.id)
	m:SetAttribute("Archetype", pet.archetype)
	local _ = Palette
	return m
end

return PetModels

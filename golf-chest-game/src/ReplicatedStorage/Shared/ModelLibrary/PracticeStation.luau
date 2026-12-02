-- GolfPracticeStation (prompt 4, section 1.5): the neon pink/black goal station in the middle
-- of the plaza. About 36 wide x 30 deep x 24 high. The player stands on the mat at the front
-- (+Z) and hits PracticeChests from the tee toward the goal at the back (-Z).
--
-- Layout front to back (round-hub photo): pink/white checker Mat, black lane strip,
-- black pedestal with the red tee and the practice chest, then the goal with net and bullseye,
-- with the black neon fence along both sides.

local RunService = game:GetService("RunService")

local Build = require(script.Parent.Build)
local Golf = require(script.Parent.Golf)
local Palette = require(script.Parent.Parent.Palette)

local Station = {}

-- Level looks (prompt 4: applyLevel). Breakpoints are tunable here.
Station.LevelLooks = {
	{ minLevel = 0, tier = 1, name = "Neon", strip = Palette.NeonMagenta, sparkles = false, flags = false, goldTrim = false, rainbow = false, beams = false },
	{ minLevel = 10, tier = 2, name = "Sparkle", strip = Palette.NeonMagenta, sparkles = true, flags = true, goldTrim = false, rainbow = false, beams = false },
	{ minLevel = 25, tier = 3, name = "Gold", strip = Palette.Gold, sparkles = true, flags = true, goldTrim = true, rainbow = false, beams = false },
	{ minLevel = 50, tier = 4, name = "Rainbow", strip = Palette.NeonMagenta, sparkles = true, flags = true, goldTrim = true, rainbow = true, beams = true },
}

function Station.lookForLevel(level: number)
	local best = Station.LevelLooks[1]
	for _, look in Station.LevelLooks do
		if level >= look.minLevel then
			best = look
		end
	end
	return best
end

local MAT_Z = 10 -- mat centre (front)
local PEDESTAL_Z = 3
local GOAL_Z = -9
local PILLAR_X = 12
local PILLAR_H = 22

local function strip(p: BasePart)
	p:SetAttribute("NeonStrip", true)
	return p
end

function Station.GolfPracticeStation(cf: CFrame, options: any?)
	options = options or {}
	local m, root = Build.model("GolfPracticeStation", Vector3.new(36, 1, 30))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local black = Palette.NearBlack
	local neon = Palette.NeonMagenta

	------------------------------------------------------------------ Mat + lane strip
	local mat = Instance.new("Model")
	mat.Name = "Mat"
	Build.checker(Vector3.new(12, 0.4, 8), Palette.White, Palette.MatPink, 2, CFrame.new(0, 0.2, MAT_Z), mat, { name = "Tiles" })
	-- glowing pink border
	Build.neon(Vector3.new(12.6, 0.2, 0.3), Palette.MatPink, CFrame.new(0, 0.3, MAT_Z - 4.15), mat)
	Build.neon(Vector3.new(12.6, 0.2, 0.3), Palette.MatPink, CFrame.new(0, 0.3, MAT_Z + 4.15), mat)
	Build.neon(Vector3.new(0.3, 0.2, 8.6), Palette.MatPink, CFrame.new(-6.15, 0.3, MAT_Z), mat)
	Build.neon(Vector3.new(0.3, 0.2, 8.6), Palette.MatPink, CFrame.new(6.15, 0.3, MAT_Z), mat)
	mat.Parent = m

	local laneLen = (MAT_Z - 4) - (GOAL_Z + 1)
	local laneZ = (MAT_Z - 4 + GOAL_Z + 1) / 2
	Build.brick(Vector3.new(6, 0.3, laneLen), black, CFrame.new(0, 0.15, laneZ), m, { name = "LaneStrip" })
	for _, x in { -3.1, 3.1 } do
		for i = 0, 1 do
			local z = MAT_Z - 5.5 - i * (laneLen - 2)
			Build.neon(Vector3.new(0.3, 0.2, 0.8), neon, CFrame.new(x, 0.35, z), m, { name = "EdgeLight" })
		end
	end

	------------------------------------------------------------------ TeeSpot
	local teeSpot = Instance.new("Model")
	teeSpot.Name = "TeeSpot"
	Build.brick(Vector3.new(5, 1.2, 5), black, CFrame.new(0, 0.6, PEDESTAL_Z), teeSpot, { name = "Pedestal", studs = "top" })
	Build.ring(2.4, 0.35, 0.15, neon, CFrame.new(0, 1.25, PEDESTAL_Z), teeSpot, { name = "PedestalRing", neon = true, segments = 16 })
	local tee = Golf.Tee(CFrame.new(0, 1.2, PEDESTAL_Z), { height = 1.6 })
	tee.Parent = teeSpot
	local teeTop = 1.2 + (tee:GetAttribute("TopY") or 1.6)
	local chest = Golf.PracticeChest(CFrame.new(0, teeTop, PEDESTAL_Z))
	chest.Name = "TeeChest"
	chest.Parent = teeSpot
	-- the player stands on the mat; stepping on this pad starts the practice
	local pad = Build.invisible("PromptPart", Vector3.new(6, 1, 5), CFrame.new(0, 0.9, MAT_Z), teeSpot)
	pad.CanTouch = true
	Build.ring(2.6, 0.4, 0.12, neon, CFrame.new(0, 0.46, MAT_Z), teeSpot, { name = "StandRing", neon = true, segments = 20 })
	Build.prompt(pad, "Practice", "Practice", m)
	local addr = Instance.new("Attachment")
	addr.Name = "AddressPoint" -- where the character stands, facing the goal
	addr.CFrame = CFrame.new(-1.6, 0.5, -1.5) * CFrame.Angles(0, math.rad(90), 0)
	addr.Parent = pad
	teeSpot.Parent = m

	------------------------------------------------------------------ Goal
	local goal = Instance.new("Model")
	goal.Name = "Goal"
	for _, side in { -1, 1 } do
		local x = side * PILLAR_X
		Build.brick(Vector3.new(6, 1.5, 6), black, CFrame.new(x, 0.75, GOAL_Z), goal, { name = "PillarBase", studs = "topsides" })
		Build.brick(Vector3.new(5, 1, 5), black, CFrame.new(x, 2, GOAL_Z), goal, { name = "PillarBase", studs = "topsides" })
		Build.brick(Vector3.new(4, PILLAR_H, 4), black, CFrame.new(x, 2.5 + PILLAR_H / 2, GOAL_Z), goal, { name = "Pillar", studs = "all" })
		-- inner strip (full height, 1 wide) and thinner outer strip
		strip(Build.neon(Vector3.new(0.3, PILLAR_H - 2, 1), neon, CFrame.new(x - side * 2.1, 2.5 + PILLAR_H / 2, GOAL_Z), goal, { name = "InnerStrip" }))
		strip(Build.neon(Vector3.new(0.3, PILLAR_H - 4, 0.5), neon, CFrame.new(x + side * 2.1, 2.5 + PILLAR_H / 2, GOAL_Z), goal, { name = "OuterStrip" }))
		-- front strip too, so the pillars glow toward the player as in the photo
		strip(Build.neon(Vector3.new(1.2, PILLAR_H - 3, 0.3), neon, CFrame.new(x, 2.5 + PILLAR_H / 2, GOAL_Z + 2.1), goal, { name = "FrontStrip" }))
		local beamPart = Build.neon(Vector3.new(1.5, 40, 1.5), Palette.White, CFrame.new(x, 2.5 + PILLAR_H + 3 + 20, GOAL_Z), goal, { name = "LightBeam", transparency = 1 })
		beamPart:SetAttribute("LevelFx", "beams")
	end
	local barY = 2.5 + PILLAR_H + 1.5
	Build.brick(Vector3.new(28, 3, 3), black, CFrame.new(0, barY, GOAL_Z), goal, { name = "Crossbar", studs = "all" })
	strip(Build.neon(Vector3.new(24, 0.3, 1), neon, CFrame.new(0, barY - 1.6, GOAL_Z), goal, { name = "BarStrip" }))
	strip(Build.neon(Vector3.new(24, 0.6, 0.3), neon, CFrame.new(0, barY, GOAL_Z + 1.6), goal, { name = "BarFrontStrip" }))
	goal.Parent = m

	------------------------------------------------------------------ Net (tilted back 10 deg)
	local net = Instance.new("Model")
	net.Name = "Net"
	local netW, netH = 2 * PILLAR_X - 4.2, PILLAR_H - 1.5
	local netCenter = CFrame.new(0, 2.8 + netH / 2, GOAL_Z - 0.5) * CFrame.Angles(math.rad(-10), 0, 0)
	Build.part(Vector3.new(netW, netH, 0.2), Color3.new(0, 0, 0), netCenter * CFrame.new(0, 0, 0.2), net, { name = "Backing", transparency = 0.55, decor = true, castShadow = false })
	local cell = 1.5
	local nx = math.floor(netW / cell)
	local ny = math.floor(netH / cell)
	for i = 0, nx do
		local x = -netW / 2 + i * (netW / nx)
		strip(Build.neon(Vector3.new(0.15, netH, 0.15), neon, netCenter * CFrame.new(x, 0, 0), net, { name = "GridV" }))
	end
	for j = 0, ny do
		local y = -netH / 2 + j * (netH / ny)
		strip(Build.neon(Vector3.new(netW, 0.15, 0.15), neon, netCenter * CFrame.new(0, y, 0), net, { name = "GridH" }))
	end
	local hit = Build.invisible("Hitbox", Vector3.new(netW, netH, 2), netCenter, net)
	hit.CanTouch = true
	hit.CanQuery = true
	-- frame trim that turns gold on higher levels
	for _, side in { -1, 1 } do
		local t = Build.part(Vector3.new(0.4, netH, 0.4), black, netCenter * CFrame.new(side * netW / 2, 0, 0.1), net, { name = "NetFrame", decor = true })
		t:SetAttribute("GoldTrim", true)
	end
	net.Parent = m

	------------------------------------------------------------------ Bullseye (centred, upper half: the photo wins)
	local bull = Instance.new("Model")
	bull.Name = "Bullseye"
	local bcf = netCenter * CFrame.new(0, 3.5, 0.35)
	local rings = { { 6, Palette.BullseyeRed }, { 4.6, Palette.White }, { 3.2, Palette.BullseyeRed }, { 1.8, Palette.White }, { 0.8, Palette.BullseyeRed } }
	for i, r in rings do
		-- discs facing the player: cylinder axis along Z
		Build.part(Vector3.new(0.2, r[1], r[1]), r[2], bcf * CFrame.new(0, 0, 0.06 * i) * CFrame.Angles(0, math.rad(90), 0), bull, { name = "Ring" .. i, shape = "Cylinder", decor = true })
	end
	Build.ring(3.3, 0.3, 0.3, Palette.White, bcf * CFrame.Angles(math.rad(90), 0, 0), bull, { name = "GlowRing", neon = true, segments = 20 })
	local perfect = Build.invisible("PerfectZone", Vector3.new(6, 6, 2), bcf, bull)
	perfect.CanTouch = true
	perfect.CanQuery = true
	bull.Parent = m

	------------------------------------------------------------------ NeonFence along both sides + front corners
	local fence = Instance.new("Model")
	fence.Name = "NeonFence"
	local function fenceRun(x0: number, z0: number, x1: number, z1: number)
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local mid = CFrame.new((x0 + x1) / 2, 0, (z0 + z1) / 2) * CFrame.Angles(0, math.atan2(x1 - x0, z1 - z0), 0)
		local n = math.max(2, math.floor(len / 2.2))
		for i = 0, n do
			local z = -len / 2 + i * (len / n)
			local isPost = (i == 0 or i == n or i % 4 == 0)
			local h = isPost and 2.4 or 2
			Build.brick(Vector3.new(isPost and 0.8 or 0.35, h, isPost and 0.8 or 0.35), black, mid * CFrame.new(0, h / 2, z), fence, { name = isPost and "Post" or "Bar" })
		end
		Build.brick(Vector3.new(0.5, 0.3, len), black, mid * CFrame.new(0, 0.6, 0), fence, { name = "Rail" })
		strip(Build.neon(Vector3.new(0.5, 0.3, len), neon, mid * CFrame.new(0, 2.15, 0), fence, { name = "TopRail" }))
	end
	fenceRun(-10, 14, -10, GOAL_Z + 3.5) -- left side
	fenceRun(10, 14, 10, GOAL_Z + 3.5) -- right side
	fenceRun(-10, 14, -4, 14) -- front left
	fenceRun(10, 14, 4, 14) -- front right
	-- crystal spikes beside the goal
	local crystals = { { -16, -13, 4, Palette.NeonMagenta }, { -17.5, -11, 2.5, Color3.fromHex("#9B5CFF") }, { -15, -15.5, 3, Palette.IceCyan }, { 16, -13, 5, Palette.IceCyan }, { 17.5, -11, 3, Palette.NeonMagenta }, { 15, -15.5, 2, Color3.fromHex("#9B5CFF") } }
	for i, cr in crystals do
		local h = cr[3]
		Build.neon(Vector3.new(1, h, 1), cr[4], CFrame.new(cr[1], h / 2, cr[2]) * CFrame.Angles(math.rad((i % 2 == 0) and 8 or -8), math.rad(i * 25), math.rad((i % 3) * 6)), fence, { name = "Crystal", transparency = 0.15 })
	end
	fence.Parent = m

	------------------------------------------------------------------ ClubRack and ChestStack (outside the fence, at the front)
	local rack = Instance.new("Model")
	rack.Name = "ClubRack"
	local rcf = CFrame.new(14.5, 0, 10)
	Build.brick(Vector3.new(2, 5, 6), black, rcf * CFrame.new(0, 2.5, 0), rack, { name = "Frame", studs = "top" })
	Build.neon(Vector3.new(2.1, 0.25, 6.1), neon, rcf * CFrame.new(0, 5, 0), rack, { name = "Edge" })
	Build.neon(Vector3.new(2.1, 5, 0.25), neon, rcf * CFrame.new(0, 2.5, -3), rack, { name = "Edge" })
	Build.neon(Vector3.new(2.1, 5, 0.25), neon, rcf * CFrame.new(0, 2.5, 3), rack, { name = "Edge" })
	for i, z in { -1.8, 0, 1.8 } do
		local club = Golf.GolfClub(rcf * CFrame.new(-1.3, 6.4, z) * CFrame.Angles(0, 0, math.rad(-12)), { level = (i - 1) * 25, lite = true })
		club.Parent = rack
	end
	Build.cylinder(1.2, 0.4, black, rcf * CFrame.new(-1.6, 0.2, -2.3), rack, { name = "BallHolder" })
	Golf.GolfBall(rcf * CFrame.new(-1.6, 0.4, -2.3)).Parent = rack
	rack.Parent = m

	local stack = Instance.new("Model")
	stack.Name = "ChestStack"
	local scf = CFrame.new(-14.5, 0, 10)
	Build.brick(Vector3.new(4.4, 0.5, 3.4), black, scf * CFrame.new(0, 0.25, 0), stack, { name = "Pallet" })
	Build.neon(Vector3.new(4.5, 0.15, 3.5), neon, scf * CFrame.new(0, 0.55, 0), stack, { name = "PalletEdge" })
	local chestH = 4.6 * 0.45
	local spots = { { -1, 0.5 + 0, -0.8 }, { 1, 0.5, -0.8 }, { -1, 0.5, 0.8 }, { 1, 0.5, 0.8 }, { 0, 0.5 + chestH, -0.8 }, { 0, 0.5 + chestH, 0.8 } }
	for i, sp in spots do
		local pc = Golf.PracticeChest(scf * CFrame.new(sp[1], sp[2], sp[3]) * CFrame.Angles(0, math.rad((i * 37) % 20 - 10), 0), { lite = true })
		pc.Parent = stack
	end
	stack.Parent = m

	------------------------------------------------------------------ LevelBillboard
	local board = Build.invisible("LevelBoard", Vector3.new(1, 1, 1), CFrame.new(0, barY + 5, GOAL_Z), m)
	Build.billboard(board, {
		{ name = "Level", text = "LEVEL 0", color = neon, size = 0.55 },
		{ name = "Power", text = "+1 POWER / hit", color = Palette.White, size = 0.45 },
	}, { name = "LevelBillboard", width = 16, height = 5, background = Color3.fromRGB(10, 6, 16), backgroundTransparency = 0.15, border = neon })

	m:SetAttribute("PracticeLevel", 0)
	Station.applyLevel(m, options.level or 0)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

-- Updates the billboard text (level and +power per hit).
function Station.setBillboard(model: Model, level: number, powerPerHit: number)
	local board = model:FindFirstChild("LevelBoard")
	-- lihfolk-ignore: findfirstchild-chain (guarded by `board and`, checked below)
	local gui = board and board:FindFirstChild("LevelBillboard")
	if not gui then
		return
	end
	for _, l in gui:GetDescendants() do
		if l:IsA("TextLabel") then
			if l.Name == "Level" then
				l.Text = "LEVEL " .. tostring(level)
			elseif l.Name == "Power" then
				l.Text = "+" .. tostring(powerPerHit) .. " POWER / hit"
			end
		end
	end
end

-- applyLevel: higher levels get a visibly better station (prompt 4 level looks).
function Station.applyLevel(model: Model, level: number)
	local look = Station.lookForLevel(level)
	model:SetAttribute("PracticeLevel", level)
	model:SetAttribute("StationTier", look.tier)
	local token = (model:GetAttribute("LevelToken") or 0) + 1
	model:SetAttribute("LevelToken", token)

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d:GetAttribute("NeonStrip") then
				d.Color = look.strip
			end
			if d:GetAttribute("GoldTrim") then
				d.Color = look.goldTrim and Palette.Gold or Palette.NearBlack
				d.Material = look.goldTrim and Enum.Material.Metal or Enum.Material.Plastic
			end
			if d:GetAttribute("LevelFx") == "beams" then
				d.Transparency = look.beams and 0.6 or 1
			end
		end
	end

	-- level effects folder is rebuilt on every change
	local old = model:FindFirstChild("LevelFx")
	if old then
		old:Destroy()
	end
	local fx = Instance.new("Folder")
	fx.Name = "LevelFx"
	fx.Parent = model
	local base = (model.PrimaryPart :: BasePart).CFrame * CFrame.new(0, -0.5, 0)
	if look.sparkles then
		for _, side in { -1, 1 } do
			local anchor = Build.invisible("SparkleAnchor", Vector3.new(4, PILLAR_H, 4), base * CFrame.new(side * PILLAR_X, 2.5 + PILLAR_H / 2, GOAL_Z), fx)
			Build.particles(anchor, { name = "Sparkles", color = Color3.new(1, 1, 1), rate = 6, size = 0.5 })
		end
	end
	if look.flags then
		-- small red flags on the front fence posts
		for _, x in { -10, 10, -4, 4 } do
			local pole = Build.part(Vector3.new(0.2, 2.2, 0.2), Palette.White, base * CFrame.new(x, 3.4, 14), fx, { name = "FlagPole", decor = true })
			Build.part(Vector3.new(1.4, 0.9, 0.08), Palette.BullseyeRed, pole.CFrame * CFrame.new(0.75, 0.6, 0), fx, { name = "Flag", decor = true })
		end
	end
	-- golden club on the tee display
	local rack = model:FindFirstChild("ClubRack")
	if rack then
		for _, d in rack:GetChildren() do
			if d.Name == "GolfClub" then
				local skin = Golf.clubSkin(level)
				local head = d:FindFirstChild("Head") :: BasePart?
				if head then
					head.Color = skin.head
				end
			end
		end
	end
	-- rainbow cycling neon strips (runs only in a live game)
	if look.rainbow and RunService:IsRunning() then
		task.spawn(function()
			local strips = {}
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d:GetAttribute("NeonStrip") then
					table.insert(strips, d)
				end
			end
			while model.Parent and model:GetAttribute("LevelToken") == token do
				local t = os.clock()
				for i, p in strips do
					p.Color = Color3.fromHSV((t * 0.15 + i * 0.01) % 1, 0.85, 1)
				end
				task.wait(0.1)
			end
		end)
	end
	Station.setBillboard(model, level, model:GetAttribute("PowerPerHit") or (1 + math.floor(level ^ 1.15)))
end

return Station

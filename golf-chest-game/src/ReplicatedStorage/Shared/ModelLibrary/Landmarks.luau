-- Hub landmarks (prompt 4, section 4): EventFreezeCapsule, QuestNpcDesk, LeaderboardWall,
-- AdventCalendarHouse, DailyRewardStation, FreePetGiftBox, PlotSign and small decoration.

local RunService = game:GetService("RunService")

local Build = require(script.Parent.Build)
local Characters = require(script.Parent.Characters)
local Palette = require(script.Parent.Parent.Palette)

local Landmarks = {}

----------------------------------------------------------------------------------------
-- Shared gift-box builder: body, two ribbon bands crossing over the top, a bow.
----------------------------------------------------------------------------------------
local function bow(parent: Instance, top: CFrame, size: number, color: Color3)
	-- two loops (rings standing up, tilted outward), a knot and two tails
	for _, side in { -1, 1 } do
		-- blocky loop: a rectangle frame of four bars, tilted outward
		local loopCf = top * CFrame.new(side * size * 0.42, size * 0.32, 0) * CFrame.Angles(0, 0, math.rad(-30 * side))
		local lw, lh, t, d = size * 0.62, size * 0.5, size * 0.16, size * 0.26
		for _, bar in {
			{ Vector3.new(lw, t, d), CFrame.new(0, lh / 2 - t / 2, 0) },
			{ Vector3.new(lw, t, d), CFrame.new(0, -lh / 2 + t / 2, 0) },
			{ Vector3.new(t, lh - 2 * t, d * 0.96), CFrame.new(-lw / 2 + t / 2, 0, 0) },
			{ Vector3.new(t, lh - 2 * t, d * 0.96), CFrame.new(lw / 2 - t / 2, 0, 0) },
		} do
			Build.part(bar[1], color, loopCf * bar[2], parent, { name = "BowLoop", decor = true })
		end
		Build.part(Vector3.new(size * 0.18, size * 0.5, size * 0.1), color, top * CFrame.new(side * size * 0.2, -size * 0.05, -size * 0.15) * CFrame.Angles(0, 0, math.rad(25 * side)), parent, { name = "BowTail", decor = true })
	end
	Build.brick(Vector3.new(size * 0.3, size * 0.3, size * 0.3), color:Lerp(Color3.new(0, 0, 0), 0.1), top * CFrame.new(0, size * 0.12, 0), parent, { name = "BowKnot", decor = true })
end

local function giftBox(parent: Instance, cf: CFrame, size: Vector3, body: Color3, ribbon: Color3, opts: any?)
	opts = opts or {}
	local bw = opts.ribbonWidth or math.min(size.X, size.Z) * 0.18
	local b = Build.brick(size, body, cf, parent, { name = opts.bodyName or "GiftBody", studs = "all", decor = opts.decor })
	Build.part(Vector3.new(bw, size.Y + 0.06, size.Z + 0.08), ribbon, cf, parent, { name = "Ribbon", decor = true })
	Build.part(Vector3.new(size.X + 0.08, size.Y + 0.06, bw), ribbon, cf, parent, { name = "Ribbon", decor = true })
	if opts.bow ~= false then
		bow(parent, cf * CFrame.new(0, size.Y / 2, 0), opts.bowSize or math.min(size.X, size.Z) * 0.55, ribbon)
	end
	return b
end
Landmarks.giftBox = giftBox

----------------------------------------------------------------------------------------
-- EventFreezeCapsule: upright glass cylinder 14 x 16 on a glowing cyan ice pad.
----------------------------------------------------------------------------------------
function Landmarks.EventFreezeCapsule(cf: CFrame, options: any?)
	local m, root = Build.model("EventFreezeCapsule", Vector3.new(18, 1, 18))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local glassColor = Color3.fromHex("#DDF3FF")
	-- ice pad (radius 9, 0.4 thick, Neon) with shards
	local pad = Build.cylinder(18, 0.4, Palette.IceCyan, CFrame.new(0, 0.2, 0), m, { name = "IcePad", material = Enum.Material.Neon, transparency = 0.25, castShadow = false })
	pad:SetAttribute("Pulse", true)
	local rng = Build.rng(11)
	for i = 1, 10 do
		local a = (i / 10) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(7.2, 8.6)
		local h = rng:NextNumber(1.5, 3.5)
		Build.part(Vector3.new(0.9, h, 0.9), Color3.fromHex("#BFF4FF"), CFrame.new(math.cos(a) * r, 0.4 + h / 2 - 0.3, math.sin(a) * r) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), a, rng:NextNumber(-0.4, 0.4)), m, { name = "IceShard", material = Enum.Material.Ice, transparency = 0.15, decor = true })
	end
	-- navy bands (1.5 high) at top and bottom with a ring of white studs
	local y0 = 0.4
	for _, by in { y0 + 0.75, y0 + 12.25 } do
		Build.cylinder(14.6, 1.5, Palette.Navy, CFrame.new(0, by, 0), m, { name = "Band" })
		Build.ring(7.35, 0.45, 0.45, Palette.White, CFrame.new(0, by, 0), m, { name = "BandStuds", segments = 24, gap = 0.55 })
	end
	-- glass body between the bands
	Build.cylinder(13.6, 10, glassColor, CFrame.new(0, y0 + 6.5, 0), m, { name = "Glass", material = Enum.Material.Glass, transparency = 0.35 })
	Build.cylinder(11, 9.6, Color3.fromHex("#9FE3FF"), CFrame.new(0, y0 + 6.5, 0), m, { name = "Frost", transparency = 0.7, decor = true, castShadow = false })
	-- domed, studded lid with a small pipe on top
	Build.cylinder(13.6, 1.4, Palette.White, CFrame.new(0, y0 + 13.7, 0), m, { name = "Dome1", studs = "all" })
	Build.cylinder(10.5, 1.1, Palette.White, CFrame.new(0, y0 + 14.95, 0), m, { name = "Dome2", studs = "all" })
	Build.cylinder(6.5, 0.9, Palette.White, CFrame.new(0, y0 + 15.95, 0), m, { name = "Dome3", studs = "all" })
	Build.cylinder(1.4, 1.6, Palette.MetalGrey, CFrame.new(0, y0 + 17.2, 0), m, { name = "Pipe", material = Enum.Material.Metal })
	Build.ball(1.6, Color3.fromHex("#BFE6FF"), CFrame.new(0, y0 + 18.1, 0), m, { name = "PipeCap", material = Enum.Material.Glass, transparency = 0.2 })
	-- snowflake emblem (disc radius 3.5, white snowflake on blue) on the front (-Z)
	local ecf = CFrame.new(0, y0 + 6.8, -6.95)
	Build.part(Vector3.new(0.3, 7.6, 7.6), Palette.White, ecf * CFrame.Angles(0, math.rad(90), 0), m, { name = "EmblemRim", shape = "Cylinder" })
	Build.part(Vector3.new(0.3, 7, 7), Palette.StallBlue, ecf * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, math.rad(90), 0), m, { name = "Emblem", shape = "Cylinder" })
	for k = 0, 2 do
		local arm = ecf * CFrame.new(0, 0, -0.32) * CFrame.Angles(0, 0, math.rad(k * 60))
		Build.part(Vector3.new(0.45, 5, 0.1), Palette.White, arm, m, { name = "Flake", decor = true })
		for _, sy in { -1, 1 } do
			for _, sx in { -1, 1 } do
				Build.part(Vector3.new(0.3, 1.1, 0.1), Palette.White, arm * CFrame.new(sx * 0.35, sy * 1.6, 0) * CFrame.Angles(0, 0, math.rad(40 * sx * sy)), m, { name = "FlakeTick", decor = true })
			end
		end
	end
	-- particles: light snow and steam
	local snowAnchor = Build.invisible("SnowAnchor", Vector3.new(20, 1, 20), CFrame.new(0, 22, 0), m)
	Build.particles(snowAnchor, { name = "Snow", rate = 10, speedMin = 1, speedMax = 2, lifeMin = 6, lifeMax = 9, size = 0.35, spread = 25, acceleration = Vector3.new(0, -0.6, 0), lightEmission = 0.3 })
	Build.particles(pad, { name = "Steam", rate = 5, color = Color3.fromHex("#E6FBFF"), size = 1.6, lifeMin = 1.5, lifeMax = 2.5, speedMin = 0.5, speedMax = 1.2, spread = 20, transparency = 0.6, lightEmission = 0.2, texture = "rbxasset://textures/particles/smoke_main.dds" })
	-- label
	local anchor = Build.invisible("LabelAnchor", Vector3.new(1, 1, 1), CFrame.new(0, 22, 0), m)
	Build.billboard(anchor, {
		{ name = "Title", text = "EVENT", color = Color3.fromHex("#8FD3FF"), size = 0.6, stroke = Palette.Navy },
		{ name = "Timer", text = "FREEZE ENDS IN 2:09", color = Palette.White, size = 0.4 },
	}, { name = "EventLabel", width = 16, height = 5 })
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

----------------------------------------------------------------------------------------
-- QuestNpcDesk: a blue desk with a boombox and the quest NPC behind it; a bobbing "!".
----------------------------------------------------------------------------------------
function Landmarks.QuestNpcDesk(cf: CFrame, options: any?)
	local m, root = Build.model("QuestNpcDesk", Vector3.new(6, 1, 3))
	root.CFrame = CFrame.new(0, 0.5, 0)
	Build.brick(Vector3.new(6, 3, 3), Palette.StallBlue, CFrame.new(0, 1.5, 0), m, { name = "Desk", studs = "all" })
	Build.brick(Vector3.new(6.4, 0.4, 3.4), Palette.Navy, CFrame.new(0, 3.2, 0), m, { name = "DeskTop" })
	-- boombox
	local bcf = CFrame.new(1.5, 3.4, 0)
	Build.brick(Vector3.new(2.4, 1.3, 0.9), Palette.MetalGrey, bcf * CFrame.new(0, 0.65, 0), m, { name = "Boombox" })
	for _, x in { -0.65, 0.65 } do
		Build.part(Vector3.new(0.1, 0.9, 0.9), Palette.Black, bcf * CFrame.new(x, 0.65, -0.47) * CFrame.Angles(0, math.rad(90), 0), m, { name = "Speaker", shape = "Cylinder", decor = true })
	end
	Build.part(Vector3.new(1.8, 0.15, 0.15), Palette.Black, bcf * CFrame.new(0, 1.45, 0), m, { name = "Handle", decor = true })
	-- NPC sits behind the desk, facing -Z
	local npc = Characters.QuestNpc(CFrame.new(0, 0.6, 2.2), { seated = true })
	npc.Parent = m
	local stool = Build.brick(Vector3.new(2.2, 2, 2), Palette.Navy, CFrame.new(0, 1, 2.6), m, { name = "Stool" })
	local _ = stool
	-- yellow "!" above his head
	local bang = Build.invisible("QuestMarker", Vector3.new(1, 1, 1), CFrame.new(0, 9.5, 2.2), m)
	Build.billboard(bang, { { name = "Mark", text = "!", color = Color3.fromHex("#FFD83D"), stroke = Color3.fromHex("#5A3A00"), strokeThickness = 4 } }, { name = "QuestMark", width = 3, height = 4 })
	bang:SetAttribute("Bob", 0.5)
	local pad = Build.invisible("PromptPart", Vector3.new(6, 4, 3), CFrame.new(0, 2, -2.5), m)
	Build.prompt(pad, "OpenEvent", "Quests", m)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

----------------------------------------------------------------------------------------
-- LeaderboardWall: three tall black panels with colored headers and 10 rows each.
----------------------------------------------------------------------------------------
Landmarks.Leaderboards = {
	{ id = "MostAnimals", title = "MOST ANIMALS", color = Palette.BoardOrange },
	{ id = "TopMoney", title = "TOP MONEY", color = Palette.BoardGreen },
	{ id = "LuckiestCatch", title = "LUCKIEST CATCH", color = Palette.BoardPurple },
}

local function boardRows(panel: BasePart, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Rows"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 4)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = gui
	for i = 1, 10 do
		local row = Instance.new("Frame")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0.085, 0)
		row.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(34, 36, 46) or Color3.fromRGB(26, 28, 36)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = row
		local function cell(name: string, text: string, x: number, w: number, align: Enum.TextXAlignment, c: Color3)
			local l = Instance.new("TextLabel")
			l.Name = name
			l.BackgroundTransparency = 1
			l.Position = UDim2.fromScale(x, 0.1)
			l.Size = UDim2.fromScale(w, 0.8)
			l.Text = text
			l.TextColor3 = c
			l.TextScaled = true
			l.TextXAlignment = align
			l.Font = Enum.Font.FredokaOne
			l.Parent = row
		end
		cell("Rank", "#" .. i, 0.02, 0.14, Enum.TextXAlignment.Left, color)
		cell("PlayerName", "Player" .. i, 0.17, 0.5, Enum.TextXAlignment.Left, Color3.new(1, 1, 1))
		cell("Value", "0", 0.68, 0.3, Enum.TextXAlignment.Right, Color3.fromRGB(200, 200, 210))
		row.Parent = gui
	end
	gui.Parent = panel
	return gui
end

function Landmarks.LeaderboardWall(cf: CFrame, options: any?)
	local m, root = Build.model("LeaderboardWall", Vector3.new(22, 1, 2))
	root.CFrame = CFrame.new(0, 0.5, 0)
	for i, info in Landmarks.Leaderboards do
		local x = (i - 2) * 7.5
		local tilt = CFrame.new(x, 3, 0) * CFrame.Angles(math.rad(8), 0, 0) -- tilted back 8 degrees (top moves +Z)
		for _, px in { -2, 2 } do
			Build.brick(Vector3.new(0.8, 3, 0.8), Palette.Black, CFrame.new(x + px, 1.5, 0.3), m, { name = "Post" })
		end
		local panel = Build.part(Vector3.new(6, 14, 0.6), Palette.Black, tilt * CFrame.new(0, 7, 0), m, { name = "Panel_" .. info.id })
		-- bevel frame
		Build.part(Vector3.new(6.4, 14.4, 0.4), Color3.fromRGB(40, 42, 52), tilt * CFrame.new(0, 7, 0.2), m, { name = "Bevel" })
		local header = Build.brick(Vector3.new(6.4, 1.8, 0.5), info.color, tilt * CFrame.new(0, 14.6, -0.2), m, { name = "Header", studs = "top" })
		Build.surfaceText(header, Enum.NormalId.Front, info.title, Palette.White, { name = "Title" })
		boardRows(panel, info.color)
		panel:SetAttribute("Leaderboard", info.id)
	end
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

----------------------------------------------------------------------------------------
-- AdventCalendarHouse: a gift-box house 12 x 12 x 10, snowy wavy top, gold ribbons, big bow.
----------------------------------------------------------------------------------------
function Landmarks.AdventCalendarHouse(cf: CFrame, options: any?)
	local m, root = Build.model("AdventCalendarHouse", Vector3.new(12, 1, 12))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local H = 10
	giftBox(m, CFrame.new(0, H / 2, 0), Vector3.new(12, H, 12), Palette.AdventRed, Palette.Gold, { bow = false, ribbonWidth = 2.2, bodyName = "Body" })
	-- snowy wavy studded layer on top, dripping down the sides
	Build.brick(Vector3.new(12.6, 1.2, 12.6), Palette.Snow, CFrame.new(0, H + 0.5, 0), m, { name = "SnowTop", studs = "top" })
	local rng = Build.rng(5)
	for side = 0, 3 do
		local rot = CFrame.Angles(0, side * math.pi / 2, 0)
		local x = -5.4
		while x < 5.6 do
			local w = rng:NextNumber(1.4, 2.4)
			local drop = rng:NextNumber(0.6, 2.0)
			Build.brick(Vector3.new(w, drop, 0.6), Palette.Snow, rot * CFrame.new(x + w / 2, H - drop / 2 + 0.1, -6.15), m, { name = "SnowDrip", studs = false, decor = true })
			x += w
		end
	end
	-- ribbons continue over the snow, then the big gold bow on the roof
	Build.part(Vector3.new(2.2, 0.2, 12.7), Palette.Gold, CFrame.new(0, H + 1.15, 0), m, { name = "Ribbon", decor = true })
	Build.part(Vector3.new(12.7, 0.2, 2.2), Palette.Gold, CFrame.new(0, H + 1.15, 0), m, { name = "Ribbon", decor = true })
	bow(m, CFrame.new(0, H + 1.2, 0), 6, Palette.Gold)
	-- small snow drifts around the base
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2 + 0.3
		local r = 7 + rng:NextNumber(-0.3, 0.8)
		local s = rng:NextNumber(1.6, 3)
		local drift = CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, a, 0)
		Build.brick(Vector3.new(s * 1.4, s * 0.35, s), Palette.Snow, drift * CFrame.new(0, s * 0.175, 0), m, { name = "SnowDrift", decor = true })
		Build.brick(Vector3.new(s * 0.8, s * 0.3, s * 0.6), Palette.Snow, drift * CFrame.new(0, s * 0.5, 0), m, { name = "SnowDrift", decor = true })
	end
	-- a door on the front (-Z) so it reads as a house
	Build.brick(Vector3.new(3, 5, 0.4), Palette.WoodDark, CFrame.new(-3.4, 2.5, -6.1), m, { name = "Door", studs = "front" })
	Build.ball(0.35, Palette.Gold, CFrame.new(-2.3, 2.5, -6.35), m, { name = "Knob", decor = true })
	local anchor = Build.invisible("LabelAnchor", Vector3.new(1, 1, 1), CFrame.new(0, H + 9, 0), m)
	Build.billboard(anchor, {
		{ name = "Title", text = "ADVENT CALENDAR", color = Color3.fromHex("#8FD3FF"), size = 0.55, stroke = Palette.Navy },
		{ name = "Timer", text = "OPENS IN 2d 6h 27m", color = Palette.White, size = 0.45 },
	}, { name = "AdventLabel", width = 16, height = 4 })
	local pad = Build.invisible("PromptPart", Vector3.new(8, 6, 3), CFrame.new(0, 3, -7.5), m)
	Build.prompt(pad, "OpenAdvent", "Advent", m)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

----------------------------------------------------------------------------------------
-- DailyRewardStation: stepped tan pedestal, floating rotating gift, calendar board, beam.
----------------------------------------------------------------------------------------
function Landmarks.DailyRewardStation(cf: CFrame, options: any?)
	options = options or {}
	local m, root = Build.model("DailyRewardStation", Vector3.new(6, 1, 6))
	root.CFrame = CFrame.new(0, 0.5, 0)
	Build.brick(Vector3.new(6, 1, 6), Palette.TanBrick, CFrame.new(0, 0.5, 0), m, { name = "Step1", studs = "topsides" })
	Build.brick(Vector3.new(4.6, 1, 4.6), Palette.TanBrick:Lerp(Color3.new(1, 1, 1), 0.12), CFrame.new(0, 1.5, 0), m, { name = "Step2", studs = "topsides" })
	for _, z in { -3.05, 3.05 } do
		Build.part(Vector3.new(6.1, 0.25, 0.15), Palette.Gold, CFrame.new(0, 1.0, z), m, { name = "GoldTrim", material = Enum.Material.Metal })
	end
	for _, x in { -3.05, 3.05 } do
		Build.part(Vector3.new(0.15, 0.25, 6.1), Palette.Gold, CFrame.new(x, 1.0, 0), m, { name = "GoldTrim", material = Enum.Material.Metal })
	end
	-- floating gift (spins and bobs on the client)
	local gift = Instance.new("Model")
	gift.Name = "FloatingGift"
	giftBox(gift, CFrame.new(0, 5, 0), Vector3.new(4, 4, 4), Palette.StallRed, Palette.Gold, { decor = true })
	gift:SetAttribute("Spin", 25)
	gift:SetAttribute("Bob", 0.4)
	Build.ring(3.4, 0.25, 0.1, Palette.Gold, CFrame.new(0, 2.6, 0), gift, { name = "SparkleRing", neon = true, segments = 20, gap = 0.5 })
	gift.Parent = m
	local giftBody = gift:FindFirstChild("GiftBody")
	if giftBody then
		Build.particles(giftBody, { name = "Sparkles", color = Palette.Gold, rate = 6, size = 0.4 })
	end
	-- light beam, shown only while a reward is ready
	local beam = Build.cylinder(0.9, 40, Palette.Gold, CFrame.new(0, 7 + 20, 0), m, { name = "ReadyBeam", material = Enum.Material.Neon, decor = true, transparency = 1, castShadow = false })
	beam:SetAttribute("ShowWhenReady", true)
	-- calendar board behind (8 x 5 x 0.6) with 7 windows
	for _, x in { -3.2, 3.2 } do
		Build.brick(Vector3.new(0.6, 6, 0.6), Palette.WoodDark, CFrame.new(x, 3, 4.2), m, { name = "BoardPost" })
	end
	local board = Build.brick(Vector3.new(8, 5, 0.6), Palette.WoodBrown, CFrame.new(0, 6.5, 4.2), m, { name = "CalendarBoard", studs = "top" })
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Calendar"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromScale(0.12, 0.6)
	grid.CellPadding = UDim2.fromScale(0.015, 0)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = sg
	local ticked = options.ticked or 0
	for d = 1, 7 do
		local w = Instance.new("TextLabel")
		w.Name = "Day" .. d
		w.LayoutOrder = d
		w.Text = tostring(d)
		w.TextScaled = true
		w.Font = Enum.Font.FredokaOne
		w.TextColor3 = Color3.new(1, 1, 1)
		w.BackgroundColor3 = d <= ticked and Palette.BoardGreen or Color3.fromRGB(60, 40, 30)
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0.2, 0)
		cc.Parent = w
		w.Parent = sg
	end
	sg.Parent = board
	local anchor = Build.invisible("LabelAnchor", Vector3.new(1, 1, 1), CFrame.new(0, 11, 0), m)
	Build.billboard(anchor, { { name = "Title", text = "DAILY REWARD", color = Palette.Gold, stroke = Color3.fromHex("#5A3A00") } }, { name = "DailyLabel", width = 12, height = 2.5 })
	local pad = Build.invisible("PromptPart", Vector3.new(6, 4, 3), CFrame.new(0, 2, -4.5), m)
	Build.prompt(pad, "OpenDaily", "Daily Reward", m)
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

----------------------------------------------------------------------------------------
-- FreePetGiftBox: gold-and-white gift 5 x 5 x 5 with a hinged lid, for the free-pet animation.
----------------------------------------------------------------------------------------
function Landmarks.FreePetGiftBox(cf: CFrame, options: any?)
	local m, root = Build.model("FreePetGiftBox", Vector3.new(5, 5, 5))
	root.CFrame = CFrame.new(0, 2.5, 0)
	local gold, white = Palette.Gold, Palette.White
	local body = Build.brick(Vector3.new(5, 4, 5), gold, CFrame.new(0, 2, 0), m, { name = "Body", studs = "sides", material = Enum.Material.Plastic })
	local _ = body
	for _, p in { Vector3.new(1, 4.06, 5.08), Vector3.new(5.08, 4.06, 1) } do
		local r = Build.part(p, white, CFrame.new(0, 2, 0), m, { name = "Ribbon", decor = true })
		r:SetAttribute("Section", "Ribbon")
	end
	-- lid (1 stud, slightly wider) with ribbon and bow, hinged at the back
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	Build.brick(Vector3.new(5.4, 1, 5.4), gold, CFrame.new(0, 4.5, 0), lid, { name = "LidBody", studs = "top" })
	Build.part(Vector3.new(1, 1.06, 5.48), white, CFrame.new(0, 4.5, 0), lid, { name = "Ribbon", decor = true })
	Build.part(Vector3.new(5.48, 1.06, 1), white, CFrame.new(0, 4.5, 0), lid, { name = "Ribbon", decor = true })
	bow(lid, CFrame.new(0, 5, 0), 2.8, white)
	lid.Parent = m
	Build.light(root, Palette.Gold, 10, 1)
	m:PivotTo(cf * CFrame.new(0, 2.5, 0))
	return m
end

local function animate(duration: number, step: (number) -> ())
	if not RunService:IsRunning() then
		step(1)
		return
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		step(a)
		if a >= 1 then
			conn:Disconnect()
		end
	end)
end

-- dropGift: the box falls from 120 studs above the position with a light beam (1.2 s).
function Landmarks.dropGift(box: Model, position: Vector3, onLanded: (() -> ())?)
	local target = CFrame.new(position + Vector3.new(0, 2.5, 0))
	local beam = Build.cylinder(2, 120, Palette.Gold, CFrame.new(position + Vector3.new(0, 60, 0)), box, { name = "DropBeam", material = Enum.Material.Neon, decor = true, transparency = 0.5, castShadow = false })
	animate(1.2, function(a)
		local fall = a * a -- accelerate like gravity
		box:PivotTo(target * CFrame.new(0, 120 * (1 - fall), 0) * CFrame.Angles(0, (1 - a) * math.pi * 2, 0))
		beam.CFrame = CFrame.new(position + Vector3.new(0, 60, 0))
		if a >= 1 then
			beam:Destroy()
			if onLanded then
				onLanded()
			end
		end
	end)
end

-- openGift: the ribbon unties (shrinks away), the lid pops up and flips back.
function Landmarks.openGift(box: Model)
	-- lihfolk-ignore: findfirstchild-chain (every use below is guarded by `if lid`)
	local lid = box:FindFirstChild("Lid") :: Model?
	local ribbons = {}
	for _, p in box:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("Section") == "Ribbon" then
			table.insert(ribbons, { part = p, size = p.Size })
		end
	end
	local lidStart = lid and lid:GetPivot()
	local hinge = (box.PrimaryPart :: BasePart).CFrame * CFrame.new(0, 2.5, 2.7)
	local lidRel = lidStart and hinge:ToObjectSpace(lidStart)
	animate(0.6, function(a)
		for _, r in ribbons do
			r.part.Size = r.size * Vector3.new(1, 1 - a, 1)
			r.part.Transparency = a
		end
		if lid and lidRel then
			local pop = math.sin(math.min(1, a * 1.4) * math.pi / 2)
			lid:PivotTo(hinge * CFrame.new(0, pop * 3, 0) * CFrame.Angles(math.rad(120) * pop, 0, 0) * lidRel)
		end
	end)
end

----------------------------------------------------------------------------------------
-- Small decoration
----------------------------------------------------------------------------------------
function Landmarks.PlotSign(cf: CFrame, options: any?)
	options = options or {}
	local m, root = Build.model("PlotSign", Vector3.new(6, 1, 1))
	root.CFrame = CFrame.new(0, 0.5, 0)
	for _, x in { -2.2, 2.2 } do
		Build.brick(Vector3.new(0.6, 4.5, 0.6), Palette.WoodDark, CFrame.new(x, 2.25, 0), m, { name = "Post" })
	end
	local board = Build.brick(Vector3.new(6, 2.2, 0.4), Palette.WoodBrown, CFrame.new(0, 4.2, 0), m, { name = "Board", studs = "top" })
	Build.surfaceText(board, Enum.NormalId.Front, options.text or "PLOT", Palette.White, { name = "Text" })
	Build.surfaceText(board, Enum.NormalId.Back, options.text or "PLOT", Palette.White, { name = "TextBack" })
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

function Landmarks.BlueCrate(cf: CFrame, options: any?)
	local m, root = Build.model("BlueCrate", Vector3.new(3, 3, 3))
	root.CFrame = CFrame.new(0, 1.5, 0)
	local blue = Palette.StallBlue
	Build.brick(Vector3.new(3, 3, 3), blue, CFrame.new(0, 1.5, 0), m, { name = "Box", studs = "all" })
	-- darker frame edges
	for _, y in { 0.2, 2.8 } do
		Build.part(Vector3.new(3.1, 0.4, 3.1), Palette.Navy, CFrame.new(0, y, 0), m, { name = "Frame" })
	end
	for _, x in { -1.35, 1.35 } do
		for _, z in { -1.35, 1.35 } do
			Build.part(Vector3.new(0.4, 3.05, 0.4), Palette.Navy, CFrame.new(x, 1.5, z), m, { name = "Frame" })
		end
	end
	m:PivotTo(cf * CFrame.new(0, 1.5, 0))
	return m
end

function Landmarks.Bench(cf: CFrame, options: any?)
	local m, root = Build.model("Bench", Vector3.new(6, 1, 2))
	root.CFrame = CFrame.new(0, 0.5, 0)
	for _, x in { -2.3, 2.3 } do
		Build.brick(Vector3.new(0.8, 1.6, 1.8), Palette.WoodDark, CFrame.new(x, 0.8, 0), m, { name = "Leg" })
	end
	Build.brick(Vector3.new(6, 0.5, 2), Palette.StallBlue, CFrame.new(0, 1.85, 0), m, { name = "Seat" })
	Build.brick(Vector3.new(6, 1.6, 0.4), Palette.StallBlue, CFrame.new(0, 2.9, 0.85), m, { name = "Back" })
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

function Landmarks.BrickStack(cf: CFrame, options: any?)
	local m, root = Build.model("BrickStack", Vector3.new(4, 1, 2))
	root.CFrame = CFrame.new(0, 0.5, 0)
	local rows = { { -1, 0 }, { 1, 0 }, { 0, 1 } }
	for i, r in rows do
		Build.brick(Vector3.new(2, 1.2, 2), Palette.TanBrick:Lerp(Color3.new(0, 0, 0), (i % 2) * 0.08), CFrame.new(r[1], 0.6 + r[2] * 1.2, 0), m, { name = "Brick", studs = "topsides" })
	end
	m:PivotTo(cf * CFrame.new(0, 0.5, 0))
	return m
end

return Landmarks

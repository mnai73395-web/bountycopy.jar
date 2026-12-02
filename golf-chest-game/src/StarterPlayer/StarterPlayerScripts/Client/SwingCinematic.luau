-- SwingCinematic (prompt 2, sections 1-8): the client cutscene for a swing. The server decides
-- everything (RequestSwing -> SwingResult); this module only plays the result. Every phase is
-- its own function; skipping jumps to the reveal and never changes the result; cleanup restores
-- camera, HUD, controls, lighting and removes every effect, also on death or leaving.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ML = require(Shared.ModelLibrary)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Catalog = require(Shared.PetCatalog)
local MapConfig = require(Shared.Config.MapConfig)
local P = require(Shared.Config.ProgressionConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Icons = require(Shared.Config.IconConfig)
local Cfg = require(Shared.Config.SwingConfig)
local Store = require(script.Parent.Store)
local Windows = require(script.Parent.Windows)
local Inventory = require(script.Parent.Inventory)
local GameSounds = require(script.Parent.GameSounds)

local K = UI.kit
local C = UI.COLOR
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local Swing = {}
Swing.playing = false
Swing.finished = Instance.new("BindableEvent")

----------------------------------------------------------------------------------------
-- small helpers
----------------------------------------------------------------------------------------
local run = {} :: any -- state of the current run (skip flag, created objects, connections)

local function ease(x: number): number
	return 1 - (1 - x) ^ 3
end
local function easeOutBack(x: number): number
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

-- waits `t` seconds unless the run is skipped (returns true if skipped)
local function wait(t: number): boolean
	local t0 = os.clock()
	while os.clock() - t0 < t do
		if run.skip or run.cancel then
			return true
		end
		RunService.RenderStepped:Wait()
	end
	return run.skip or run.cancel
end

-- runs fn(alpha) every frame for t seconds (returns true if skipped)
local function animate(t: number, fn: (number) -> ()): boolean
	local t0 = os.clock()
	while true do
		if run.skip or run.cancel then
			return true
		end
		local a = math.clamp((os.clock() - t0) / t, 0, 1)
		fn(a)
		if a >= 1 then
			return false
		end
		RunService.RenderStepped:Wait()
	end
end

local function own(inst: Instance)
	table.insert(run.objects, inst)
	return inst
end

local function part(size: Vector3, color: Color3, cf: CFrame, opts: any?)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = opts.material or Enum.Material.Neon
	p.Transparency = opts.transparency or 0
	if opts.shape then
		p.Shape = opts.shape
	end
	p.Parent = workspace
	return own(p) :: Part
end

local function shake(power: number, t: number)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < t and not run.cancel do
			local k = power * (1 - (os.clock() - t0) / t)
			run.shake = CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0)
			RunService.RenderStepped:Wait()
		end
		run.shake = CFrame.new()
	end)
end

local function setCam(cf: CFrame, fov: number?)
	camera.CFrame = cf * (run.shake or CFrame.new())
	if fov then
		camera.FieldOfView = fov
	end
end

-- expanding flat ring on the ground (shockwave, dust, rarity rings)
local function ringFx(at: CFrame, color: Color3, fromR: number, toR: number, t: number, thick: number?)
	local model = Instance.new("Model")
	model.Name = "RingFx"
	own(model)
	local ring = ML.Build.ring(1, thick or 0.4, 0.15, color, CFrame.new(), model, { neon = true, segments = 24 })
	local _ = ring
	model.Parent = workspace
	task.spawn(function()
		local t0 = os.clock()
		while model.Parent and os.clock() - t0 < t do
			local a = (os.clock() - t0) / t
			model:PivotTo(at)
			model:ScaleTo(math.max(0.05, fromR + (toR - fromR) * ease(a)))
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = a
				end
			end
			RunService.RenderStepped:Wait()
		end
		model:Destroy()
	end)
end

-- small pieces flying out and fading (sparks, splinters, coins)
local function burst(at: Vector3, n: number, color: Color3, speed: number, size: number, opts: any?)
	opts = opts or {}
	for _ = 1, n do
		local dir = Vector3.new(math.random() - 0.5, math.random() * (opts.up or 0.8), math.random() - 0.5).Unit
		local p = part(Vector3.one * size * (0.6 + math.random() * 0.8), color, CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), { material = opts.material or Enum.Material.Neon })
		if opts.outline then
			local h = Instance.new("SelectionBox")
			h.Adornee = p
			h.Color3 = Color3.new(1, 1, 1)
			h.LineThickness = 0.03
			h.Parent = p
		end
		local goal = at + dir * speed * (0.5 + math.random())
		TweenService:Create(p, TweenInfo.new(opts.life or 1, Enum.EasingStyle.Quad), { CFrame = CFrame.new(goal - Vector3.new(0, opts.fall or 1, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Transparency = 1 }):Play()
		task.delay(opts.life or 1, function()
			p:Destroy()
		end)
	end
end

----------------------------------------------------------------------------------------
-- screen layer: fade, letterbox, odds pill, meter, Luck badge, texts
----------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "SwingCinematic"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 45
gui.Enabled = false
gui.Parent = pg

local fade = K.new("Frame", { Name = "Fade", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 50 }, gui)
local flash = K.new("Frame", { Name = "Flash", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 49 }, gui)
local barTop = K.new("Frame", { Name = "BarTop", BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, Cfg.letterbox, 0), Position = UDim2.fromScale(0, -Cfg.letterbox), ZIndex = 40 }, gui)
local barBottom = K.new("Frame", { Name = "BarBottom", BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.new(1, 0, Cfg.letterbox, 0), Position = UDim2.fromScale(0, 1), ZIndex = 40 }, gui)
-- vignette: four soft dark edges
local vignette = {}
for i, spec in { { UDim2.new(1, 0, 0.35, 0), UDim2.new(0, 0, 0, 0), 90 }, { UDim2.new(1, 0, 0.35, 0), UDim2.new(0, 0, 0.65, 0), -90 }, { UDim2.new(0.3, 0, 1, 0), UDim2.new(0, 0, 0, 0), 0 }, { UDim2.new(0.3, 0, 1, 0), UDim2.new(0.7, 0, 0, 0), 180 } } do
	local f = K.new("Frame", { Name = "Vignette" .. i, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, Size = spec[1], Position = spec[2], ZIndex = 2, Visible = false }, gui)
	K.new("UIGradient", { Rotation = spec[3], Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, f)
	vignette[i] = f
end
local function setVignette(on: boolean, color: Color3?)
	for _, f in vignette do
		f.Visible = on
		f.BackgroundColor3 = color or Color3.new(0, 0, 0)
	end
end

-- odds pill (top centre, frosted, tinted by the world)
local pill = K.new("Frame", { Name = "OddsPill", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.fromOffset(420, 150), BackgroundTransparency = 1, ZIndex = 20, Visible = false }, gui)
local pillScale = K.new("UIScale", { Name = "Fit" }, pill)
local popHolder = K.new("Frame", { Name = "PopHolder", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, pill)
local pillPop = K.new("UIScale", { Name = "Pop" }, popHolder)
local glass = K.rect(popHolder, "Glass", 0, 0, 420, 108, 54, 20, Color3.fromHex("BFE8D0"))
glass.BackgroundTransparency = 0.35
K.ink(glass, 4, Color3.new(1, 1, 1))
local oddsText = K.text(glass, "Odds", "1 in 1", 210, 44, 50, 22)
K.text(glass, "Label", "ODDS", 210, 88, 20, 22)
local strip = K.rect(popHolder, "Strip", 90, 108, 240, 36, 10, 20, MapConfig.Worlds[1].pill)
local worldText = K.text(strip, "World", "SAVANNA", 120, 17, 20, 22)

-- meter (left edge), value, TAP TO SWING!, PERFECT!
local meter = K.new("Frame", { Name = "Meter", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 40, 0.5, 0), Size = UDim2.fromOffset(90, 460), Visible = false, ZIndex = 20 }, gui)
local tube = K.rect(meter, "Tube", 0, 0, 90, 460, 45, 20, Color3.fromRGB(40, 40, 50))
K.ink(tube, 6)
local colors = K.new("Frame", { Name = "Colors", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(66, 436), ZIndex = 21 }, tube)
K.round(colors, 33)
K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("2BE000")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("FFE600")), ColorSequenceKeypoint.new(0.75, Color3.fromHex("FF8A00")), ColorSequenceKeypoint.new(1, Color3.fromHex("FF1F2A")) }) }, colors)
for i = 1, 7 do
	K.rect(tube, "Tick" .. i, 20, 12 + i * 54, 50, 3, 1, 22, Color3.fromRGB(30, 30, 40)).BackgroundTransparency = 0.5
end
local capGlow = K.rect(tube, "TopCap", 12, 12, 66, 60, 30, 23, C.lime[1])
capGlow.BackgroundTransparency = 1
local marker = K.rect(meter, "Marker", -14, 220, 118, 14, 7, 24, Color3.new(1, 1, 1))
K.ink(marker, 3)
local valueText = K.text(meter, "Value", "+0", 128, 220, 40, 24, Color3.new(1, 1, 1), "left")
local powerWord = K.text(meter, "PowerWord", "POWER", 128, 252, 20, 24, Color3.new(1, 1, 1), "left")
local tapText = K.text(gui, "Tap", "TAP TO SWING!", 0, 0, 44, 24)
tapText.AnchorPoint = Vector2.new(0.5, 0.5)
tapText.Position = UDim2.fromScale(0.5, 0.82)
local bigText = K.text(gui, "Big", "", 0, 0, 72, 30, C.lime[1])
bigText.AnchorPoint = Vector2.new(0.5, 0.5)
bigText.Position = UDim2.fromScale(0.5, 0.3)
local skipText = K.text(gui, "Skip", "tap to skip", 0, 0, 20, 30, Color3.fromRGB(200, 200, 200))
skipText.AnchorPoint = Vector2.new(0.5, 1)
skipText.Position = UDim2.new(0.5, 0, 1, -14)

-- Luck Hit badge (top right): a button; the text comes from the real multiplier
local luckBadge = K.button(gui, "LuckHit", 0, 0, 230, 116, 22, C.purple, 25, {})
luckBadge.AnchorPoint = Vector2.new(1, 0)
luckBadge.Position = UDim2.new(1, -30, 0, 30)
K.sticker(luckBadge, "Icon", Icons.get("luck"), 50, 52, 74, 26)
K.text(luckBadge, "Mult", ProductConfig.LuckHit.luckMultiplier .. "x", 156, 36, 42, 26, C.lime[1])
K.text(luckBadge, "Word", "LUCK", 156, 78, 26, 26)
local luckPrice = K.text(luckBadge, "Price", K.ROBUX .. " " .. ProductConfig.LuckHit.priceFallback, 115, 112, 18, 27)
local armedText = K.text(luckBadge, "Armed", "", 115, -14, 22, 27, C.gold[1])
Inventory.wire(luckBadge, function()
	Remotes.event("BuyProduct"):FireServer("LuckHit")
end)
task.spawn(function()
	local id = ProductConfig.LuckHit.productId
	if id ~= 0 then
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(id, Enum.InfoType.Product)
		end)
		if ok and info and info.PriceInRobux then
			luckPrice.Text = K.ROBUX .. " " .. info.PriceInRobux
		end
	end
end)

local function setLabel(l: TextLabel, t: string)
	l.Text = t
	local d = l.Parent and l.Parent:FindFirstChild(l.Name .. "Drop")
	if d and d:IsA("TextLabel") then
		d.Text = t
	end
end

local function popText(text: string, color: Color3, hold: number)
	setLabel(bigText, text)
	bigText.TextColor3 = color
	bigText.Visible = true
	local s = bigText:FindFirstChildOfClass("UIScale") or K.new("UIScale", {}, bigText)
	s.Scale = 0.7
	TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(hold, function()
		if bigText.Text == text then
			bigText.Visible = false
			local d = gui:FindFirstChild("BigDrop")
			if d then
				d.Visible = false
			end
		end
	end)
	local d = gui:FindFirstChild("BigDrop")
	if d then
		d.Visible = true
	end
end

local function setWorld(i: number)
	local w = MapConfig.world(i)
	if run.world == i then
		return
	end
	run.world = i
	setLabel(worldText, string.upper(w.name) .. " " .. w.icon)
	TweenService:Create(strip, TweenInfo.new(0.2), { BackgroundColor3 = w.pill }):Play()
	TweenService:Create(glass, TweenInfo.new(0.2), { BackgroundColor3 = w.pill:Lerp(Color3.new(1, 1, 1), 0.6) }):Play()
end

local tier = 0
local function setOdds(n: number, flashIt: boolean?)
	setLabel(oddsText, Format.odds(n))
	GameSounds.play("CounterTick")
	pillPop.Scale = 1.08
	TweenService:Create(pillPop, TweenInfo.new(0.05), { Scale = 1 }):Play()
	if flashIt then
		tier += 1
		GameSounds.tier(tier)
		local col = Cfg.tierColors[math.min(tier, #Cfg.tierColors)]
		if tier > #Cfg.tierColors then
			col = Color3.fromHSV((os.clock() * 0.5) % 1, 0.8, 1)
		end
		oddsText.TextColor3 = col
		glass.BackgroundTransparency = 0.1
		TweenService:Create(glass, TweenInfo.new(0.25), { BackgroundTransparency = 0.35 }):Play()
	end
end

local function letterbox(on: boolean, t: number?)
	local info = TweenInfo.new(t or Cfg.letterboxTime)
	TweenService:Create(barTop, info, { Position = UDim2.fromScale(0, on and 0 or -Cfg.letterbox) }):Play()
	TweenService:Create(barBottom, info, { Position = UDim2.fromScale(0, on and 1 - Cfg.letterbox or 1) }):Play()
end

----------------------------------------------------------------------------------------
-- world lookups
----------------------------------------------------------------------------------------
local function swingSpot(): Model?
	local map = workspace:FindFirstChild("Map")
	local s = map and map:FindFirstChild("SwingSpot", true)
	return s and s:IsA("Model") and s or nil
end

local function zoneCenterZ(i: number): number
	local map = workspace:FindFirstChild("Map")
	local biomes = map and map:FindFirstChild("Biomes")
	local f = biomes and biomes:FindFirstChild(MapConfig.world(i).name)
	if f then
		local a, b = f:GetAttribute("ZoneStart"), f:GetAttribute("ZoneEnd")
		if a and b then
			return (a + b) / 2
		end
	end
	return -170 - (i - 0.5) * MapConfig.Lane.zoneLength
end

local function worldAtZ(z: number): number
	local map = workspace:FindFirstChild("Map")
	local biomes = map and map:FindFirstChild("Biomes")
	if biomes then
		for _, f in biomes:GetChildren() do
			local a, b = f:GetAttribute("ZoneStart"), f:GetAttribute("ZoneEnd")
			if a and b and z <= a and z >= b then
				return f:GetAttribute("WorldIndex") or 1
			end
		end
	end
	return 1
end

local function rarestOdds(world: number): number
	local best = 1
	for _, p in Catalog.byWorld(world) do
		best = math.max(best, p.baseOdds)
	end
	return best
end

----------------------------------------------------------------------------------------
-- HUD, controls, character
----------------------------------------------------------------------------------------
local HUD_GUIS = { "GameHud", "InventoryBar", "FolkHud", "PracticeBar" }
local function hud(on: boolean, keepPower: boolean?)
	for _, name in HUD_GUIS do
		local g = pg:FindFirstChild(name)
		if g and g:IsA("ScreenGui") then
			if on then
				if g:GetAttribute("CutsceneWasEnabled") ~= nil then
					g.Enabled = g:GetAttribute("CutsceneWasEnabled")
					g:SetAttribute("CutsceneWasEnabled", nil)
				end
			else
				if g:GetAttribute("CutsceneWasEnabled") == nil then
					g:SetAttribute("CutsceneWasEnabled", g.Enabled)
				end
				g.Enabled = keepPower and name == "GameHud" or false
			end
		end
	end
end

local function controls(on: boolean)
	pcall(function()
		local pm = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript)
		local c = pm:GetControls()
		if on then
			c:Enable()
		else
			c:Disable()
		end
	end)
end

local function hrp(): BasePart?
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return r and r:IsA("BasePart") and r or nil
end

----------------------------------------------------------------------------------------
-- cleanup (always)
----------------------------------------------------------------------------------------
local function cleanup()
	run.cancel = true
	GameSounds.heartbeat(false)
	GameSounds.duck(false)
	for _, c in run.conns or {} do
		c:Disconnect()
	end
	for _, o in run.objects or {} do
		if o.Parent then
			o:Destroy()
		end
	end
	if run.hiddenChest then
		run.hiddenChest.Parent = run.hiddenChestParent
	end
	local cc = Lighting:FindFirstChild("CutsceneCC")
	if cc then
		cc:Destroy()
	end
	local root = hrp()
	if root then
		root.Anchored = false
	end
	if player.Character then
		ML.detachClub(player.Character)
	end
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		camera.CameraSubject = hum
	end
	gui.Enabled = false
	meter.Visible = false
	pill.Visible = false
	setVignette(false)
	letterbox(false, 0)
	fade.BackgroundTransparency = 1
	flash.BackgroundTransparency = 1
	hud(true)
	controls(true)
	Swing.playing = false
end

----------------------------------------------------------------------------------------
-- phases
----------------------------------------------------------------------------------------
local function phaseAim(): (number?, number?)
	local spot = swingSpot()
	local tee = spot and spot:FindFirstChild("Tee")
	local teeChest = spot and spot:FindFirstChild("TeeChest")
	local root = hrp()
	if not spot or not tee or not teeChest or not root then
		return nil
	end
	local v = Store.view
	run.teeCf = (teeChest :: Model):GetPivot()
	-- black fade, then the behind-the-shoulder view
	fade.BackgroundTransparency = 0
	local teePos = run.teeCf.Position
	root.Anchored = true
	root.CFrame = CFrame.lookAt(teePos + Vector3.new(-3, 3, 1.5), teePos + Vector3.new(-3, 3, -40))
	ML.attachClub(player.Character, v and v.practiceLevel or 0)
	camera.CameraType = Enum.CameraType.Scriptable
	local camCf = CFrame.lookAt(teePos + Vector3.new(-1.5, 5.5, 9), teePos + Vector3.new(0, 3, -60))
	setCam(camCf, Cfg.aimFov)
	TweenService:Create(fade, TweenInfo.new(Cfg.fadeIn), { BackgroundTransparency = 1 }):Play()
	-- Luck badge state
	local charges = v and v.luckCharges or 0
	setLabel(armedText, charges > 0 and ("ARMED x" .. charges) or "")
	luckBadge.Visible = true
	-- odds preview
	local world = P.landingWorld((v and v.swingPower or 0) * (v and v.sliderFraction or 1))
	pill.Visible = Cfg.showOddsPreview
	tier = 0
	oddsText.TextColor3 = Color3.new(1, 1, 1)
	run.world = nil
	setWorld(world)
	setLabel(oddsText, Format.odds(rarestOdds(world)))
	meter.Visible = true
	tapText.Visible = true
	-- the marker ping-pongs; tutorial step 3 runs at half speed
	local speed = (v and v.tutorial and not v.tutorial.done and v.tutorial.step == 3) and 0.5 or 1
	local t0 = os.clock()
	local value = 0
	local tapped = false
	local conn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			tapped = true
		end
	end)
	table.insert(run.conns, conn)
	while not tapped and not run.cancel do
		local t = ((os.clock() - t0) * speed / Cfg.meterTravel) % 2
		local f = t < 1 and t or 2 - t
		value = math.floor(f * 20 + 0.5)
		marker.Position = UDim2.fromOffset(-14, 446 - f * 432 - 7)
		valueText.Position = UDim2.fromOffset(128, 446 - f * 432 - 8)
		powerWord.Position = UDim2.fromOffset(128, 446 - f * 432 + 24)
		setLabel(valueText, "+" .. value)
		-- tiny idle sway
		setCam(camCf * CFrame.new(math.sin(os.clock() * 1.5) * 0.05, 0, 0))
		RunService.RenderStepped:Wait()
	end
	conn:Disconnect()
	if run.cancel then
		return nil
	end
	tapText.Visible = false
	luckBadge.Visible = false
	if value >= Cfg.perfectFrom then
		GameSounds.play("PerfectSting")
		capGlow.BackgroundTransparency = 0
		popText("PERFECT!", C.lime[1], 0.8)
	end
	popText((value >= Cfg.perfectFrom and "PERFECT! " or "") .. "+" .. value .. " POWER", value >= Cfg.perfectFrom and C.lime[1] or Color3.new(1, 1, 1), 0.7)
	letterbox(true)
	Remotes.event("RequestSwing"):FireServer(v and v.sliderFraction or 1, value)
	run.camCf = camCf
	return value, world
end

local function phaseSwing()
	local char = player.Character
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	local grip = hand and hand:FindFirstChild("ClubGrip")
	local teePos = run.teeCf.Position
	-- hide the tee chest and fly our own copy
	local spot = swingSpot()
	local teeChest = spot and spot:FindFirstChild("TeeChest")
	if teeChest then
		run.hiddenChest = teeChest
		run.hiddenChestParent = teeChest.Parent
		teeChest.Parent = nil
	end
	local v = Store.view
	local chest = ML.build("GolfTreasureChest", CFrame.new(teePos - Vector3.new(0, 2.3 * 0.6, 0)), { tier = v and v.equippedChest or 1, scale = 0.6 })
	chest.Parent = workspace
	own(chest)
	run.chest = chest
	if v and v.luckCharges and v.luckCharges > 0 then
		-- Luck Hit consumed: green glow
		local h = Instance.new("Highlight")
		h.FillColor = C.lime[1]
		h.FillTransparency = 0.6
		h.OutlineColor = C.lime[1]
		h.Parent = chest
		burst(teePos + Vector3.new(0, 2, 0), 14, C.lime[1], 4, 0.3)
		GameSounds.play("LuckUsed")
	end
	-- backswing: camera arcs toward a low side view
	local start = run.camCf
	local side = CFrame.lookAt(teePos + Vector3.new(-9, 2.5, 2), teePos + Vector3.new(0, 2, -2))
	if grip and grip:IsA("Motor6D") then
		TweenService:Create(grip, TweenInfo.new(Cfg.backswing, Enum.EasingStyle.Quad), { C1 = CFrame.Angles(math.rad(-80), 0, 0) }):Play()
	end
	if animate(Cfg.backswing, function(a)
		setCam(start:Lerp(side, ease(a) * 0.6), Cfg.aimFov)
	end) then
		return
	end
	-- downswing: fast, white swoosh, camera pushes in
	GameSounds.play("GolfSwing")
	if grip and grip:IsA("Motor6D") then
		TweenService:Create(grip, TweenInfo.new(Cfg.downswing, Enum.EasingStyle.Quad), { C1 = CFrame.Angles(math.rad(60), 0, 0) }):Play()
	end
	local swoosh = part(Vector3.new(0.3, 0.15, 4), Color3.new(1, 1, 1), CFrame.new(teePos + Vector3.new(-1.5, 1.2, 0.5)) * CFrame.Angles(0, math.rad(-20), math.rad(30)), { transparency = 0.2 })
	TweenService:Create(swoosh, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	if animate(Cfg.downswing, function(a)
		setCam(start:Lerp(side, 0.6 + 0.4 * a) * CFrame.new(0, 0, -a), Cfg.aimFov)
	end) then
		return
	end
	-- impact: hit-stop, shockwave, star flash, sparks, squash, shake, dust (the crack plays at the freeze)
	GameSounds.play("GolfImpact")
	ringFx(CFrame.new(teePos + Vector3.new(0, 1, 0)) * CFrame.Angles(math.rad(90), 0, 0), Color3.new(1, 1, 1), 0.3, 4, 0.35)
	burst(teePos + Vector3.new(0, 1.5, 0), 12, Color3.fromHex("FFF27A"), 5, 0.25)
	burst(teePos, 8, Color3.fromHex("C9A46B"), 3, 0.4, { material = Enum.Material.Plastic, up = 0.4 })
	chest:ScaleTo(0.75) -- squash on impact (the model was built at scale 0.6, so 1 = its own size)
	shake(3, Cfg.shake)
	wait(Cfg.hitStop)
	chest:ScaleTo(1)
	-- the follow-through pose stays
	if grip and grip:IsA("Motor6D") then
		TweenService:Create(grip, TweenInfo.new(0.3), { C1 = CFrame.Angles(math.rad(110), 0, 0) }):Play()
	end
	local trail = part(Vector3.new(0.6, 0.6, 0.6), Color3.new(1, 1, 1), chest:GetPivot(), { transparency = 1 })
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.8, 0)
	a0.Parent = trail
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.8, 0)
	a1.Parent = trail
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.35
	tr.LightEmission = 1
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Parent = trail
	run.trail = trail
	GameSounds.play("ChestFlyWhoosh")
	TweenService:Create(camera, TweenInfo.new(0.15), { FieldOfView = Cfg.launchFov }):Play()
end

local function phaseFlight(result: any): boolean
	local chest = run.chest :: Model
	local world = result.worldIndex or 1
	local startPos = chest:GetPivot().Position
	local endZ = zoneCenterZ(world)
	local endPos = Vector3.new(0, 4, endZ)
	local flightTime = math.clamp(world * Cfg.secondsPerWorld, Cfg.minFlight, Cfg.maxFlight)
	local keys = result.counterKeyframes or { { t = 0, value = result.oddsDenominator, flash = false } }
	local counterTime = keys[#keys].t + 0.3
	local total = math.max(flightTime, counterTime)
	pill.Visible = true
	tier = 0
	oddsText.TextColor3 = Color3.new(1, 1, 1)
	setOdds(keys[1].value, keys[1].flash)
	local ki = 1
	local t0 = os.clock()
	local letterOut = false
	local spin = 0
	camera.FieldOfView = Cfg.flightFov
	while true do
		if run.skip or run.cancel then
			return true
		end
		local t = os.clock() - t0
		-- counter keyframes
		while ki < #keys and keys[ki + 1].t <= t do
			ki += 1
			setOdds(keys[ki].value, keys[ki].flash)
		end
		-- position: arc down the lane, slow glide after arriving while the counter finishes
		local a = math.clamp(t / flightTime, 0, 1)
		local pos
		if t <= flightTime then
			local e = ease(a)
			pos = startPos:Lerp(endPos, e) + Vector3.new(0, math.sin(a * math.pi) * 6, 0)
		else
			pos = endPos + Vector3.new(0, 0, -(t - flightTime) * 4)
		end
		spin += 0.25
		chest:PivotTo(CFrame.new(pos) * CFrame.Angles(spin, 0, 0))
		if run.trail then
			run.trail.CFrame = CFrame.new(pos)
		end
		setWorld(worldAtZ(pos.Z))
		local sway = math.sin(t * 2) * 0.6
		setCam(CFrame.lookAt(pos + Vector3.new(sway, 2.5, 10), pos + Vector3.new(0, 0.5, -40)) * CFrame.Angles(0, 0, math.rad(Cfg.flightRoll)), Cfg.flightFov)
		if not letterOut and t > Cfg.letterboxRetract then
			letterOut = true
			letterbox(false, 0.4)
		end
		if t >= total and ki >= #keys then
			break
		end
		RunService.RenderStepped:Wait()
	end
	setOdds(result.oddsDenominator, false)
	run.landPos = chest:GetPivot().Position
	return false
end

local function phaseLanding(): boolean
	local chest = run.chest :: Model
	local p = run.landPos
	local ground = Vector3.new(p.X, 0, p.Z)
	-- drop to a low angle, heavy bounce, dust ring, coins
	local camFrom = camera.CFrame
	local camTo = CFrame.lookAt(ground + Vector3.new(4, 2, 10), ground + Vector3.new(0, 2, 0))
	if animate(0.45, function(a)
		local e = ease(a)
		local y = (1 - e) * (p.Y - 1.4) + math.abs(math.sin(a * math.pi * 2)) * 2 * (1 - a)
		chest:PivotTo(CFrame.new(ground + Vector3.new(0, 1.4 + y, 0)))
		setCam(camFrom:Lerp(camTo, e))
	end) then
		return true
	end
	chest:PivotTo(CFrame.new(ground + Vector3.new(0, 2.3 * 0.6, 0)))
	GameSounds.play("ChestThud")
	ringFx(CFrame.new(ground + Vector3.new(0, 0.2, 0)), Color3.fromHex("C9B48A"), 1, 7, 0.6, 0.6)
	burst(ground + Vector3.new(0, 1, 0), 6, Color3.fromHex("F2C14E"), 3, 0.35, { material = Enum.Material.Metal })
	shake(2, 0.2)
	pillPop.Scale = 1.25
	TweenService:Create(pillPop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- the ground around it dims (a dark circle)
	local shadow = part(Vector3.new(0.2, 12, 12), Color3.new(0, 0, 0), CFrame.new(ground + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), { material = Enum.Material.SmoothPlastic, transparency = 0.5, shape = Enum.PartType.Cylinder })
	local _ = shadow
	run.ground = ground
	skipText.Visible = false
	task.delay(Cfg.skipAfter, function()
		if Swing.playing and not run.cancel then
			skipText.Visible = true
		end
	end)
	return wait(0.5)
end

local function phaseBlackChest(result: any): boolean
	local chest = run.chest :: Model
	local ground = run.ground
	-- silhouette: pure black, white outline
	ML.setSilhouette(chest, true)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "CutsceneCC"
	cc.Parent = Lighting
	own(cc)
	TweenService:Create(cc, TweenInfo.new(0.4), { Brightness = Cfg.dimBrightness * 0.5, Saturation = Cfg.dimSaturation }):Play()
	setVignette(true)
	-- quiet: the music ducks and a low heartbeat starts
	GameSounds.duck(true)
	GameSounds.heartbeat(true)
	if wait(Cfg.silhouette) then
		return true
	end
	-- tremble with growing amplitude
	local base = chest:GetPivot()
	if animate(Cfg.tremble, function(a)
		local k = 0.05 + a * 0.25
		chest:PivotTo(base * CFrame.new((math.random() - 0.5) * k, 0, (math.random() - 0.5) * k))
	end) then
		return true
	end
	chest:PivotTo(base)
	-- growth into a tall, narrow tower; camera tilts up and pulls back
	local giant = result.pet and result.pet.variant and result.pet.variant.giant
	local target = giant and Cfg.growHeightGiant or Cfg.growHeight
	local startH = 4.6 * 0.6
	local camFrom = camera.CFrame
	local pulse = 0
	GameSounds.play("ChestGrow")
	if animate(Cfg.growTime, function(a)
		local e = easeOutBack(a)
		local h = startH + (target - startH) * e
		ML.setHeight(chest, h, 1 + (Cfg.growWidth - 1) * math.min(1, a * 1.2))
		local camTo = CFrame.lookAt(ground + Vector3.new(0, 2, 14 + h * 0.55), ground + Vector3.new(0, h * 0.6, 0))
		setCam(camFrom:Lerp(camTo, ease(a)))
		if a > pulse then
			pulse += 0.25
			ringFx(CFrame.new(ground + Vector3.new(0, 0.2, 0)), Color3.new(1, 1, 1), 2, 10, 0.6, 0.3)
		end
	end) then
		return true
	end
	run.towerHeight = target
	return wait(Cfg.hold)
end

local function phaseOpen(result: any): boolean
	local chest = run.chest :: Model
	local ground = run.ground
	local h = run.towerHeight or Cfg.growHeight
	local v = result.pet and result.pet.variant or {}
	-- three rattle beats with light leaking from the seams
	local seam = part(Vector3.new(4.2 * Cfg.growWidth * 0.6, 0.3, 3.2 * Cfg.growWidth * 0.6), Color3.new(1, 1, 1), CFrame.new(ground + Vector3.new(0, h - 1.6 * 0.6 * Cfg.growWidth, 0)), { transparency = 1 })
	local base = chest:GetPivot()
	for beat = 1, Cfg.rattleBeats do
		seam.Transparency = 0
		GameSounds.play("ChestRattle", { pitch = 1 + beat * 0.05 })
		if animate(Cfg.rattleTime / Cfg.rattleBeats, function(a)
			local k = beat * 0.15 * (1 - a)
			chest:PivotTo(base * CFrame.new((math.random() - 0.5) * k, math.sin(a * math.pi) * 0.4, 0))
			seam.Transparency = a
		end) then
			return true
		end
		shake(beat * 0.8, 0.15)
	end
	chest:PivotTo(base)
	-- burst: flash, lid blasts off, light column, splinters and coins
	GameSounds.heartbeat(false)
	GameSounds.play("ChestBurst")
	if v.gold then
		GameSounds.play("GoldShower")
	end
	if v.diamond then
		GameSounds.play("DiamondShimmer")
	end
	if v.giant then
		GameSounds.play("GiantBoom")
	end
	local flashColor = v.diamond and Cfg.diamondFlash or (v.gold and Cfg.goldFlash or Color3.new(1, 1, 1))
	flash.BackgroundColor3 = flashColor
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(Cfg.flash + 0.2), { BackgroundTransparency = 1 }):Play()
	ML.setSilhouette(chest, false)
	ML.openChest(chest, { mode = "blast" })
	local top = ground + Vector3.new(0, h, 0)
	burst(top, Cfg.splinters, Color3.new(0, 0, 0), 10, 0.6, { material = Enum.Material.SmoothPlastic, outline = true, life = 1 })
	burst(top, v.gold and 24 or 10, Color3.fromHex("F2C14E"), 8, 0.4, { material = Enum.Material.Metal, life = 1 })
	ringFx(CFrame.new(ground + Vector3.new(0, 0.3, 0)), flashColor, 2, 18, 0.8, 0.6)
	shake(v.giant and 5 or 2.5, 0.35)
	if v.diamond then
		-- prismatic rays
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local ray = part(Vector3.new(0.4, 24, 0.4), Color3.fromHSV(i / 8, 0.5, 1), CFrame.new(top) * CFrame.Angles(0, a, math.rad(40)) * CFrame.new(0, 12, 0), { transparency = 0.3 })
			TweenService:Create(ray, TweenInfo.new(1.5), { Transparency = 1 }):Play()
		end
	end
	if v.giant then
		ringFx(CFrame.new(ground + Vector3.new(0, 0.2, 0)), Color3.fromHex("FFE27A"), 4, 30, 0.9, 1)
	end
	-- lighting comes back; the pet jumps out
	local cc = Lighting:FindFirstChild("CutsceneCC")
	if cc then
		TweenService:Create(cc, TweenInfo.new(0.5), { Brightness = 0, Saturation = 0 }):Play()
	end
	setVignette(false)
	GameSounds.duck(false)
	GameSounds.play("PetPop")
	local pet = ML.makePet(result.pet.id, v)
	own(pet)
	local _, size = pet:GetBoundingBox()
	local scale0 = pet:GetScale()
	pet:PivotTo(CFrame.new(ground + Vector3.new(0, size.Y / 2, -6)) * CFrame.Angles(0, math.pi, 0))
	pet.Parent = workspace
	run.pet = pet
	run.petSize = size
	if animate(0.45, function(a)
		local s = a < 0.7 and (a / 0.7) * 1.15 or 1.15 - (a - 0.7) / 0.3 * 0.15
		pet:ScaleTo(math.max(0.05, scale0 * s))
		pet:PivotTo(CFrame.new(ground + Vector3.new(0, size.Y / 2 + math.sin(a * math.pi) * 4, -6)) * CFrame.Angles(0, math.pi, 0))
	end) then
		return true
	end
	pet:ScaleTo(scale0)
	burst(ground + Vector3.new(0, 0.5, -6), 8, Color3.fromHex("C9B48A"), 3, 0.4, { material = Enum.Material.Plastic, up = 0.3 })
	return wait(0.3)
end

local function phaseReveal(result: any)
	local pet = run.pet
	local ground = run.ground or (hrp() and (hrp() :: BasePart).Position) or Vector3.zero
	if not pet then
		-- skipped before the pet appeared: show it now
		pet = ML.makePet(result.pet.id, result.pet.variant or {})
		own(pet)
		local _, size = pet:GetBoundingBox()
		run.petSize = size
		pet:PivotTo(CFrame.new(ground + Vector3.new(0, size.Y / 2, -6)) * CFrame.Angles(0, math.pi, 0))
		pet.Parent = workspace
		run.pet = pet
	end
	run.skip = false
	skipText.Visible = false
	letterbox(false, 0)
	local size = run.petSize or Vector3.new(4, 4, 4)
	local at = ground + Vector3.new(0, 0, -6)
	if Cfg.revealCamera == "topdown" then
		setCam(CFrame.lookAt(at + Vector3.new(0, 26 + size.Y, 4), at), 60)
	else
		setCam(CFrame.lookAt(at + Vector3.new(0, size.Y * 0.5 + 1, -(10 + size.Y * 1.3)), at + Vector3.new(0, size.Y * 0.5, 0)), 60)
	end
	setVignette(true)
	-- three glowing rings in the rarity / variant colours
	local p = Catalog.get(result.pet.id)
	local rarityCol = ({ Color3.fromHex("B0B7C3"), Color3.fromHex("5BD15B"), Color3.fromHex("3C8DE0"), Color3.fromHex("9C5BD4"), Color3.fromHex("F5A623"), Color3.fromHex("FF4D6D") })[math.min(p and p.tier or 1, 6)] or Color3.fromHex("4FE3FF")
	local v = result.pet.variant or {}
	local cols = { rarityCol, v.gold and Cfg.goldFlash or (v.diamond and Cfg.diamondFlash or Color3.fromHex("4FE3FF")), rarityCol }
	for i, col in cols do
		local m = Instance.new("Model")
		own(m)
		ML.Build.ring(size.X * 0.6 + i * 2.2, 0.5, 0.15, col, CFrame.new(at + Vector3.new(0, 0.15, 0)), m, { neon = true, segments = 28 })
		m.Parent = workspace
	end
	-- name, income and odds
	local card = K.new("Frame", { Name = "Reveal", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(0, 0), ZIndex = 30 }, gui)
	own(card)
	local sc = K.new("UIScale", {}, card)
	sc.Scale = 0.9
	local words = {}
	if v.giant then
		table.insert(words, "GIANT")
	end
	if v.diamond then
		table.insert(words, "DIAMOND")
	elseif v.gold then
		table.insert(words, "GOLD")
	end
	table.insert(words, string.upper(result.pet.name or (p and p.name) or "PET"))
	K.text(card, "Name", table.concat(words, " "), 0, -120, 66, 31)
	local income = K.rect(card, "Income", -250, -76, 300, 62, 31, 31, Color3.new(1, 1, 1))
	K.ink(income, 4)
	K.text(income, "Text", Format.money(result.pet.incomePerSec or 0) .. "/s", 150, 31, 32, 32, Color3.fromRGB(30, 30, 40))
	local odds = K.rect(card, "Odds", 66, -76, 190, 62, 31, 31, Color3.new(1, 1, 1))
	K.ink(odds, 4)
	K.text(odds, "Text", string.upper(Format.odds(result.oddsDenominator or 1)), 95, 31, 22, 32, Color3.fromRGB(30, 30, 40))
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	burst(at + Vector3.new(0, size.Y * 0.6, 0), 16, rarityCol, 6, 0.3)
	GameSounds.play("RevealSting")
	-- tap skips the rest of the reveal
	local t0 = os.clock()
	local tapped = false
	local conn = UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and os.clock() - t0 > 0.6 then
			tapped = true
		end
	end)
	table.insert(run.conns, conn)
	while os.clock() - t0 < Cfg.revealTime and not tapped and not run.cancel do
		if pet.Parent then
			pet:PivotTo(CFrame.new(at + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, math.pi + math.sin((os.clock() - t0) * 1.5) * 0.4, 0))
		end
		RunService.RenderStepped:Wait()
	end
end

local function phaseReturn(result: any)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	TweenService:Create(flash, TweenInfo.new(Cfg.returnFlash), { BackgroundTransparency = 0 }):Play()
	GameSounds.play("ReturnWhoosh")
	task.wait(Cfg.returnFlash + 0.1)
	-- back to normal; the pet icon flies into its inventory slot with NEW
	local uid = result.pet and result.pet.uid
	local petId = result.pet and result.pet.id
	local variant = result.pet and result.pet.variant
	cleanup()
	flash.BackgroundTransparency = 0
	gui.Enabled = true
	TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.delay(0.4, function()
		if not Swing.playing then
			gui.Enabled = false
		end
	end)
	if uid and petId then
		Swing.flyToSlot(uid, petId, variant)
	end
end

-- the pet icon arcs from the screen centre into its inventory slot
function Swing.flyToSlot(uid: string, petId: number, variant: any)
	task.spawn(function()
		local fly = Instance.new("ScreenGui")
		fly.Name = "PetFly"
		fly.IgnoreGuiInset = true
		fly.DisplayOrder = 46
		fly.Parent = pg
		local icon = ML.petIcon(petId, variant or {}, { size = UDim2.fromOffset(200, 200) })
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.45)
		icon.Parent = fly
		task.wait(0.35)
		local slot = Inventory.slotFor(uid)
		if slot then
			local target = slot.AbsolutePosition + slot.AbsoluteSize / 2
			local start = Vector2.new(icon.AbsolutePosition.X + 100, icon.AbsolutePosition.Y + 100)
			local t0 = os.clock()
			while os.clock() - t0 < 0.6 do
				local a = (os.clock() - t0) / 0.6
				local p = start:Lerp(target, a) - Vector2.new(0, math.sin(a * math.pi) * 160)
				icon.Position = UDim2.fromOffset(p.X, p.Y + 36)
				icon.Size = UDim2.fromOffset(200 * (1 - a * 0.65), 200 * (1 - a * 0.65))
				RunService.RenderStepped:Wait()
			end
			local pop = slot:FindFirstChild("Pop")
			if pop and pop:IsA("UIScale") then
				pop.Scale = 1.3
				TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end
		fly:Destroy()
	end)
end

----------------------------------------------------------------------------------------
-- entry points
----------------------------------------------------------------------------------------
local pendingResult: any = nil
Remotes.event("SwingResult").OnClientEvent:Connect(function(result)
	if type(result) ~= "table" then
		return
	end
	if result.source == "swing" then
		pendingResult = result
	end
end)

local function newRun()
	run = { objects = {}, conns = {}, skip = false, cancel = false, shake = CFrame.new() }
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		table.insert(run.conns, hum.Died:Connect(function()
			run.cancel = true
		end))
	end
	-- tap to skip (after the landing has started)
	table.insert(run.conns, UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and skipText.Visible and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			run.skip = true
		end
	end))
end

-- plays the whole swing: aim (player input) -> server result -> phases B..H
function Swing.begin()
	if Swing.playing then
		return
	end
	local v = Store.view
	if v and v.backpackCount >= v.backpackSize then
		Windows.toast("FULL - PLACE OR SELL A PET", "error")
		return
	end
	Swing.playing = true
	newRun()
	gui.Enabled = true
	hud(false, true)
	controls(false)
	pendingResult = nil
	local ok, err = pcall(function()
		local bonus = phaseAim()
		if not bonus or run.cancel then
			return
		end
		hud(false, false)
		meter.Visible = false
		phaseSwing()
		-- the server answers within a moment; give it up to 5 s
		local t0 = os.clock()
		while not pendingResult and os.clock() - t0 < 5 and not run.cancel do
			RunService.RenderStepped:Wait()
		end
		local result = pendingResult
		if not result then
			Windows.toast("NO RESULT - TRY AGAIN", "error")
			return
		end
		Swing.playResult(result, true)
	end)
	if not ok then
		warn("[SwingCinematic]", err)
	end
	if Swing.playing then
		cleanup()
	end
	Swing.finished:Fire()
end

-- phases C..H for a result (also used by the debug panel and big free pets)
function Swing.playResult(result: any, fromSwing: boolean?)
	if not fromSwing then
		Swing.playing = true
		newRun()
		gui.Enabled = true
		hud(false, false)
		controls(false)
		camera.CameraType = Enum.CameraType.Scriptable
		local root = hrp()
		local base = root and root.Position or Vector3.zero
		local spot = swingSpot()
		local teeChest = spot and spot:FindFirstChild("TeeChest")
		if result.debugFlight and teeChest and teeChest:IsA("Model") then
			base = teeChest:GetPivot().Position - Vector3.new(0, 2.3 * 0.6, 0)
		else
			base -= Vector3.new(0, 3, 8)
		end
		run.teeCf = CFrame.new(base)
		local chest = ML.build("GolfTreasureChest", CFrame.new(base), { scale = 0.6 })
		chest.Parent = workspace
		own(chest)
		run.chest = chest
		run.landPos = chest:GetPivot().Position
	end
	local skipped = false
	if fromSwing or result.debugFlight then
		skipped = phaseFlight(result) or phaseLanding()
	else
		skipped = phaseLanding()
	end
	if not skipped then
		skipped = phaseBlackChest(result)
	end
	if not skipped then
		skipped = phaseOpen(result)
	end
	if run.cancel then
		cleanup()
		return
	end
	phaseReveal(result)
	if run.cancel then
		cleanup()
		return
	end
	phaseReturn(result)
end

player.CharacterRemoving:Connect(function()
	if Swing.playing then
		run.cancel = true
	end
end)

function Swing.debugSkip()
	run.skip = true
end

Swing.gui = gui
return Swing

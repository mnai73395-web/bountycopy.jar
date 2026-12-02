-- PracticeCinematic (prompt 2, section 9): the training visuals at the neon practice station.
-- The server sends PracticeState / PracticeHit; this plays them. A pool of 6 PracticeChests is
-- reused; the camera, HUD and controls are always restored on stop, death or leaving.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ML = require(Shared.ModelLibrary)
local Remotes = require(Shared.Remotes)
local Cfg = require(Shared.Config.SwingConfig).practice
local Store = require(script.Parent.Store)
local GameSounds = require(script.Parent.GameSounds)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Practice = {}
Practice.active = false
Practice.hit = Instance.new("BindableEvent") -- debug panel fires fake hits through this

local function station(): Model?
	local map = workspace:FindFirstChild("Map")
	local s = map and map:FindFirstChild("GolfPracticeStation", true)
	return s and s:IsA("Model") and s or nil
end

local function find(model: Instance?, ...): Instance?
	local node = model
	for _, n in { ... } do
		node = node and node:FindFirstChild(n)
	end
	return node
end

----------------------------------------------------------------------------------------
-- chest pool
----------------------------------------------------------------------------------------
local pool: { Model } = {}
local inAir = 0
local function getChest(): Model?
	if inAir >= Cfg.maxChests then
		return nil
	end
	for _, m in pool do
		if not m:GetAttribute("Busy") then
			m:SetAttribute("Busy", true)
			return m
		end
	end
	if #pool < Cfg.maxChests then
		local m = ML.build("PracticeChest", CFrame.new(0, -500, 0), { lite = true })
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
			end
		end
		m.Parent = workspace
		m:SetAttribute("Busy", true)
		table.insert(pool, m)
		return m
	end
	return nil
end
local function release(m: Model)
	m:PivotTo(CFrame.new(0, -500, 0))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Root" then
			d.Transparency = d.Name == "Root" and 1 or 0
		end
	end
	m:SetAttribute("Busy", false)
end

local function sparkle(at: Vector3, color: Color3, n: number, speed: number)
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Size = Vector3.one * 0.25
		p.CFrame = CFrame.new(at)
		p.Parent = workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5).Unit
		TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { CFrame = CFrame.new(at + dir * speed), Transparency = 1 }):Play()
		task.delay(0.5, function()
			p:Destroy()
		end)
	end
end

----------------------------------------------------------------------------------------
-- camera
----------------------------------------------------------------------------------------
local camConn: RBXScriptConnection? = nil
local fovKick = 0
local function startCamera()
	local st = station()
	local pad = find(st, "TeeSpot", "PromptPart")
	local net = find(st, "Net", "Hitbox")
	if not pad or not net or not pad:IsA("BasePart") or not net:IsA("BasePart") then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local from = camera.CFrame
	local t0 = os.clock()
	camConn = RunService.RenderStepped:Connect(function()
		local goal = CFrame.lookAt(pad.Position + Vector3.new(Cfg.cameraOffset.X, Cfg.cameraOffset.Y, Cfg.cameraOffset.Z + 2), net.Position + Vector3.new(0, -2, 0))
		local a = math.clamp((os.clock() - t0) / 0.6, 0, 1)
		camera.CFrame = from:Lerp(goal, 1 - (1 - a) ^ 3)
		camera.FieldOfView = Cfg.fov - fovKick
		fovKick = math.max(0, fovKick - 0.4)
	end)
end
local function stopCamera()
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		camera.CameraSubject = hum
	end
end

----------------------------------------------------------------------------------------
-- one hit: spawn, swing, flight into the net, ripple, popups
----------------------------------------------------------------------------------------
local function netRipple(net: Instance, point: Vector3, color: Color3)
	for _, g in net:GetChildren() do
		if g:IsA("BasePart") and (g.Name == "GridV" or g.Name == "GridH") then
			local closest = g.CFrame:PointToObjectSpace(point)
			local half = g.Size / 2
			local clamped = Vector3.new(math.clamp(closest.X, -half.X, half.X), math.clamp(closest.Y, -half.Y, half.Y), 0)
			local d = (g.CFrame:PointToWorldSpace(clamped) - point).Magnitude
			if d < Cfg.rippleRadius then
				local base = g.Color
				g.Color = color:Lerp(Color3.new(1, 1, 1), 0.5)
				task.delay((d / Cfg.rippleRadius) * 0.1, function()
					TweenService:Create(g, TweenInfo.new(Cfg.netRipple), { Color = base }):Play()
				end)
			end
		end
	end
end

local function playHit(info: any)
	local st = station()
	local teeChest = find(st, "TeeSpot", "TeeChest")
	local net = find(st, "Net")
	local hitbox = find(st, "Net", "Hitbox")
	local zone = find(st, "Bullseye", "PerfectZone")
	if not st or not teeChest or not net or not hitbox or not zone or not hitbox:IsA("BasePart") or not zone:IsA("BasePart") then
		return
	end
	local chest = getChest()
	if not chest then
		return
	end
	inAir += 1
	local start = (teeChest :: Model):GetPivot()
	-- spawn pop
	GameSounds.play("PracticePop")
	chest:PivotTo(start)
	chest:ScaleTo(0.1)
	for i = 1, 4 do
		chest:ScaleTo(i == 3 and 1.1 or i / 4)
		task.wait(0.03)
	end
	chest:ScaleTo(1)
	-- impact: micro push and sparks
	task.wait(0.28)
	fovKick = 2
	GameSounds.play("PracticeHit")
	sparkle(start.Position, Color3.fromHex("FFE27A"), 7, 2.5)
	-- target: bullseye on PERFECT, otherwise a random spot on the net
	local target
	if info.perfect then
		target = zone.Position
	else
		target = (hitbox.CFrame * CFrame.new((math.random() - 0.5) * hitbox.Size.X * 0.8, (math.random() - 0.5) * hitbox.Size.Y * 0.7, 0)).Position
	end
	local level = (Store.view and Store.view.practiceLevel) or info.level or 0
	local flight = math.max(0.25, Cfg.flight - level * 0.003)
	local t0 = os.clock()
	local p0 = start.Position
	while os.clock() - t0 < flight do
		local a = (os.clock() - t0) / flight
		local pos = p0:Lerp(target, a) + Vector3.new(0, math.sin(a * math.pi) * 3, 0)
		chest:PivotTo(CFrame.new(pos) * CFrame.Angles(a * 8, a * 3, 0))
		if math.random() < 0.5 then
			sparkle(pos, Color3.fromHex("FFD54A"), 1, 0.6)
		end
		RunService.RenderStepped:Wait()
	end
	-- net impact: flash and ripple
	netRipple(net, target, Color3.fromHex("FF2BD6"))
	GameSounds.play("NetTock")
	if info.perfect then
		GameSounds.play("PerfectSting")
		-- the combo chime rises with each bullseye in a row
		GameSounds.play("ComboChime", { pitch = 1.059 ^ math.min(((info.combo or 1) - 1) * 2, 10) })
	end
	if info.perfect then
		sparkle(target, Color3.fromHex("FFE600"), 18, 5)
		local rings = find(st, "Bullseye", "GlowRing")
		if rings then
			for _ = 1, 3 do
				for _, r in rings:GetChildren() do
					if r:IsA("BasePart") then
						r.Transparency = 0.7
					end
				end
				task.wait(0.06)
				for _, r in rings:GetChildren() do
					if r:IsA("BasePart") then
						r.Transparency = 0
					end
				end
				task.wait(0.06)
			end
		end
		if (info.combo or 0) >= 3 then
			-- a light beam rises from the bullseye
			local beam = Instance.new("Part")
			beam.Anchored = true
			beam.CanCollide = false
			beam.CanQuery = false
			beam.Material = Enum.Material.Neon
			beam.Color = Color3.fromHex("FFE600")
			beam.Transparency = 0.3
			beam.Size = Vector3.new(1.2, 30, 1.2)
			beam.CFrame = CFrame.new(target + Vector3.new(0, 15, 0))
			beam.Parent = workspace
			TweenService:Create(beam, TweenInfo.new(0.8), { Transparency = 1 }):Play()
			task.delay(0.8, function()
				beam:Destroy()
			end)
		end
	else
		sparkle(target, Color3.fromHex("F2C14E"), 6, 2)
	end
	-- bounce off and fade
	local back = target + Vector3.new(0, -2, 3)
	local t1 = os.clock()
	while os.clock() - t1 < Cfg.fadeAfter do
		local a = (os.clock() - t1) / Cfg.fadeAfter
		chest:PivotTo(CFrame.new(target:Lerp(back, a) - Vector3.new(0, a * a * 3, 0)) * CFrame.Angles(a * 4, 0, 0))
		for _, d in chest:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Root" then
				d.Transparency = a
			end
		end
		RunService.RenderStepped:Wait()
	end
	sparkle(back, Color3.fromHex("FFE27A"), 5, 1.5)
	release(chest)
	inAir -= 1
end

----------------------------------------------------------------------------------------
-- level up and station upgrade
----------------------------------------------------------------------------------------
local function strips(st: Model): { BasePart }
	local list = {}
	for _, d in st:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("NeonStrip") and (d.Name == "InnerStrip" or d.Name == "OuterStrip" or d.Name == "FrontStrip") then
			table.insert(list, d)
		end
	end
	return list
end

local function levelUp()
	GameSounds.play("LevelUp")
	local st = station()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not st then
		return
	end
	-- ring of light along the ground from the character
	if root and root:IsA("BasePart") then
		local m = Instance.new("Model")
		ML.Build.ring(1, 0.5, 0.15, Color3.fromHex("FFE600"), CFrame.new(), m, { neon = true, segments = 24 })
		m.Parent = workspace
		task.spawn(function()
			for i = 1, 20 do
				m:PivotTo(CFrame.new(root.Position - Vector3.new(0, 2.8, 0)))
				m:ScaleTo(1 + i * 0.6)
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.Transparency = i / 20
					end
				end
				task.wait(0.03)
			end
			m:Destroy()
		end)
	end
	-- pillar strips sweep bottom to top with a bright wave
	for _, s in strips(st) do
		local base = s.Color
		s.Color = Color3.new(1, 1, 1)
		TweenService:Create(s, TweenInfo.new(0.5), { Color = base }):Play()
	end
	-- neon confetti
	local pad = find(st, "TeeSpot", "PromptPart")
	if pad and pad:IsA("BasePart") then
		for _, col in { Color3.fromHex("FF2BD6"), Color3.fromHex("4FE3FF"), Color3.fromHex("FFE600") } do
			sparkle(pad.Position + Vector3.new(0, 4, 0), col, 8, 6)
		end
	end
end

local function stationUpgrade()
	GameSounds.play("StationUpgrade")
	local st = station()
	if not st then
		return
	end
	fovKick = -6 -- pull back
	for _, s in strips(st) do
		s.Color = Color3.new(1, 1, 1)
	end
	task.delay(0.3, function()
		local v = Store.view
		if v then
			ML.applyLevel(st, v.practiceLevel)
		end
	end)
	local char = player.Character
	if char then
		local v = Store.view
		ML.attachClub(char, v and v.practiceLevel or 0) -- new club skin with a pop
	end
end

----------------------------------------------------------------------------------------
-- wiring
----------------------------------------------------------------------------------------
local function setActive(on: boolean)
	if on == Practice.active then
		return
	end
	Practice.active = on
	if on then
		startCamera()
	else
		stopCamera()
		for _, m in pool do
			release(m)
		end
		inAir = 0
	end
end

Remotes.event("PracticeState").OnClientEvent:Connect(function(on)
	setActive(on == true)
end)

local function onHit(info: any)
	if type(info) ~= "table" then
		return
	end
	task.spawn(playHit, info)
	if info.leveledUp then
		task.delay(0.5, levelUp)
	end
	if info.upgraded then
		task.delay(0.9, stationUpgrade)
	end
end
Remotes.event("PracticeHit").OnClientEvent:Connect(onHit)
Practice.hit.Event:Connect(onHit)

player.CharacterRemoving:Connect(function()
	setActive(false)
end)

-- idle look: the neon strips breathe slowly when nobody trains (local only)
task.spawn(function()
	while true do
		task.wait(0.1)
		local st = station()
		if st and not Practice.active then
			local k = (math.sin(os.clock() * 2 * math.pi / 3) + 1) / 2
			for _, s in strips(st) do
				s.Transparency = k * 0.35
			end
		end
	end
end)

return Practice

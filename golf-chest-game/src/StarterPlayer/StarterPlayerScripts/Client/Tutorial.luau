-- Tutorial visuals (prompt 1, section 7.9; prompt 2, section 10.6): seen, not read.
-- One target at a time: glowing footprints, a bouncing arrow, a dark spotlight with a soft hole,
-- a tapping hand, and one word with an icon. The server decides when a step is done.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Icons = require(Shared.Config.IconConfig)
local Windows = require(script.Parent.Windows)
local Hud = require(script.Parent.Hud)
local Inventory = require(script.Parent.Inventory)
local PracticeUI = require(script.Parent.PracticeUI)

local K = UI.kit
local C = UI.COLOR
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local Tutorial = {}

local gui = Instance.new("ScreenGui")
gui.Name = "Tutorial"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = pg

-- spotlight: four dark panels around a hole (60 % black)
local dim = {}
for i = 1, 4 do
	dim[i] = K.new("Frame", { Name = "Dim" .. i, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, ZIndex = 1, Visible = false }, gui)
end
local function spotlight(pos: Vector2?, size: Vector2?)
	for _, d in dim do
		d.Visible = pos ~= nil
	end
	if not pos or not size then
		return
	end
	local vs = workspace.CurrentCamera.ViewportSize
	local x0, y0 = pos.X - 20, pos.Y - 20
	local x1, y1 = pos.X + size.X + 20, pos.Y + size.Y + 20
	dim[1].Position, dim[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(vs.X, math.max(0, y0))
	dim[2].Position, dim[2].Size = UDim2.fromOffset(0, y1), UDim2.fromOffset(vs.X, math.max(0, vs.Y - y1))
	dim[3].Position, dim[3].Size = UDim2.fromOffset(0, y0), UDim2.fromOffset(math.max(0, x0), y1 - y0)
	dim[4].Position, dim[4].Size = UDim2.fromOffset(x1, y0), UDim2.fromOffset(math.max(0, vs.X - x1), y1 - y0)
end

-- word label with an icon
local word = K.new("Frame", { Name = "Word", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.16), Size = UDim2.fromOffset(0, 0), ZIndex = 5 }, gui)
local wordScale = K.new("UIScale", {}, word)
local wordIconHolder = K.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0) }, word)
local wordText = K.text(word, "Text", "", 40, 0, 72, 6, Color3.new(1, 1, 1), "left")

-- hand cursor
local hand = K.new("ImageLabel", { Name = "Hand", BackgroundTransparency = 1, Image = Icons.get("hand"), Size = UDim2.fromOffset(90, 90), AnchorPoint = Vector2.new(0.2, 0.1), ZIndex = 8, Visible = false }, gui)
local handScale = K.new("UIScale", {}, hand)

-- skip (hold 1 s)
local skip = K.button(gui, "Skip", 0, 0, 120, 46, 12, C.red, 9, {})
skip.AnchorPoint = Vector2.new(1, 1)
skip.Position = UDim2.new(1, -20, 1, -20)
K.text(skip, "Label", "SKIP", 60, 21, 22, 10)
local holding = false
skip.MouseButton1Down:Connect(function()
	holding = true
	local t0 = os.clock()
	while holding and os.clock() - t0 < TutorialConfig.skipHoldSeconds do
		task.wait()
	end
	if holding then
		Remotes.event("SkipTutorial"):FireServer()
	end
	holding = false
end)
skip.MouseButton1Up:Connect(function()
	holding = false
end)

-- world helpers: arrow above a target and footprints leading to it
local world = Instance.new("Folder")
world.Name = "TutorialFx"
world.Parent = workspace
local arrowPart: BasePart? = nil
local function clearWorld()
	world:ClearAllChildren()
	arrowPart = nil
end
local function arrowAt(pos: Vector3)
	local a = Instance.new("Part")
	a.Name = "Arrow"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.one
	a.CFrame = CFrame.new(pos + Vector3.new(0, 6, 0))
	a.Parent = world
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 120)
	bb.AlwaysOnTop = true
	bb.Parent = a
	K.text(bb, "Arrow", "⬇", 60, 60, 90, 5, C.gold[1])
	arrowPart = a
end
local function footprints(to: Vector3)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	local from = hrp.Position
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local n = math.clamp(math.floor(d.Magnitude / 4), 1, 30)
	for i = 1, n do
		local p = from:Lerp(to, i / (n + 1))
		local fp = Instance.new("Part")
		fp.Anchored = true
		fp.CanCollide = false
		fp.CanQuery = false
		fp.Material = Enum.Material.Neon
		fp.Color = Color3.fromHex("5CE8FF")
		fp.Size = Vector3.new(0.8, 0.1, 1.3)
		fp.Transparency = 1
		fp.CFrame = CFrame.lookAt(Vector3.new(p.X + ((i % 2 == 0) and 0.6 or -0.6), 0.15, p.Z), Vector3.new(to.X, 0.15, to.Z))
		fp.Parent = world
		task.delay(i * 0.1, function()
			TweenService:Create(fp, TweenInfo.new(0.3), { Transparency = 0.2 }):Play()
		end)
	end
end

local function findIn(map: Instance?, ...): Instance?
	local node = map
	for _, name in { ... } do
		node = node and node:FindFirstChild(name, true)
	end
	return node
end

-- each step: a target and how to show it
local current = 0
local stepStarted = 0
local guiTarget: GuiObject? = nil

local function showWord(stepIdx: number)
	local s = TutorialConfig.steps[stepIdx]
	wordText.Text = s.word
	local drop = word:FindFirstChild("TextDrop")
	if drop and drop:IsA("TextLabel") then
		drop.Text = s.word
	end
	wordIconHolder:ClearAllChildren()
	K.sticker(wordIconHolder, "Icon", Icons.get(s.icon), -20, 0, 80, 6)
	wordScale.Scale = 0.7
	TweenService:Create(wordScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function setStep(step: number, done: boolean)
	if done or step > #TutorialConfig.steps then
		if current ~= 0 and current < #TutorialConfig.steps + 1 then
			-- finish: NICE! and the stalls glow for 3 s
			showWord(#TutorialConfig.steps)
			task.delay(3, function()
				gui.Enabled = false
			end)
		else
			gui.Enabled = false
		end
		current = #TutorialConfig.steps + 1
		clearWorld()
		spotlight(nil)
		hand.Visible = false
		guiTarget = nil
		return
	end
	if step ~= current and current ~= 0 then
		Windows.toast("✓", "money")
	end
	current = step
	stepStarted = os.clock()
	gui.Enabled = true
	clearWorld()
	spotlight(nil)
	guiTarget = nil
	hand.Visible = false
	showWord(step)
	local map = workspace:FindFirstChild("Map")
	local id = TutorialConfig.steps[step].id
	if id == "train" then
		local pad = findIn(map, "GolfPracticeStation", "TeeSpot", "PromptPart")
		if pad and pad:IsA("BasePart") then
			footprints(pad.Position)
			arrowAt(pad.Position)
		end
	elseif id == "power" then
		guiTarget = Hud.rows.Power and Hud.rows.Power.Parent :: GuiObject
	elseif id == "swing" then
		local spot = findIn(map, "SwingSpot", "PromptPart")
		if spot and spot:IsA("BasePart") then
			footprints(spot.Position)
			arrowAt(spot.Position)
		end
	elseif id == "place" then
		guiTarget = Inventory.slots[1]
	elseif id == "money" then
		guiTarget = Hud.rows.Money and Hud.rows.Money.Parent :: GuiObject
	elseif id == "finish" then
		Remotes.event("TutorialAction"):FireServer("finish")
		for _, name in { "SellStall", "TreasureChestShop" } do
			local m = findIn(map, name)
			if m then
				local h = Instance.new("Highlight")
				h.FillColor = C.gold[1]
				h.FillTransparency = 0.6
				h.OutlineColor = Color3.new(1, 1, 1)
				h.Parent = world
				h.Adornee = m
			end
		end
	end
end

RunService.RenderStepped:Connect(function()
	if not gui.Enabled then
		return
	end
	local t = os.clock()
	local idle = t - stepStarted > TutorialConfig.idleHintAfter
	-- the arrow bounces 1 stud at 1 Hz (bigger after 15 s idle)
	if arrowPart then
		local base = arrowPart:GetAttribute("BaseY")
		if not base then
			arrowPart:SetAttribute("BaseY", arrowPart.Position.Y)
			base = arrowPart.Position.Y
		end
		local amp = idle and 2 or 1
		arrowPart.CFrame = CFrame.new(arrowPart.Position.X, base + math.abs(math.sin(t * math.pi)) * amp, arrowPart.Position.Z)
	end
	-- the step "power" also spotlights the boost button when it shows
	local target = guiTarget
	if current > 0 and TutorialConfig.steps[current] and TutorialConfig.steps[current].id == "power" and PracticeUI.boostButton.Visible then
		target = PracticeUI.boostButton
	end
	if target and target.Visible and target.AbsoluteSize.X > 0 then
		spotlight(target.AbsolutePosition, target.AbsoluteSize)
		hand.Visible = true
		local centre = target.AbsolutePosition + target.AbsoluteSize / 2
		hand.Position = UDim2.fromOffset(centre.X, centre.Y)
		local tap = (t % 2) < 0.25
		handScale.Scale = (tap and 0.85 or 1) * (idle and 1.3 or 1)
	else
		spotlight(nil)
		hand.Visible = false
	end
	-- POWER completes on its own after a while if no boost came yet
	if current > 0 and TutorialConfig.steps[current] and TutorialConfig.steps[current].id == "power" and t - stepStarted > 12 then
		stepStarted = t
		Remotes.event("TutorialAction"):FireServer("powerSeen")
	end
end)

Remotes.event("TutorialState").OnClientEvent:Connect(function(step, done)
	if type(step) == "number" then
		setStep(step, done == true)
	end
end)

Windows.replayTutorial.Event:Connect(function()
	-- replay is visual only: it walks through the steps again without changing saved data
	current = 0
	setStep(1, false)
	task.delay(6, function()
		if current == 1 then
			setStep(#TutorialConfig.steps + 1, true)
		end
	end)
end)

return Tutorial

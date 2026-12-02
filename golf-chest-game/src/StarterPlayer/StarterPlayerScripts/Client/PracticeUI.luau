-- PracticeUI: the practice HUD (prompt 1, section 7.4 and 7.7.1). Bottom centre: a blue capsule
-- with LEVEL <n> and <xp>/<needed>, a red STOP pill ("or press Jump to stop"), floating
-- +POWER / +XP popups, PERFECT! and COMBO, and the golden BOOST button every 20 s.
-- The full training cinematic (camera, swing, chest flight, net ripple) is phase 4
-- (02_animation_prompt, section 9); this module already plays the light version of it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ML = require(Shared.ModelLibrary)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Icons = require(Shared.Config.IconConfig)
local Store = require(script.Parent.Store)
local Inventory = require(script.Parent.Inventory)
local GameSounds = require(script.Parent.GameSounds)

local K = UI.kit
local C = UI.COLOR
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local PracticeUI = {}
PracticeUI.active = false
PracticeUI.boostShown = Instance.new("BindableEvent")

local gui = Instance.new("ScreenGui")
gui.Name = "PracticeBar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 8
gui.Enabled = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

local root = K.new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -30), Size = UDim2.fromOffset(620, 200) }, gui)
local fit = K.new("UIScale", { Name = "Fit" }, root)
local function refit()
	local cam = workspace.CurrentCamera
	fit.Scale = math.clamp((cam and cam.ViewportSize.Y or 1080) / 1080, 0.5, 1.3)
end
refit()

-- capsule
K.shadow(root, "Capsule", 0, 120, 620, 64, 32, 1)
local cap = K.rect(root, "Capsule", 0, 120, 620, 64, 32, 2, C.blue[3])
K.ink(cap, 4)
local capFace = K.rect(cap, "Face", 0, 0, 620, 58, 30, 2)
K.grad(capFace, Color3.fromRGB(40, 50, 90), Color3.fromRGB(25, 30, 60))
local fill = K.rect(capFace, "Fill", 0, 0, 60, 58, 30, 3)
K.grad(fill, C.blue[1], C.blue[2])
K.studs(fill, Vector2.new(48, 48), 0.7, 30, 3)
local levelLabel = K.text(cap, "Level", "LEVEL 0", 22, 30, 32, 6, Color3.new(1, 1, 1), "left")
levelLabel.Rotation = 0
local xpLabel = K.text(cap, "Xp", "0/50", 598, 30, 28, 6, Color3.new(1, 1, 1), "right")
local comboLabel = K.text(root, "Combo", "", 310, 100, 30, 6, C.gold[1])

-- STOP pill
local stop = K.button(root, "Stop", 230, 22, 160, 56, 28, C.red, 4, {})
K.text(stop, "Label", "STOP", 80, 26, 30, 6)
local hint = K.text(root, "Hint", "or press Jump to stop", 310, 90, 16, 5)
Inventory.wire(stop, function()
	Remotes.event("PracticeStop"):FireServer()
end)

-- BOOST button (golden circle with a lightning bolt, shrinking ring)
local boost = K.new("TextButton", { Name = "Boost", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(700, 150), Size = UDim2.fromOffset(110, 110), BackgroundColor3 = C.gold[2], Visible = false, ZIndex = 6 }, root)
K.round(boost, 55)
K.ink(boost, 5)
K.grad(boost, C.gold[1], C.gold[2])
K.sticker(boost, "Icon", Icons.get("boost"), 55, 55, 80, 7)
local ring = K.new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5), ZIndex = 5 }, boost)
K.round(ring, 999)
local ringStroke = K.ink(ring, 4, Color3.new(1, 1, 1))
local boostScale = K.new("UIScale", { Name = "Pop" }, boost)
local boostId: string? = nil

-- boost bar above the capsule while active
local boostBar = K.rect(root, "BoostBar", 160, 0, 300, 30, 15, 3, C.gold[3])
K.ink(boostBar, 3)
local boostFill = K.rect(boostBar, "Fill", 0, 0, 300, 26, 13, 3)
K.grad(boostFill, C.gold[1], C.gold[2])
local boostText = K.text(boostBar, "Text", "BOOST x2", 150, 14, 20, 5)
boostBar.Visible = false

local function setText(l: TextLabel, t: string)
	l.Text = t
	local d = l.Parent and l.Parent:FindFirstChild(l.Name .. "Drop")
	if d and d:IsA("TextLabel") then
		d.Text = t
	end
end

----------------------------------------------------------------------------------------
-- popups in the world (+POWER cyan italic, +XP under it)
----------------------------------------------------------------------------------------
local function station(): Model?
	local map = workspace:FindFirstChild("Map")
	local s = map and map:FindFirstChild("GolfPracticeStation", true)
	return s and s:IsA("Model") and s or nil
end

local function worldPopup(text: string, color: Color3, size: number, offset: Vector3)
	local st = station()
	local net = st and st:FindFirstChild("Net")
	local hit = net and net:FindFirstChild("Hitbox")
	if not hit or not hit:IsA("BasePart") then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = hit.CFrame * CFrame.new(math.random(-6, 6), math.random(-4, 4), 1) + offset
	anchor.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 60)
	bb.AlwaysOnTop = true
	bb.Parent = anchor
	local l = K.text(bb, "Text", text, 130, 30, size, 5, color)
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	TweenService:Create(anchor, TweenInfo.new(1, Enum.EasingStyle.Quad), { CFrame = anchor.CFrame + Vector3.new(0, 5, 0) }):Play()
	task.delay(1, function()
		anchor:Destroy()
	end)
end

local function centerPop(text: string, color: Color3)
	local l = K.text(gui, "Pop", text, 0, 0, 60, 9, color)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.22)
	local s = K.new("UIScale", {}, l)
	s.Scale = 0.7
	TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 }):Play()
	task.delay(0.6, function()
		l:Destroy()
		local d = gui:FindFirstChild("PopDrop")
		if d then
			d:Destroy()
		end
	end)
end

----------------------------------------------------------------------------------------
-- state
----------------------------------------------------------------------------------------
local function updateBar(v: any)
	setText(levelLabel, "LEVEL " .. v.practiceLevel)
	setText(xpLabel, Format.number(v.practiceXp) .. "/" .. Format.number(v.xpNeeded))
	local frac = v.xpNeeded > 0 and math.clamp(v.practiceXp / v.xpNeeded, 0, 1) or 0
	TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromOffset(math.max(58, 620 * frac), 58) }):Play()
end

-- the station looks better at higher levels: each client shows its own level
local lastLook = -1
local function applyStationLook(v: any)
	local st = station()
	if st and v.practiceLevel ~= lastLook then
		lastLook = v.practiceLevel
		ML.applyLevel(st, v.practiceLevel)
		ML.setStationBillboard(st, v.practiceLevel, v.powerPerHit)
	end
end

Store.watch(function(v)
	updateBar(v)
	applyStationLook(v)
end)

local clubAttached = false
local function setActive(on: boolean)
	PracticeUI.active = on
	gui.Enabled = on
	local char = player.Character
	if on then
		if char and not clubAttached then
			local v = Store.view
			ML.attachClub(char, v and v.practiceLevel or 0)
			clubAttached = true
		end
	else
		if char then
			ML.detachClub(char)
		end
		clubAttached = false
		boost.Visible = false
		boostBar.Visible = false
		boostId = nil
	end
end

Remotes.event("PracticeState").OnClientEvent:Connect(function(on, matCf)
	setActive(on == true)
	if on and typeof(matCf) == "CFrame" then
		-- walk onto the mat and face the goal
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:MoveTo((matCf * CFrame.new(0, 0, 0)).Position)
		end
	end
end)

Remotes.event("PracticeHit").OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	-- a light swing: rotate the club prop down and back
	local char = player.Character
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	local grip = hand and hand:FindFirstChild("ClubGrip")
	if grip and grip:IsA("Motor6D") then
		local base = grip.C0
		TweenService:Create(grip, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { C1 = CFrame.Angles(math.rad(-70), 0, 0) }):Play()
		task.delay(0.22, function()
			TweenService:Create(grip, TweenInfo.new(0.08), { C1 = CFrame.Angles(math.rad(50), 0, 0) }):Play()
			task.delay(0.12, function()
				TweenService:Create(grip, TweenInfo.new(0.2), { C1 = CFrame.new() }):Play()
			end)
		end)
		local _ = base
	end
	worldPopup("+" .. Format.number(info.power) .. " POWER", Color3.fromHex("5CE8FF"), 34, Vector3.new(0, 0, 0))
	worldPopup("+" .. Format.number(info.xp) .. " XP", Color3.new(1, 1, 1), 24, Vector3.new(0, -2, 0))
	if info.perfect then
		centerPop("PERFECT!", C.lime[1])
	end
	setText(comboLabel, (info.combo or 0) >= 2 and ("COMBO x" .. info.combo) or "")
	if info.leveledUp then
		centerPop("LEVEL UP!", C.gold[1])
	end
	if info.upgraded then
		centerPop("STATION UPGRADED!", C.pink[1])
	end
end)

Remotes.event("BoostOffer").OnClientEvent:Connect(function(id, window)
	if not PracticeUI.active or type(id) ~= "string" then
		return
	end
	boostId = id
	boost.Visible = true
	boostScale.Scale = 0
	TweenService:Create(boostScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	ring.Size = UDim2.fromScale(1.5, 1.5)
	ringStroke.Color = Color3.new(1, 1, 1)
	TweenService:Create(ring, TweenInfo.new(window, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) }):Play()
	PracticeUI.boostShown:Fire()
	GameSounds.play("BoostAppear")
	task.delay(math.max(0, window - 1.5), function()
		if boostId == id then
			ringStroke.Color = C.red[1]
		end
	end)
	task.delay(window, function()
		if boostId == id then
			boostId = nil
			TweenService:Create(boostScale, TweenInfo.new(0.3), { Scale = 0 }):Play()
			task.delay(0.3, function()
				if not boostId then
					boost.Visible = false
				end
			end)
		end
	end)
end)

local function clickBoost()
	if boostId then
		Remotes.event("BoostClick"):FireServer(boostId)
		GameSounds.play("BoostClaim")
		boostId = nil
		boost.Visible = false
		centerPop("BOOST!", C.gold[1])
	end
end
boost.Activated:Connect(clickBoost)
PracticeUI.boostButton = boost

Remotes.event("BoostState").OnClientEvent:Connect(function(duration, mult)
	boostBar.Visible = true
	setText(boostText, "BOOST x" .. tostring(mult))
	boostFill.Size = UDim2.fromOffset(300, 26)
	local tw = TweenService:Create(boostFill, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(0, 26) })
	tw:Play()
	tw.Completed:Once(function()
		boostBar.Visible = false
	end)
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not PracticeUI.active then
		return
	end
	if input.KeyCode == Enum.KeyCode.E then
		clickBoost()
	elseif input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		Remotes.event("PracticeStop"):FireServer()
	end
end)

player.CharacterAdded:Connect(function()
	clubAttached = false
end)

PracticeUI.gui = gui
return PracticeUI

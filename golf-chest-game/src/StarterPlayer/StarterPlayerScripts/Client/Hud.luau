-- Hud: the always-on HUD (prompt 1, section 7.1) in the Folk Stud style.
-- Bottom-left: backpack, Swing Power and money rows plus the Swing Power slider panel.
-- Bottom-right: event crystal with its countdown. Top-left: friend badge and the free-pet timer.
-- It only displays the server view; the slider and CLAIM just ask the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Icons = require(Shared.Config.IconConfig)
local MapConfig = require(Shared.Config.MapConfig)
local E_PER_FRIEND = require(Shared.Config.EngagementConfig).FriendBonus.perFriend
local P = require(Shared.Config.ProgressionConfig)
local Store = require(script.Parent.Store)
local Windows = require(script.Parent.Windows)

local K = UI.kit
local C = UI.COLOR
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

local Hud = {}
Hud.rows = {} :: { [string]: TextLabel }

local gui = Instance.new("ScreenGui")
gui.Name = "GameHud"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg
Hud.gui = gui

-- everything is laid out for a 1080 px tall screen and scaled to fit
local function fitFrame(name: string, anchor: Vector2, pos: UDim2, size: Vector2): Frame
	local f = K.new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = anchor, Position = pos, Size = UDim2.fromOffset(size.X, size.Y) }, gui)
	local s = K.new("UIScale", { Name = "Fit" }, f)
	local function fit()
		local cam = workspace.CurrentCamera
		local h = cam and cam.ViewportSize.Y or 1080
		s.Scale = math.clamp(h / 1080, 0.45, 1.4)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	return f
end

local function setText(label: TextLabel, text: string)
	label.Text = text
	local drop = label.Parent and label.Parent:FindFirstChild(label.Name .. "Drop")
	if drop and drop:IsA("TextLabel") then
		drop.Text = text
	end
end
Hud.setText = setText

local function pop(label: GuiObject)
	local s = label:FindFirstChildOfClass("UIScale") or K.new("UIScale", {}, label)
	s.Scale = 1.15
	TweenService:Create(s, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

----------------------------------------------------------------------------------------
-- stat rows (bottom-left)
----------------------------------------------------------------------------------------
local stats = fitFrame("Stats", Vector2.new(0, 1), UDim2.new(0, 160, 1, -18), Vector2.new(340, 220))
local function statRow(key: string, icon: string, y: number, pal: any)
	K.shadow(stats, key, 30, y, 290, 56, 16, 1)
	local f = K.rect(stats, key, 30, y, 290, 56, 16, 2, pal[3])
	K.ink(f, 4)
	local face = K.rect(f, "Face", 0, 0, 290, 51, 15, 2)
	K.grad(face, pal[1], pal[2])
	K.studs(face, Vector2.new(48, 48), 0.72, 15)
	K.sticker(stats, key .. "Icon", Icons.get(icon), 30, y + 26, 70, 4)
	Hud.rows[key] = K.text(f, "Value", "0", 160, 26, 30, 5)
end
statRow("Backpack", "backpack", 0, C.blue)
statRow("Power", "power", 72, C.orange)
statRow("Money", "cash", 144, C.green)
Hud.statsFrame = stats

----------------------------------------------------------------------------------------
-- Swing Power panel (MIN .. MAX slider, "Lands in")
----------------------------------------------------------------------------------------
local panel = fitFrame("SwingPowerPanel", Vector2.new(0, 1), UDim2.new(0, 540, 1, -18), Vector2.new(360, 150))
do
	K.shadow(panel, "Box", 0, 0, 360, 150, 16, 1)
	local box = K.rect(panel, "Box", 0, 0, 360, 150, 16, 2)
	K.ink(box, 4)
	K.studs(box, Vector2.new(50, 46), 0.8, 14, 2)
	K.text(box, "Title", "SWING POWER", 16, 22, 22, 5, C.orange[1], "left")
	Hud.rows.PowerMax = K.text(box, "Max", "0 MAX", 344, 22, 22, 5, Color3.new(1, 1, 1), "right")
	local track = K.rect(box, "Track", 60, 56, 240, 26, 13, 3)
	K.ink(track, 3)
	local fill = K.rect(track, "Fill", 0, 0, 240, 26, 13, 3)
	K.grad(fill, C.orange[1], C.orange[2])
	local knob = K.rect(track, "Knob", 228, -5, 36, 36, 18, 5, Color3.new(1, 1, 1))
	K.ink(knob, 3)
	K.text(box, "Min", "MIN", 30, 69, 16, 5, Color3.new(1, 1, 1))
	K.text(box, "MaxLabel", "MAX", 330, 69, 16, 5, Color3.new(1, 1, 1))
	Hud.rows.Lands = K.text(box, "Lands", "Lands in: SAVANNA", 180, 115, 22, 5, C.lime[1])
	local dragging = false
	local function setFrac(f: number, send: boolean)
		f = math.clamp(f, 0, 1)
		fill.Size = UDim2.fromOffset(math.max(26, 240 * f), 26)
		knob.Position = UDim2.fromOffset(240 * f - 18, -5)
		local v = Store.view
		if v then
			local w = MapConfig.world(P.landingWorld(v.swingPower * f))
			setText(Hud.rows.Lands, "Lands in: " .. string.upper(w.name))
		end
		if send then
			Remotes.event("SetSlider"):FireServer(f)
		end
	end
	Hud.setSlider = setFrac
	local function fromInput(x: number)
		local f = (x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		setFrac(f, false)
		return f
	end
	local lastF = 1
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lastF = fromInput(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			lastF = fromInput(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			Remotes.event("SetSlider"):FireServer(lastF)
		end
	end)
end

----------------------------------------------------------------------------------------
-- event crystal (bottom-right) with the countdown
----------------------------------------------------------------------------------------
local eventFrame = fitFrame("Event", Vector2.new(1, 1), UDim2.new(1, -18, 1, -18), Vector2.new(150, 170))
K.sticker(eventFrame, "Crystal", Icons.get("event"), 75, 70, 120, 4, true)
local eventTimer = K.text(eventFrame, "Timer", "2:48", 75, 150, 30, 5)
Hud.eventEndsAt = os.time() + 168 -- placeholder until events are wired (static per prompt 1)

----------------------------------------------------------------------------------------
-- friend badge and free-pet timer (top-left, under the Roblox menu buttons)
----------------------------------------------------------------------------------------
local top = fitFrame("TopLeft", Vector2.new(0, 0), UDim2.new(0, 160, 0, 8), Vector2.new(420, 150))
local friend = K.rect(top, "Friends", 0, 0, 330, 52, 14, 2, C.green[3])
K.ink(friend, 4)
local friendFace = K.rect(friend, "Face", 0, 0, 330, 47, 13, 2)
K.grad(friendFace, C.green[1], C.green[2])
K.studs(friendFace, Vector2.new(48, 48), 0.72, 13)
K.sticker(friend, "Icon", Icons.get("friends"), 10, 24, 56, 4)
Hud.rows.Friends = K.text(friend, "Text", "+0% MONEY", 180, 24, 22, 5)
friend.Visible = false

local freePet = K.rect(top, "FreePet", 0, 66, 330, 58, 14, 2, C.purple[3])
K.ink(freePet, 4)
local fpFace = K.rect(freePet, "Face", 0, 0, 330, 53, 13, 2)
K.grad(fpFace, C.purple[1], C.purple[2])
local fpFill = K.rect(fpFace, "Fill", 0, 0, 0, 53, 13, 2)
K.grad(fpFill, C.gold[1], C.gold[2])
K.sticker(freePet, "Icon", Icons.get("gift"), 10, 26, 60, 5)
Hud.rows.FreePet = K.text(freePet, "Text", "FREE PET 20:00", 180, 26, 24, 6)
local fpButton = K.button(freePet, "Claim", 0, 0, 330, 58, 14, C.gold, 7, { action = "claimFree" })
K.text(fpButton, "Label", "FREE PET! CLAIM", 165, 26, 26, 8)
fpButton.Visible = false
fpButton.Activated:Connect(function()
	Remotes.event("ClaimFreePet"):FireServer()
end)

----------------------------------------------------------------------------------------
-- updates
----------------------------------------------------------------------------------------
local lastMoney = 0
Store.watch(function(v)
	setText(Hud.rows.Backpack, v.backpackCount .. "/" .. v.backpackSize)
	setText(Hud.rows.Power, Format.number(v.swingPower))
	setText(Hud.rows.Money, Format.money(v.money))
	if v.money > lastMoney then
		pop(Hud.rows.Money)
	end
	lastMoney = v.money
	setText(Hud.rows.PowerMax, Format.number(v.swingPower) .. " MAX")
	if Hud.setSlider then
		Hud.setSlider(v.sliderFraction, false)
	end
	-- friends
	local f = v.friends
	friend.Visible = f.count > 0
	if f.count > 0 then
		setText(Hud.rows.Friends, string.format("+%d%% %s (%d friend%s)", math.floor(f.bonus * 100 + 0.5), string.upper(f.mode == "both" and "money+luck" or f.mode), f.count, f.count == 1 and "" or "s"))
	end
	-- free pet: fills with active play time, gold CLAIM at 20:00, gone for good after the claim
	local fp = v.freePet
	freePet.Visible = not fp.claimed
	if not fp.claimed then
		local frac = fp.needed > 0 and math.clamp(fp.seconds / fp.needed, 0, 1) or 1
		fpFill.Size = UDim2.fromOffset(330 * frac, 53)
		setText(Hud.rows.FreePet, "FREE PET " .. Format.clock(math.max(0, fp.needed - fp.seconds)))
		fpButton.Visible = frac >= 1
	end
end)

task.spawn(function()
	while true do
		local left = Hud.eventEndsAt - os.time()
		if left < 0 then
			Hud.eventEndsAt = os.time() + 168
			left = 168
		end
		setText(eventTimer, Format.clock(left))
		task.wait(1)
	end
end)

-- friend joined / left toast
Remotes.event("FriendBonus").OnClientEvent:Connect(function(count, bonus, mode, names, joined)
	if joined and names and #names > 0 then
		Windows.toast(string.format("%s joined! +%d%% %s", tostring(names[#names]), math.floor(E_PER_FRIEND * 100), string.upper(mode)), "money")
	end
end)

-- green +$ popups above the player's own pen every payout
Remotes.event("IncomeTick").OnClientEvent:Connect(function(amount)
	local penName = Players.LocalPlayer:GetAttribute("PenName")
	local map = workspace:FindFirstChild("Map")
	local pen = penName and map and map:FindFirstChild(penName, true)
	local root = pen and pen:IsA("Model") and pen.PrimaryPart
	if not root then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = root.CFrame * CFrame.new(math.random(-8, 8), 6, math.random(-6, 6))
	anchor.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 50)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 150
	bb.Parent = anchor
	K.text(bb, "Text", "+" .. Format.money(amount), 100, 25, 30, 5, C.lime[1])
	TweenService:Create(anchor, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { CFrame = anchor.CFrame * CFrame.new(0, 5, 0) }):Play()
	task.delay(1.2, function()
		anchor:Destroy()
	end)
end)

return Hud

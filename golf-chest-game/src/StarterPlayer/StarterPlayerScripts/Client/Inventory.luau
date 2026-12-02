-- Inventory: our own inventory bar and held pet (prompt 1, section 7.11). No Tools, no Roblox
-- backpack. 16 slots with live 3D pet icons; selecting a slot holds the pet (Holding panel and a
-- small hologram next to the character); a red circle under the cursor on your own pen floor
-- shows where it can go; click to place. Q, right click or X put it away.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ML = require(Shared.ModelLibrary)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Icons = require(Shared.Config.IconConfig)
local Store = require(script.Parent.Store)
local Windows = require(script.Parent.Windows)

local K = UI.kit
local C = UI.COLOR
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()

local Inventory = {}
Inventory.held = nil :: string?
Inventory.placed = Instance.new("BindableEvent")
Inventory.selected = Instance.new("BindableEvent")

local SLOTS, SLOT, GAP = 16, 78, 8

-- hover/press pop and click for buttons built outside a kit screen
local function wire(b: GuiButton, fn: () -> ())
	local pop = b:FindFirstChild("Pop") :: UIScale?
	local function to(v: number)
		if pop then
			TweenService:Create(pop, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = v }):Play()
		end
	end
	b.MouseEnter:Connect(function()
		to(1.06)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.94)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.06)
	end)
	b.Activated:Connect(fn)
end
Inventory.wire = wire

local function setLabel(label: TextLabel, text: string)
	label.Text = text
	local drop = label.Parent and label.Parent:FindFirstChild(label.Name .. "Drop")
	if drop and drop:IsA("TextLabel") then
		drop.Text = text
	end
end

local sortMode = "rarity"

local gui = Instance.new("ScreenGui")
gui.Name = "InventoryBar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

local barW = 8 * SLOT + 7 * GAP + 24
local root = K.new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(barW, 2 * SLOT + GAP + 24) }, gui)
local fit = K.new("UIScale", { Name = "Fit" }, root)
local function refit()
	local cam = workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	fit.Scale = math.clamp(math.min(vs.Y / 1080, vs.X / (barW + 900)), 0.45, 1.2)
end
refit()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
end

K.shadow(root, "Bar", 0, 0, barW, 2 * SLOT + GAP + 24, 16, 1)
local bar = K.rect(root, "Bar", 0, 0, barW, 2 * SLOT + GAP + 24, 16, 2, Color3.fromRGB(30, 30, 40))
bar.BackgroundTransparency = 0.15
K.ink(bar, 4)
local counter = K.text(root, "Counter", "0/16", 60, -16, 26, 6)
local sortBtn = K.button(root, "Sort", barW - 200, -38, 90, 40, 12, C.blue, 6, { action = "sort" })
K.text(sortBtn, "Label", "SORT", 45, 18, 20, 7)
local placeBtn = K.button(root, "PlaceRandom", barW - 100, -38, 100, 40, 12, C.lime, 6, { action = "place" })
K.text(placeBtn, "Label", "PLACE", 50, 18, 20, 7)
wire(sortBtn, function()
	sortMode = sortMode == "rarity" and "income" or "rarity"
	Windows.toast("SORT: " .. string.upper(sortMode), "info")
	Inventory.refresh()
end)
wire(placeBtn, function()
	if Inventory.held then
		Remotes.event("EquipAnimal"):FireServer(Inventory.held)
		Inventory.hold(nil)
	end
end)

local slotFrames = {}
for i = 1, SLOTS do
	local col = (i - 1) % 8
	local row = math.floor((i - 1) / 8)
	local x, y = 12 + col * (SLOT + GAP), 12 + row * (SLOT + GAP)
	local f = K.new("TextButton", { Name = "Slot" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(SLOT, SLOT), BackgroundColor3 = Color3.fromRGB(48, 48, 60), ZIndex = 3 }, bar)
	K.round(f, 12)
	local stroke = K.ink(f, 3, Color3.fromRGB(90, 90, 110))
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	K.new("UIScale", { Name = "Pop" }, f)
	local key = K.text(f, "Key", tostring(i % 10), 10, 10, 14, 6)
	key.Visible = i <= 10
	slotFrames[i] = f
	f.Activated:Connect(function()
		local uid = f:GetAttribute("Uid")
		if uid then
			Inventory.hold(Inventory.held ~= uid and uid or nil)
		end
	end)
end

----------------------------------------------------------------------------------------
-- Holding panel
----------------------------------------------------------------------------------------
local hold = K.new("Frame", { Name = "Holding", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -20), Size = UDim2.fromOffset(520, 170), Visible = false }, root)
K.shadow(hold, "Panel", 0, 0, 520, 170, 16, 1)
local hp = K.rect(hold, "Panel", 0, 0, 520, 170, 16, 2)
K.ink(hp, 4)
K.studs(hp, Vector2.new(50, 46), 0.8, 14, 2)
local holdIcon = K.new("Frame", { Name = "Icon", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(150, 150), ZIndex = 3 }, hp)
local holdName = K.text(hp, "PetName", "", 176, 24, 24, 5, Color3.new(1, 1, 1), "left")
local holdInfo = K.text(hp, "Info", "", 176, 58, 18, 5, C.gold[1], "left")
local holdIncome = K.text(hp, "Income", "", 176, 88, 20, 5, C.lime[1], "left")
local function holdButton(name: string, label: string, x: number, w: number, pal: any, action: string)
	local b = K.button(hp, name, x, 112, w, 46, 12, pal, 5, {})
	K.text(b, "Label", label, w / 2, 21, 22, 6)
	b:SetAttribute("HoldAction", action)
	return b
end
holdButton("Place", "PLACE", 176, 120, C.lime, "holdPlace")
holdButton("Sell", "SELL", 304, 100, C.red, "holdSell")
local lockBtn = holdButton("Lock", "LOCK", 412, 56, C.blue, "holdLock")
holdButton("Close", "X", 476, 36, C.red, "holdClose")
local holdActions = {
	holdPlace = function()
		if Inventory.held then
			Remotes.event("EquipAnimal"):FireServer(Inventory.held)
			Inventory.hold(nil)
		end
	end,
	holdSell = function()
		if Inventory.held then
			Remotes.event("SellAnimal"):FireServer(Inventory.held)
			Inventory.hold(nil)
		end
	end,
	holdLock = function()
		local p = Inventory.held and Store.pet(Inventory.held)
		if p then
			Remotes.event("LockAnimal"):FireServer(p.uid, not p.locked)
		end
	end,
	holdClose = function()
		Inventory.hold(nil)
	end,
}
for _, b in hp:GetChildren() do
	local action = b:GetAttribute("HoldAction")
	if action and b:IsA("GuiButton") then
		wire(b, holdActions[action])
	end
end

----------------------------------------------------------------------------------------
-- hologram next to the character + placement circle
----------------------------------------------------------------------------------------
local hologram: Model? = nil
local circle = ML.build("PlacementCircle", CFrame.new(0, -500, 0))
circle.Name = "LocalPlacementCircle"
circle.Parent = workspace
local circleVisible = false

local function setCircle(cf: CFrame?)
	if cf then
		circle:PivotTo(cf)
	elseif circleVisible then
		circle:PivotTo(CFrame.new(0, -500, 0))
	end
	circleVisible = cf ~= nil
end

local function clearHologram()
	if hologram then
		hologram:Destroy()
		hologram = nil
	end
end

local function variantOf(p: any)
	return { giant = p.giant, gold = p.gold, diamond = p.diamond }
end

function Inventory.hold(uid: string?)
	Inventory.held = uid
	clearHologram()
	hold.Visible = uid ~= nil
	Inventory.refresh()
	Inventory.selected:Fire(uid)
	if not uid then
		setCircle(nil)
		return
	end
	local p = Store.pet(uid)
	if not p then
		return
	end
	for _, c in holdIcon:GetChildren() do
		c:Destroy()
	end
	ML.petIcon(p.petId, variantOf(p)).Parent = holdIcon
	local words = p.variant ~= "" and (p.variant .. " ") or ""
	setLabel(holdName, words .. p.name)
	setLabel(holdInfo, string.format("%s  %.1f kg  %s", string.upper(p.rarity), p.weightKg, Format.odds(p.odds)))
	setLabel(holdIncome, Format.money(p.income) .. "/s")
	local lockLabel = lockBtn:FindFirstChild("Label")
	if lockLabel and lockLabel:IsA("TextLabel") then
		lockLabel.Text = p.locked and "🔒" or "LOCK"
	end
	-- small floating hologram
	local model = ML.makePet(p.petId, variantOf(p))
	model:ScaleTo(0.4)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.Transparency = math.max(d.Transparency, 0.35)
			d.Material = Enum.Material.ForceField
		end
	end
	model.Name = "HeldHologram"
	model.Parent = workspace
	hologram = model
end

local function myPenFloor(): BasePart?
	local penName = player:GetAttribute("PenName")
	local map = workspace:FindFirstChild("Map")
	local pen = penName and map and map:FindFirstChild(penName, true)
	local floor = pen and pen:FindFirstChild("PenFloor", true)
	return floor and floor:IsA("BasePart") and floor or nil
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function cursorOnPen(): Vector3?
	local floor = myPenFloor()
	if not floor then
		return nil
	end
	local v = Store.view
	if v and v.penCount >= v.penCapacity then
		return nil
	end
	rayParams.FilterDescendantsInstances = { floor }
	local cam = workspace.CurrentCamera
	local loc = UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(loc.X, loc.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, rayParams)
	return hit and hit.Position or nil
end

RunService.RenderStepped:Connect(function()
	if not Inventory.held then
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hologram and hrp and hrp:IsA("BasePart") then
		local t = os.clock()
		hologram:PivotTo(hrp.CFrame * CFrame.new(3, 1.5 + math.sin(t * 2) * 0.3, 0) * CFrame.Angles(0, t, 0))
	end
	local pos = cursorOnPen()
	setCircle(pos and CFrame.new(pos + Vector3.new(0, 0.1, 0)) or nil)
end)

local function shake(f: GuiObject)
	local base = f.Position
	for i = 1, 6 do
		f.Position = base + UDim2.fromOffset((i % 2 == 0) and 6 or -6, 0)
		task.wait(0.03)
	end
	f.Position = base
end

UserInputService.InputBegan:Connect(function(input, processed)
	if input.KeyCode == Enum.KeyCode.Q or input.UserInputType == Enum.UserInputType.MouseButton2 then
		if Inventory.held then
			Inventory.hold(nil)
		end
		return
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if Inventory.held then
			local pos = cursorOnPen()
			if pos then
				local uid = Inventory.held
				Remotes.event("PlaceAnimal"):FireServer(uid, pos)
				Inventory.placed:Fire(uid, pos)
				Inventory.hold(nil)
			elseif myPenFloor() then
				task.spawn(shake, hold)
			end
		end
		return
	end
	-- number keys 1..9, 0 select the first ten slots
	local n = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10 })[input.KeyCode]
	if n then
		local uid = slotFrames[n]:GetAttribute("Uid")
		if uid then
			Inventory.hold(Inventory.held ~= uid and uid or nil)
		end
	end
end)

----------------------------------------------------------------------------------------
-- slots from the server view
----------------------------------------------------------------------------------------
local iconCache: { [string]: ViewportFrame } = {}
local RARITY_PAL = { C.green, C.green, C.blue, C.hudPurple, C.gold, C.crimson, C.pink }

function Inventory.refresh()
	local v = Store.view
	if not v then
		return
	end
	local bag = {}
	for _, p in v.inventory do
		if not p.inPen then
			table.insert(bag, p)
		end
	end
	table.sort(bag, function(a, b)
		if sortMode == "income" then
			return a.income > b.income
		end
		if a.tier ~= b.tier then
			return a.tier > b.tier
		end
		return a.income > b.income
	end)
	setLabel(counter, #bag .. "/" .. v.backpackSize)
	local alive = {}
	for i = 1, SLOTS do
		local f = slotFrames[i]
		local p = bag[i]
		-- lihfolk-ignore: findfirstchild-chain (every slot is built with its UIStroke above)
		local stroke = f:FindFirstChildOfClass("UIStroke") :: UIStroke
		for _, c in f:GetChildren() do
			if c:IsA("ViewportFrame") or c.Name == "Info" or c.Name == "New" or c.Name == "Lock" or c.Name == "InfoDrop" then
				c.Parent = nil
			end
		end
		if p then
			f:SetAttribute("Uid", p.uid)
			alive[p.uid] = true
			local icon = iconCache[p.uid]
			if not icon then
				icon = ML.petIcon(p.petId, variantOf(p))
				icon.ZIndex = 4
				iconCache[p.uid] = icon
			end
			icon.Size = UDim2.fromScale(1, 0.8)
			icon.Parent = f
			local pal = RARITY_PAL[math.min(p.tier, #RARITY_PAL)]
			f.BackgroundColor3 = pal[2]:Lerp(Color3.new(0, 0, 0), 0.35)
			stroke.Color = Inventory.held == p.uid and Color3.fromHex("FFE600") or pal[1]
			stroke.Thickness = Inventory.held == p.uid and 5 or 3
			K.text(f, "Info", Format.money(p.income) .. "/s", SLOT / 2, SLOT - 10, 12, 6, C.lime[1])
			if p.new then
				local tag = K.rect(f, "New", SLOT - 34, -8, 40, 20, 6, 7, C.lime[2])
				K.ink(tag, 2)
				K.text(tag, "Text", "NEW", 20, 9, 12, 8)
			end
			if p.locked then
				K.text(f, "Lock", "🔒", SLOT - 12, 12, 16, 7)
			end
		else
			f:SetAttribute("Uid", nil)
			f.BackgroundColor3 = Color3.fromRGB(48, 48, 60)
			stroke.Color = Color3.fromRGB(90, 90, 110)
			stroke.Thickness = 3
		end
	end
	for uid, icon in iconCache do
		if not alive[uid] then
			icon:Destroy()
			iconCache[uid] = nil
		end
	end
	if Inventory.held and not alive[Inventory.held] then
		Inventory.hold(nil)
	end
end

function Inventory.slotFor(uid: string): GuiObject?
	for _, f in slotFrames do
		if f:GetAttribute("Uid") == uid then
			return f
		end
	end
	return nil
end
Inventory.slots = slotFrames
Inventory.gui = gui

Store.watch(function()
	Inventory.refresh()
end)

return Inventory

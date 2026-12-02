-- Interact: what happens at each interactive model (tag Interactable, attribute Action).
--   Sell -> Sell window, OpenChestShop -> Treasure Chest Shop, OpenDaily -> Daily Reward,
--   Practice -> start practice (also by stepping on the tee pad), Swing -> aim and swing,
--   OpenEvent / OpenAdvent -> static for now (prompt 1: wired up later).
-- PHASE 2 SWING: a simple vertical meter and a reveal card. Phase 4 replaces it with the full
-- cutscene (02_animation_prompt); the server side stays the same (RequestSwing -> SwingResult).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local ML = require(Shared.ModelLibrary)
local Format = require(Shared.Format)
local MapConfig = require(Shared.Config.MapConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Icons = require(Shared.Config.IconConfig)
local Store = require(script.Parent.Store)
local Windows = require(script.Parent.Windows)
local Inventory = require(script.Parent.Inventory)
local PracticeUI = require(script.Parent.PracticeUI)

local K = UI.kit
local C = UI.COLOR
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local Interact = {}
Interact.swung = Instance.new("BindableEvent")

local function actionOf(prompt: ProximityPrompt): string?
	local p: Instance? = prompt.Parent
	while p and p ~= workspace do
		local a = p:GetAttribute("Action")
		if a then
			return a
		end
		p = p.Parent
	end
	return nil
end

----------------------------------------------------------------------------------------
-- aim meter (simple): marker ping-pongs, tap to swing; top zone (19+) is PERFECT
----------------------------------------------------------------------------------------
local aiming = false
local aimGui = Instance.new("ScreenGui")
aimGui.Name = "AimMeter"
aimGui.ResetOnSpawn = false
aimGui.DisplayOrder = 20
aimGui.Enabled = false
aimGui.IgnoreGuiInset = true
aimGui.Parent = pg
local meter = K.new("Frame", { Name = "Meter", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 40, 0.5, 0), Size = UDim2.fromOffset(90, 460) }, aimGui)
local tube = K.rect(meter, "Tube", 0, 0, 90, 460, 45, 2, Color3.fromRGB(40, 40, 50))
K.ink(tube, 6)
local grad = K.new("Frame", { Name = "Colors", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(66, 436), ZIndex = 3 }, tube)
K.round(grad, 33)
K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("2BE000")), ColorSequenceKeypoint.new(0.45, Color3.fromHex("FFE600")), ColorSequenceKeypoint.new(0.75, Color3.fromHex("FF8A00")), ColorSequenceKeypoint.new(1, Color3.fromHex("FF1F2A")) }) }, grad)
local marker = K.rect(meter, "Marker", -14, 220, 118, 14, 7, 5, Color3.new(1, 1, 1))
K.ink(marker, 3)
local valueLabel = K.text(meter, "Value", "+0", 130, 220, 40, 6, Color3.new(1, 1, 1), "left")
local tapLabel = K.text(aimGui, "Tap", "TAP TO SWING!", 0, 0, 44, 6)
tapLabel.AnchorPoint = Vector2.new(0.5, 0.5)
tapLabel.Position = UDim2.fromScale(0.5, 0.8)
-- Luck Hit badge (top right): a button that sells one Luck Hit; text from the real multiplier
local luck = K.button(aimGui, "LuckHit", 0, 0, 220, 110, 20, C.purple, 7, {})
luck.AnchorPoint = Vector2.new(1, 0)
luck.Position = UDim2.new(1, -30, 0, 30)
K.sticker(luck, "Icon", Icons.get("luck"), 46, 50, 70, 8)
local luckText = K.text(luck, "Mult", ProductConfig.LuckHit.luckMultiplier .. "x", 150, 34, 40, 8, C.lime[1])
K.text(luck, "Word", "LUCK", 150, 74, 26, 8)
local luckPrice = K.text(luck, "Price", K.ROBUX .. " " .. ProductConfig.LuckHit.priceFallback, 110, 104, 18, 9)
local _ = luckText
Inventory.wire(luck, function()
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

local function startAim()
	local v = Store.view
	if aiming or not v then
		return
	end
	if v.backpackCount >= v.backpackSize then
		Windows.toast("FULL - PLACE OR SELL A PET", "error")
		return
	end
	aiming = true
	aimGui.Enabled = true
	local t0 = os.clock()
	local speed = (v.tutorial and not v.tutorial.done and v.tutorial.step == 3) and 0.5 or 1 -- tutorial: half speed
	local value = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = ((os.clock() - t0) * speed) % 2
		local f = t < 1 and t or 2 - t -- 0..1 ping-pong, 1 s per travel
		value = math.floor(f * 20 + 0.5)
		marker.Position = UDim2.fromOffset(-14, 446 - f * 432 - 7)
		valueLabel.Position = UDim2.fromOffset(130, 446 - f * 432)
		valueLabel.Text = "+" .. value .. " POWER"
	end)
	local tapConn
	tapConn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space then
			conn:Disconnect()
			tapConn:Disconnect()
			if value >= 19 then
				Windows.toast("PERFECT! +" .. value .. " POWER", "money")
			end
			Remotes.event("RequestSwing"):FireServer(v.sliderFraction, value)
			Interact.swung:Fire()
			task.delay(0.4, function()
				aimGui.Enabled = false
				aiming = false
			end)
		end
	end)
end
Interact.startAim = startAim

----------------------------------------------------------------------------------------
-- reveal card (simple): name, income and odds, then the pet flies into the inventory bar
----------------------------------------------------------------------------------------
Remotes.event("SwingResult").OnClientEvent:Connect(function(result)
	if type(result) ~= "table" or type(result.pet) ~= "table" then
		return
	end
	local p = result.pet.uid and Store.pet(result.pet.uid)
	local name = (result.pet.name or (p and p.name) or "Pet")
	local words = {}
	local v = result.pet.variant or {}
	if v.giant then
		table.insert(words, "GIANT")
	end
	if v.diamond then
		table.insert(words, "DIAMOND")
	elseif v.gold then
		table.insert(words, "GOLD")
	end
	table.insert(words, string.upper(name))
	local card = Instance.new("ScreenGui")
	card.Name = "Reveal"
	card.DisplayOrder = 30
	card.IgnoreGuiInset = true
	card.Parent = pg
	local holder = K.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(0, 0) }, card)
	local sc = K.new("UIScale", {}, holder)
	sc.Scale = 0.9
	K.rays(holder, 0, -140, 320, 2, C.gold[1])
	-- the real 3D pet in the card
	local petView = ML.petIcon(result.pet.id or 1, result.pet.variant or {}, { size = UDim2.fromOffset(260, 260) })
	petView.AnchorPoint = Vector2.new(0.5, 0.5)
	petView.Position = UDim2.fromOffset(0, -150)
	petView.ZIndex = 4
	petView.Parent = holder
	K.text(holder, "Name", table.concat(words, " "), 0, 0, 60, 5)
	local world = MapConfig.world(result.worldIndex or 1)
	local income = result.pet.incomePerSec or (p and p.income) or 0
	local pill = K.rect(holder, "Income", -260, 50, 300, 60, 30, 4, Color3.new(1, 1, 1))
	K.ink(pill, 4)
	K.text(pill, "Text", Format.money(income) .. "/s", 150, 30, 32, 5, Color3.fromRGB(30, 30, 40))
	local odds = K.rect(holder, "Odds", 60, 50, 200, 60, 30, 4, Color3.new(1, 1, 1))
	K.ink(odds, 4)
	K.text(odds, "Text", string.upper(Format.odds(result.oddsDenominator or 1)), 100, 30, 24, 5, Color3.fromRGB(30, 30, 40))
	K.text(holder, "World", string.upper(world.name) .. " " .. world.icon, 0, 140, 26, 5, C.lime[1])
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.5, function()
		-- fly to the inventory slot
		local slot = result.pet.uid and Inventory.slotFor(result.pet.uid)
		if slot then
			local target = slot.AbsolutePosition + slot.AbsoluteSize / 2
			TweenService:Create(holder, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(target.X, target.Y + 36) }):Play()
			TweenService:Create(sc, TweenInfo.new(0.5), { Scale = 0.1 }):Play()
			task.wait(0.5)
			local pop = slot:FindFirstChild("Pop")
			if pop and pop:IsA("UIScale") then
				pop.Scale = 1.3
				TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end
		card:Destroy()
	end)
end)

----------------------------------------------------------------------------------------
-- prompts and the tee pad
----------------------------------------------------------------------------------------
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player then
		return
	end
	local action = actionOf(prompt)
	if action == "Sell" then
		Windows.show("Sell", true)
	elseif action == "OpenChestShop" then
		Windows.show("ChestShop", true)
	elseif action == "OpenDaily" then
		Windows.show("Daily", true)
	elseif action == "Practice" then
		Remotes.event("PracticeStart"):FireServer()
	elseif action == "Swing" then
		startAim()
	elseif action == "OpenEvent" then
		Windows.toast("FREEZE EVENT - COMING SOON", "info")
	elseif action == "OpenAdvent" then
		Windows.toast("ADVENT CALENDAR OPENS SOON", "info")
	end
end)

-- stepping on the tee spot starts the practice
task.spawn(function()
	local map = workspace:WaitForChild("Map", 60)
	local st = map and map:WaitForChild("Hub", 30)
	local props = st and st:WaitForChild("Props", 30)
	local station = props and props:WaitForChild("GolfPracticeStation", 30)
	local tee = station and station:WaitForChild("TeeSpot", 30)
	local pad = tee and tee:WaitForChild("PromptPart", 30)
	if pad and pad:IsA("BasePart") then
		pad.Touched:Connect(function(hit)
			local char = player.Character
			if char and hit:IsDescendantOf(char) and not PracticeUI.active then
				Remotes.event("PracticeStart"):FireServer()
			end
		end)
	end
end)

return Interact

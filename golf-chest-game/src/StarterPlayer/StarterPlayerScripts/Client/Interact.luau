-- Interact: what happens at each interactive model (tag Interactable, attribute Action).
--   Sell -> Sell window, OpenChestShop -> Treasure Chest Shop, OpenDaily -> Daily Reward,
--   Practice -> start practice (also by stepping on the tee pad), Swing -> SwingCinematic,
--   OpenEvent / OpenAdvent -> static for now (prompt 1: wired up later).
-- Free pets (start / daily7) play the gift box (prompt 2, section 10.4); rare ones (1 in 10,000
-- or rarer) play the full black-chest sequence instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ML = require(Shared.ModelLibrary)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Cfg = require(Shared.Config.SwingConfig)
local Windows = require(script.Parent.Windows)
local PracticeUI = require(script.Parent.PracticeUI)
local SwingCinematic = require(script.Parent.SwingCinematic)
local GameSounds = require(script.Parent.GameSounds)

local K = UI.kit
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local Interact = {}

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
-- free pet: a golden gift drops from the sky next to the player and opens (about 5 s)
----------------------------------------------------------------------------------------
local function freePet(result: any)
	if (result.oddsDenominator or 0) >= Cfg.freePetBlackChestFrom then
		SwingCinematic.playResult(result, false)
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		SwingCinematic.flyToSlot(result.pet.uid, result.pet.id, result.pet.variant)
		return
	end
	local at = (hrp.CFrame * CFrame.new(5, -3, -3)).Position
	local box = ML.build("FreePetGiftBox", CFrame.new(at))
	box.Parent = workspace
	local landed = false
	GameSounds.play("GiftWhistle")
	ML.dropGift(box, Vector3.new(at.X, at.Y, at.Z), function()
		landed = true
	end)
	local t0 = os.clock()
	while not landed and os.clock() - t0 < 2 do
		task.wait()
	end
	GameSounds.play("ChestThud")
	task.wait(0.3)
	GameSounds.play("GiftOpen")
	ML.openGift(box)
	task.wait(0.6)
	-- the pet pops out (60 % strength), then a short reveal card
	local pet = ML.makePet(result.pet.id, result.pet.variant or {})
	local scale0 = pet:GetScale()
	local _, size = pet:GetBoundingBox()
	pet:PivotTo(CFrame.new(at + Vector3.new(0, size.Y / 2 + 4, 0)))
	pet.Parent = workspace
	GameSounds.play("PetPop")
	pet:ScaleTo(scale0 * 0.1)
	for i = 1, 10 do
		pet:ScaleTo(scale0 * (i / 10))
		task.wait(0.02)
	end
	local card = Instance.new("ScreenGui")
	card.Name = "FreePetReveal"
	card.DisplayOrder = 30
	card.IgnoreGuiInset = true
	card.Parent = pg
	local holder = K.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromOffset(0, 0) }, card)
	local v = result.pet.variant or {}
	local words = (v.giant and "GIANT " or "") .. (v.diamond and "DIAMOND " or (v.gold and "GOLD " or ""))
	K.text(holder, "Title", result.source == "daily7" and "DAY 7 PET!" or "FREE PET!", 0, -70, 40, 5, UI.COLOR.gold[1])
	K.text(holder, "Name", words .. string.upper(result.pet.name or "PET"), 0, 0, 56, 5)
	K.text(holder, "Odds", string.upper(Format.odds(result.oddsDenominator or 1)), 0, 56, 26, 5)
	local tapped = false
	local conn = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			tapped = true
		end
	end)
	local t1 = os.clock()
	while os.clock() - t1 < 2.2 and not tapped do
		task.wait()
	end
	conn:Disconnect()
	card:Destroy()
	box:Destroy()
	pet:Destroy()
	SwingCinematic.flyToSlot(result.pet.uid, result.pet.id, result.pet.variant)
end

Remotes.event("SwingResult").OnClientEvent:Connect(function(result)
	if type(result) == "table" and type(result.pet) == "table" and (result.source == "start" or result.source == "daily7") then
		task.spawn(freePet, result)
	end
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
		task.spawn(SwingCinematic.begin)
	elseif action == "OpenEvent" then
		Windows.toast("FREEZE EVENT - COMING SOON", "info")
	elseif action == "OpenAdvent" then
		Windows.toast("ADVENT CALENDAR OPENS SOON", "info")
	end
end)

-- stepping on the tee spot starts the practice
task.spawn(function()
	local map = workspace:WaitForChild("Map", 60)
	local hub = map and map:WaitForChild("Hub", 30)
	local props = hub and hub:WaitForChild("Props", 30)
	local station = props and props:WaitForChild("GolfPracticeStation", 30)
	local tee = station and station:WaitForChild("TeeSpot", 30)
	local pad = tee and tee:WaitForChild("PromptPart", 30)
	if pad and pad:IsA("BasePart") then
		pad.Touched:Connect(function(hit)
			local char = player.Character
			if char and hit:IsDescendantOf(char) and not PracticeUI.active and not SwingCinematic.playing then
				Remotes.event("PracticeStart"):FireServer()
			end
		end)
	end
end)

local _ = TweenService
return Interact

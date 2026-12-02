-- ClientMain: starts every client module. The client only shows and asks; the server decides.

local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- our own inventory: hide Roblox's backpack (retry until the core GUI is ready)
task.spawn(function()
	for _ = 1, 30 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

local Client = script.Parent:WaitForChild("Client")
require(Client.GameSounds).start()
local Store = require(Client.Store)
local Windows = require(Client.Windows)
Windows.start()
require(Client.Hud)
require(Client.Inventory)
local PracticeUI = require(Client.PracticeUI)
require(Client.PracticeCinematic)
require(Client.SwingCinematic)
require(Client.Interact)
require(Client.Roaming)
require(Client.Tutorial)
require(Client.DebugPanel) -- Studio only

-- "your pets make $x per hour while you are offline" tips (prompt 1, section 7.8)
local OfflineConfig = require(ReplicatedStorage.Shared.Config.OfflineConfig)
local Format = require(ReplicatedStorage.Shared.Format)
local function tip()
	local v = Store.view
	if v and v.offlinePerHour > 0 and not PracticeUI.active then
		Windows.toast("Your pets make " .. Format.money(v.offlinePerHour) .. " per hour while you are offline!", "money")
	end
end
Windows.offlineClaimed.Event:Connect(function()
	if math.random() < OfflineConfig.tipAfterWelcomeChance then
		task.delay(1, tip)
	end
end)
task.spawn(function()
	while true do
		task.wait(OfflineConfig.tipEveryMinutes * 60)
		if math.random() < OfflineConfig.tipChance then
			tip()
		end
	end
end)

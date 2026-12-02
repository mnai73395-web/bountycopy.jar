-- Main: builds the map (if the place has none baked in), starts every service and handles
-- player join and leave. Server decides, client shows.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Server = script.Parent:WaitForChild("Server")
require(ReplicatedStorage.Shared.Remotes) -- create the remotes first

-- Workspace.MapPreview is only a picture of the map for Edit mode; the working map is built now
local preview = workspace:FindFirstChild("MapPreview")
if preview then
	preview:Destroy()
end

local MapBuilder = require(Server.MapBuilder)
if not workspace:FindFirstChild("Map") then
	local t0 = os.clock()
	MapBuilder.build()
	print(string.format("[Main] map built in %.1f s", os.clock() - t0))
else
	MapBuilder.applyLighting()
end

local DataService = require(Server.DataService)
local State = require(Server.State)
local PenService = require(Server.PenService)
local Economy = require(Server.Economy)
local Practice = require(Server.Practice)
local Engagement = require(Server.Engagement)
local Offline = require(Server.Offline)
local Products = require(Server.Products)
local Swing = require(Server.LuckySystem)
Swing.State = State
local Tutorial = require(Server.Tutorial)

Engagement.rollFreePet = Swing.rollFreePet
Engagement.payload = Swing.freePetPayload
Tutorial.bind(Practice, Swing)
Economy.onPlaced.Event:Connect(function(player)
	Tutorial.onPlaced(player)
end)
Economy.onIncome.Event:Connect(function(player)
	Tutorial.onIncome(player)
end)

local function saveNow(player: Player, release: boolean?)
	local data = State.get(player)
	if data then
		Offline.snapshot(player)
		DataService.save(player.UserId, data, release)
	end
end
Products.saveNow = function(player)
	task.spawn(saveNow, player)
end
-- a new pet is saved within a few seconds, so leaving during the cutscene cannot lose it
local saveQueued: { [Player]: boolean } = {}
Swing.saveSoon = function(player)
	if saveQueued[player] then
		return
	end
	saveQueued[player] = true
	task.delay(2, function()
		saveQueued[player] = nil
		if player.Parent then
			saveNow(player)
		end
	end)
end

local function onJoin(player: Player)
	local data, err = DataService.load(player.UserId)
	if not data then
		player:Kick(err or "Could not load your data.")
		return
	end
	if not player.Parent then
		DataService.save(player.UserId, data, true) -- left while loading: release the lock
		return
	end
	State.profiles[player] = data
	State.sess(player)
	PenService.assign(player)
	Products.refreshPasses(player)
	Offline.onJoin(player)
	Engagement.recomputeFriends()
	-- pets that stood in the pen appear again at random spots (positions are not saved)
	local pending = table.clone(data.pen)
	table.clear(data.pen)
	for _, uid in pending do
		Economy.equip(player, uid)
	end
	State.dirty(player)
	Tutorial.send(player)
	player:SetAttribute("Loaded", true)
end

Players.PlayerAdded:Connect(onJoin)
for _, p in Players:GetPlayers() do
	task.spawn(onJoin, p)
end

Players.PlayerRemoving:Connect(function(player)
	saveNow(player, true)
	State.cleanup(player)
end)

-- autosave and offline snapshot every 60 s
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in Players:GetPlayers() do
			task.spawn(saveNow, player)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() and DataService.isMemoryOnly() then
		return
	end
	local threads = {}
	for _, player in Players:GetPlayers() do
		table.insert(threads, task.spawn(saveNow, player, true))
	end
	task.wait(3)
end)

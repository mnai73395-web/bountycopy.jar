-- Remotes: the one remote layer between the GUI and the server (prompt 1, section 7.3).
-- The server creates them; clients wait for them. The client only asks; the server decides.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENTS = {
	-- server -> client
	"StateChanged", "PracticeHit", "PracticeState", "BoostOffer", "BoostState", "FriendBonus",
	"Toast", "Announcement", "OfflineInfo", "SwingResult", "PetPlaced", "TutorialState", "IncomeTick",
	-- client -> server
	"EquipAnimal", "PlaceAnimal", "PickUpAnimal", "SellAnimal", "SellAll", "EquipBest", "LockAnimal",
	"BuyChest", "EquipChest", "PracticeStart", "PracticeStop", "BoostClick", "ClaimDaily", "ClaimFreePet",
	"ClaimOffline", "BuyLuckHit", "BuyProduct", "SetSlider", "RequestSwing", "TutorialAction", "SkipTutorial", "Activity",
}
local FUNCTIONS = { "GetState" }

local Remotes = {}

local folder = ReplicatedStorage:FindFirstChild("Remotes")
if RunService:IsServer() then
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in EVENTS do
		if not folder:FindFirstChild(name) then
			local e = Instance.new("RemoteEvent")
			e.Name = name
			e.Parent = folder
		end
	end
	for _, name in FUNCTIONS do
		if not folder:FindFirstChild(name) then
			local f = Instance.new("RemoteFunction")
			f.Name = name
			f.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Remotes.func(name: string): RemoteFunction
	return folder:WaitForChild(name) :: RemoteFunction
end

return Remotes

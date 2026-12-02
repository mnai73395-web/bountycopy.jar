-- ModelShowcase (prompt 4, section 0): builds every model once on a grid with a floating name,
-- on a plain studded baseplate, so all models can be checked at once. Press Play in Studio.
-- Set ENABLED to false once the real map (prompt 1) is built.

local ENABLED = false -- the real map is built by Main now; set true to see every model on a grid
local INCLUDE_WORLD_KITS = true

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

if not ENABLED then
	return
end

local ModelLibrary = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModelLibrary"))
local Build = ModelLibrary.Build

-- ground and spawn (only if the place has none)
if not workspace:FindFirstChild("ShowcaseGround") then
	local ground = Build.brick(Vector3.new(420, 2, 1500), Color3.fromHex("#8E9099"), CFrame.new(120, -1, 680), workspace, { name = "ShowcaseGround" })
	ground.Locked = true
end
if not workspace:FindFirstChildWhichIsA("SpawnLocation", true) then
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(120, 0.5, -40)
	spawn.Neutral = true
	spawn.Parent = workspace
end

-- bright daytime look with a soft bloom (the real map sets its own lighting in prompt 1)
Lighting.ClockTime = 14
Lighting.Brightness = 2.5
Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
if not Lighting:FindFirstChildOfClass("BloomEffect") then
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 24
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
end

ModelLibrary.buildShowcase(workspace, { includeKits = INCLUDE_WORLD_KITS })

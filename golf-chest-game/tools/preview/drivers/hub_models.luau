local ML = require(game.ReplicatedStorage.Shared.ModelLibrary)
local Build = ML.Build
local P = ML.Palette
local list = {}
local function add(name, cf, opts) local m = ML.build(name, cf, opts) table.insert(list, {model = m}) return m end
add("EventFreezeCapsule", CFrame.new(-34, 0, 18))
add("AdventCalendarHouse", CFrame.new(-10, 0, 18))
add("VoxelTree", CFrame.new(10, 0, 22))
add("RockCluster", CFrame.new(16, 0, 16), {seed = 4})
add("VoxelTree", CFrame.new(22, 0, 20), {seed = 8})
add("LampPost", CFrame.new(27, 0, 16))
add("WorldEntranceBillboard", CFrame.new(40, 0, 24))
add("GolfTreasureChest", CFrame.new(-36, 0, -6) * CFrame.Angles(0, math.rad(200), 0))
add("SellStall", CFrame.new(-18, 0, -4) * CFrame.Angles(0, math.rad(180), 0))
add("TreasureChestShop", CFrame.new(2, 0, -4) * CFrame.Angles(0, math.rad(180), 0))
add("PetPen", CFrame.new(28, 0, -2), {width = 18, depth = 14, fence = "blue", owner = "PetPen"})
table.insert(list, {model = Build.checker(Vector3.new(110, 1, 70), Color3.fromHex("#8E9099"), Color3.fromHex("#83858E"), 4, CFrame.new(0, -0.5, 4), nil)})
__dumpModels(list)
__flush()

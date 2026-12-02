local MapBuilder = require(game.ServerScriptService.Server.MapBuilder)
local map = Instance.new("Folder")
map.Name = "Map"
local which = __WHICH or "hub"
if which == "hub" or which == "all" then MapBuilder.buildHub(map) end
if which == "lane" or which == "all" then MapBuilder.buildLane(map) end
local n = 0
for _, d in map:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
print("map parts", n)
local list = {}
for _, c in map:GetChildren() do table.insert(list, {model = c}) end
__dumpModels(list)
__flush()

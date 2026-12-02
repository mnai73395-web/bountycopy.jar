local MapBuilder = require(game.ServerScriptService.Server.MapBuilder)
local map = Instance.new("Folder")
MapBuilder.buildLane(map)
local seg = map.Lane["01_Savanna"]
for _, w in seg:GetChildren() do
  if w.Name == "Wall" then
    local dirt = w:FindFirstChild("Dirt")
    local tile = w:FindFirstChild("Tile")
    local drip = w:FindFirstChild("Drip")
    print(string.format("wall dirt x=%.1f  tile x=%.1f  drip x=%.1f", dirt.Position.X, tile.Position.X, drip and drip.Position.X or 0))
  end
end
local hubmap = Instance.new("Folder")
MapBuilder.buildHub(hubmap)
for _, w in hubmap.Hub.RingWall:GetChildren() do
  if w.Name == "Wall" then
    local dirt = w:FindFirstChild("Dirt"); local tile = w:FindFirstChild("Tile")
    print(string.format("ring dirt (%.0f,%.0f) tile (%.0f,%.0f)", dirt.Position.X, dirt.Position.Z, tile.Position.X, tile.Position.Z))
  end
end

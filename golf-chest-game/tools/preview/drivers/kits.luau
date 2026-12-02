local ML = require(game.ReplicatedStorage.Shared.ModelLibrary)
local list = {}
local x = 0
local row = 0
for wi, world in ML.WorldKits.Order do
  local k = 0
  for _, prop in ML.worldKit(world) do
    local m = prop.build(CFrame.new(k * 30, 0, wi * 34), k + 1)
    table.insert(list, {model = m})
    k += 1
  end
end
local ground = ML.Build.checker(Vector3.new(260, 1, 520), Color3.fromHex("#63DD5F"), Color3.fromHex("#48C952"), 16, CFrame.new(100, -0.5, 255), nil)
table.insert(list, {model = ground})
__dumpModels(list)
__flush()

local ModelLibrary = require(game.ReplicatedStorage.Shared.ModelLibrary)
local folder = ModelLibrary.buildShowcase(workspace, { includeKits = (__INCLUDE_KITS ~= false) })
local list = {}
for _, m in folder:GetChildren() do
  table.insert(list, { model = m })
end
__dumpModels(list)
__flush()

local ML = require(game.ReplicatedStorage.Shared.ModelLibrary)
local Catalog = require(game.ReplicatedStorage.Shared.PetCatalog)
local seen, list, i = {}, {}, 0
for _, pet in Catalog.pets do
  if not seen[pet.archetype] then
    seen[pet.archetype] = true
    local v = {}
    if i == 3 then v = {gold = true} elseif i == 7 then v = {diamond = true} end
    local m = ML.makePet(pet.id, v)
    m:PivotTo(CFrame.new((i % 7) * 11, m:GetExtentsSize().Y / 2, math.floor(i / 7) * 12))
    local _, size = m:GetBoundingBox()
    print(string.format("%-10s %-22s h=%.1f", pet.archetype, pet.name, size.Y))
    table.insert(list, {model = m})
    i += 1
  end
end
local giant = ML.makePet(1, {giant = true})
giant:PivotTo(CFrame.new(80, 0, 20))
table.insert(list, {model = giant})
__dumpModels(list)
__flush()

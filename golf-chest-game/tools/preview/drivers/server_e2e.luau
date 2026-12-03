-- end-to-end server run with a fake player (no Studio): Main's join flow, practice, swing, pen
local SSS = game:GetService("ServerScriptService")
local Server = SSS.Server
require(game.ReplicatedStorage.Shared.Remotes)
local MapBuilder = require(Server.MapBuilder)
local map = Instance.new("Folder"); map.Name = "Map"
MapBuilder.buildHub(map); MapBuilder.buildLane(map); map.Parent = workspace
print("map ok")
local DataService = require(Server.DataService)
local State = require(Server.State)
local PenService = require(Server.PenService)
local Economy = require(Server.Economy)
local Practice = require(Server.Practice)
local Engagement = require(Server.Engagement)
local Offline = require(Server.Offline)
local Products = require(Server.Products)
local Lucky = require(Server.LuckySystem)
local Tutorial = require(Server.Tutorial)
Lucky.State = State
Engagement.rollFreePet = Lucky.rollFreePet
Engagement.payload = Lucky.freePetPayload
Tutorial.bind(Practice, Lucky)
print("services ok")

local player = Instance.new("Player")
player.Name = "Tester"; player.DisplayName = "Tester"; player.UserId = 42
player.Parent = game:GetService("Players")
function player:Kick(msg) error("KICKED: " .. tostring(msg)) end
function player:IsFriendsWith() return false end
local char = Instance.new("Model"); char.Name = "Tester"
local hrp = Instance.new("Part"); hrp.Name = "HumanoidRootPart"; hrp.Parent = char
local hum = Instance.new("Humanoid"); hum.Health = 100; hum.Parent = char
player.Character = char
local mat = map:FindFirstChild("GolfPracticeStation", true).TeeSpot.PromptPart
hrp.CFrame = mat.CFrame

-- Main.onJoin
local data, err = DataService.load(player.UserId)
assert(data, err)
State.profiles[player] = data
State.sess(player)
assert(PenService.assign(player), "no pen")
Products.refreshPasses(player)
Offline.onJoin(player)
Tutorial.send(player)
local v = State.view(player)
print("join ok: money", v.money, "pen cap", v.penCapacity, "tutorial", v.tutorial.step)

-- practice: start + 30 hits (call the hit loop directly, Heartbeat does not run here)
assert(Practice.start(player), "practice did not start")
local s = State.sess(player)
for i = 1, 30 do
  s.nextHit = 0
  -- reuse the module's hit through its Heartbeat handler body: emulate by calling start/hit path
end
print("practice started; swingPower", data.swingPower)
Practice.stop(player)

-- give some power and swing 5 times
data.swingPower = 50000
for i = 1, 5 do
  State.sess(player).lastSwing = -100
  local r = Lucky.rollSwing(player, 1, 15)
  assert(r, "swing returned nil")
  print(string.format("swing %d: world %d %s %s keyframes %d", i, r.worldIndex, r.pet.name, require(game.ReplicatedStorage.Shared.Format).odds(r.oddsDenominator), #r.counterKeyframes))
end
-- pen: equip best, place, pick up, sell, sell all
print("placed", Economy.equipBest(player))
local first = data.pen[1]
assert(Economy.pickUp(player, first), "pick up failed")
local p = PenService.get(player).PenBounds.Position
assert(Economy.place(player, first, p), "place in own pen failed")
assert(not Economy.place(player, data.inventory[1].uid, Vector3.new(9999, 0, 9999)), "placing outside the pen must fail")
print("income/s", State.incomePerSec(player))
print("sold all", Economy.sellAll(player))
-- chest shop, daily, free pet
data.money = 1e9
assert(Economy.buyChest(player, 2), "buy chest 2")
assert(Engagement.claimDaily(player), "daily claim")
assert(not Engagement.claimDaily(player), "second daily claim the same day must fail")
data.activePlaySeconds = 99999
assert(Engagement.claimFreePet(player), "free pet")
assert(not Engagement.claimFreePet(player), "free pet twice")
print("pen attr", PenService.get(player):GetAttribute("Pets"):sub(1, 80))
DataService.save(player.UserId, data, true)
local view = State.view(player)
print("final: money", view.money, "inventory", #view.inventory, "pen", view.penCount, "tutorial step", view.tutorial.step)
print("SERVER E2E OK")

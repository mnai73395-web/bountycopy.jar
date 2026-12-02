-- DebugPanel (prompt 2, section 11): Studio only. Plays the cutscenes and practice visuals with
-- made-up results on this client. Nothing here talks to the server or changes saved data.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return {}
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OddsCounter = require(Shared.OddsCounter)
local Catalog = require(Shared.PetCatalog)
local SwingCinematic = require(script.Parent.SwingCinematic)
local PracticeCinematic = require(script.Parent.PracticeCinematic)

local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "DebugPanel"
gui.ResetOnSpawn = false
gui.DisplayOrder = 90
gui.Parent = pg

local toggle = Instance.new("TextButton")
toggle.Text = "DEBUG"
toggle.Size = UDim2.fromOffset(80, 28)
toggle.Position = UDim2.new(1, -90, 0, 70)
toggle.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 14
toggle.Parent = gui

local panel = Instance.new("ScrollingFrame")
panel.Size = UDim2.fromOffset(230, 420)
panel.Position = UDim2.new(1, -240, 0, 104)
panel.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
panel.BackgroundTransparency = 0.1
panel.Visible = false
panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
panel.CanvasSize = UDim2.new()
panel.ScrollBarThickness = 6
panel.Parent = gui
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 4)
list.Parent = panel
toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

local worldBox = Instance.new("TextBox")
worldBox.PlaceholderText = "landing world (1-14)"
worldBox.Text = "3"
worldBox.Size = UDim2.new(1, -8, 0, 28)
worldBox.BackgroundColor3 = Color3.fromRGB(50, 50, 64)
worldBox.TextColor3 = Color3.new(1, 1, 1)
worldBox.Font = Enum.Font.Gotham
worldBox.TextSize = 14
worldBox.Parent = panel

local function button(text: string, fn: () -> ())
	local b = Instance.new("TextButton")
	b.Text = text
	b.Size = UDim2.new(1, -8, 0, 28)
	b.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Parent = panel
	b.Activated:Connect(function()
		task.spawn(fn)
	end)
end

local function fake(world: number, variant: any, n: number?, flight: boolean?)
	local pool = Catalog.byWorld(world)
	local pet = pool[#pool]
	local finalN = n or pet.baseOdds * (variant.giant and 25 or 1) * (variant.diamond and 1000 or (variant.gold and 100 or 1))
	local seq = OddsCounter.sequence(finalN)
	return {
		source = "debug",
		debugFlight = flight,
		bonusPower = 0,
		worldIndex = world,
		pet = { uid = "debug", id = pet.id, name = pet.name, variant = variant, weightKg = pet.weightKg, incomePerSec = pet.baseIncome },
		oddsDenominator = finalN,
		counterMode = seq.mode,
		counterKeyframes = seq.keyframes,
	}
end

local function world(): number
	return math.clamp(tonumber(worldBox.Text) or 3, 1, 14)
end

-- practice
button("Practice single hit", function()
	PracticeCinematic.hit:Fire({ power = 5, xp = 5, perfect = false, combo = 0, level = 1, leveledUp = false })
end)
button("Practice bullseye", function()
	PracticeCinematic.hit:Fire({ power = 8, xp = 5, perfect = true, combo = 1, level = 1, leveledUp = false })
end)
button("Practice combo x5", function()
	for c = 1, 5 do
		PracticeCinematic.hit:Fire({ power = 10, xp = 5, perfect = true, combo = c, level = 1 })
		task.wait(0.5)
	end
end)
button("Level up", function()
	PracticeCinematic.hit:Fire({ power = 5, xp = 5, perfect = false, combo = 0, level = 2, leveledUp = true })
end)
button("Station upgrade (tier 2)", function()
	PracticeCinematic.hit:Fire({ power = 5, xp = 5, perfect = false, combo = 0, level = 10, leveledUp = true, upgraded = true, stationTier = 2 })
end)
-- swing cutscene
button("Full flight to last world", function()
	SwingCinematic.playResult(fake(13, {}, nil, true), false)
end)
button("Short flight (Savanna)", function()
	SwingCinematic.playResult(fake(1, {}, nil, true), false)
end)
button("Flight to world in the box", function()
	SwingCinematic.playResult(fake(world(), {}, nil, true), false)
end)
button("Counter test: 1 in 10", function()
	SwingCinematic.playResult(fake(world(), {}, 10, true), false)
end)
button("Counter test: 1 in 1,000,000", function()
	SwingCinematic.playResult(fake(world(), {}, 1e6, true), false)
end)
button("Counter test: 1 in 1,000,000,000", function()
	SwingCinematic.playResult(fake(world(), {}, 1e9, true), false)
end)
button("Giant", function()
	SwingCinematic.playResult(fake(world(), { giant = true }), false)
end)
button("Gold", function()
	SwingCinematic.playResult(fake(world(), { gold = true }), false)
end)
button("Diamond", function()
	SwingCinematic.playResult(fake(world(), { diamond = true }), false)
end)
button("Giant Diamond", function()
	SwingCinematic.playResult(fake(world(), { giant = true, diamond = true }), false)
end)
button("Skip test (skips after 3 s)", function()
	task.delay(3, function()
		SwingCinematic.debugSkip()
	end)
	SwingCinematic.playResult(fake(world(), { gold = true }, nil, true), false)
end)

return {}

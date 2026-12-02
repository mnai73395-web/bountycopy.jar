-- PenService: each player owns one pen in the plaza (prompt 1, section 7.12).
-- The map builder makes Workspace.Map.Hub.Pens.Pen1..PenN; this hands them out on join.

local Players = game:GetService("Players")

local PenService = {}

local owners: { [Player]: Model } = {}

local function pensFolder(): Instance?
	local map = workspace:FindFirstChild("Map")
	local hub = map and map:FindFirstChild("Hub")
	return hub and hub:FindFirstChild("Pens")
end

local function setSign(pen: Model, text: string)
	for _, d in pen:GetDescendants() do
		if d:IsA("TextLabel") and d.Name == "Owner" then
			d.Text = text
		end
	end
end

function PenService.assign(player: Player): Model?
	local folder = pensFolder()
	if not folder then
		warn("[PenService] no Map.Hub.Pens folder; build the map first")
		return nil
	end
	local list = folder:GetChildren()
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	for _, pen in list do
		if pen:IsA("Model") and (pen:GetAttribute("OwnerUserId") or 0) == 0 then
			pen:SetAttribute("OwnerUserId", player.UserId)
			setSign(pen, player.DisplayName .. "'s Pen")
			owners[player] = pen
			player:SetAttribute("PenName", pen.Name)
			return pen
		end
	end
	warn("[PenService] no free pen for", player.Name)
	return nil
end

function PenService.release(player: Player)
	local pen = owners[player]
	if pen then
		pen:SetAttribute("OwnerUserId", 0)
		pen:SetAttribute("Pets", "[]")
		setSign(pen, "EMPTY PEN")
		local pets = pen:FindFirstChild("Pets")
		if pets then
			pets:ClearAllChildren()
		end
	end
	owners[player] = nil
end

-- publishes the pen's pets as a JSON attribute; every client roams them (cosmetic only)
function PenService.publish(player: Player, data: any, findPet: (any, string) -> any?)
	local pen = owners[player]
	if not pen then
		return
	end
	local list = {}
	for _, uid in data.pen do
		local rec = findPet(data, uid)
		if rec then
			table.insert(list, { u = rec.uid, p = rec.petId, g = rec.giant or nil, o = rec.gold or nil, d = rec.diamond or nil })
		end
	end
	pen:SetAttribute("Pets", game:GetService("HttpService"):JSONEncode(list))
end

function PenService.get(player: Player): Model?
	return owners[player]
end

-- true if the world point lies inside the player's own PenBounds (XZ), with a margin
function PenService.contains(player: Player, point: Vector3, margin: number?): boolean
	local pen = owners[player]
	local bounds = pen and pen:FindFirstChild("PenBounds", true)
	if not bounds or not bounds:IsA("BasePart") then
		return false
	end
	local m = margin or 1
	local rel = bounds.CFrame:PointToObjectSpace(point)
	return math.abs(rel.X) <= bounds.Size.X / 2 - m and math.abs(rel.Z) <= bounds.Size.Z / 2 - m and math.abs(rel.Y) <= bounds.Size.Y / 2 + 4
end

-- a random point inside the pen (server picks it for EQUIP / EQUIP BEST)
function PenService.randomPoint(player: Player, rng: Random): Vector3?
	local pen = owners[player]
	local bounds = pen and pen:FindFirstChild("PenBounds", true)
	if not bounds or not bounds:IsA("BasePart") then
		return nil
	end
	local x = rng:NextNumber(-bounds.Size.X / 2 + 3, bounds.Size.X / 2 - 3)
	local z = rng:NextNumber(-bounds.Size.Z / 2 + 3, bounds.Size.Z / 2 - 3)
	return (bounds.CFrame * CFrame.new(x, -bounds.Size.Y / 2, z)).Position
end

Players.PlayerRemoving:Connect(PenService.release)

return PenService

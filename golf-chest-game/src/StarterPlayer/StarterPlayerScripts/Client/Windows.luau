-- Windows: every menu, built with the Folk Stud UI kit (white studded sheet, black stickers).
-- Kit screens: rail (FolkHud), Shop, Treasure Chest Shop, My Animals (backpack), Index, Settings.
-- Own screens built from the kit's helpers: Sell, Daily Reward, Welcome Back.
-- Windows that show player data are rebuilt when that data changes; buttons only ask the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local UI = require(ReplicatedStorage:WaitForChild("FolkStudUI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Icons = require(Shared.Config.IconConfig)
local P = require(Shared.Config.ProgressionConfig)
local E = require(Shared.Config.EngagementConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local MapConfig = require(Shared.Config.MapConfig)
local Catalog = require(Shared.PetCatalog)
local Store = require(script.Parent.Store)
local GameSounds = require(script.Parent.GameSounds)

local K = UI.kit
local C = UI.COLOR
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

local Windows = {}
Windows.guis = {} :: { [string]: ScreenGui }
Windows.opened = Instance.new("BindableEvent") -- (name, isOpen)

local PALS = { C.blue, C.green, C.pink, C.gold, C.crimson, C.purple, C.orange, C.amber }

-- the kit knows six rarities; our fourteen map onto their colours
local function kitRarity(tier: number): string
	if tier <= 2 then
		return "Common"
	elseif tier == 3 then
		return "Rare"
	elseif tier == 4 then
		return "Epic"
	elseif tier == 5 then
		return "Legendary"
	elseif tier == 6 then
		return "Mythic"
	end
	return "Divine"
end
Windows.kitRarity = kitRarity

----------------------------------------------------------------------------------------
-- open / close (one window at a time; the world behind blurs)
----------------------------------------------------------------------------------------
function Windows.show(name: string, on: boolean)
	local gui = Windows.guis[name]
	if not gui then
		return
	end
	if on then
		for k, g in Windows.guis do
			if k ~= name and k ~= "FolkHud" and g.Enabled then
				UI.show(g, false)
			end
		end
	end
	if gui.Enabled ~= on then
		GameSounds.SFX.playUI(on and "WindowOpen" or "WindowClose")
		UI.show(gui, on)
		Windows.opened:Fire(name, on)
	end
end

function Windows.toggle(name: string)
	local gui = Windows.guis[name]
	if gui then
		Windows.show(name, not gui.Enabled)
	end
end

function Windows.isOpen(name: string): boolean
	local g = Windows.guis[name]
	return g ~= nil and g.Enabled
end

-- builds (or rebuilds) a window and keeps it open if it was open
local function mount(name: string, build: () -> ScreenGui, handlers: any?)
	local old = Windows.guis[name]
	local wasOpen = old and old.Enabled
	local gui = build()
	gui.Name = name
	gui.Enabled = false
	if handlers then
		if handlers.__settings then
			UI.settingsLive(gui, handlers)
		else
			handlers.close = handlers.close or function()
				Windows.show(name, false)
			end
			UI.live(gui, handlers)
		end
	end
	Windows.guis[name] = gui
	if old then
		old:Destroy()
	end
	if wasOpen then
		gui.Enabled = true
	end
	return gui
end

-- money prices: drop the Robux glyph and the gift button the kit adds to every price
local function moneyPrices(gui: ScreenGui)
	for _, d in gui:GetDescendants() do
		if d:IsA("TextLabel") and (d.Name == "Price" or d.Name == "PriceDrop") then
			d.Text = d.Text:gsub(K.ROBUX .. " ", "")
		elseif d:IsA("TextButton") and d.Name == "Gift" then
			d.Visible = false
		end
	end
end

----------------------------------------------------------------------------------------
-- Rail (left): Index, Shop, Animals, Daily, Settings
----------------------------------------------------------------------------------------
local function buildHud()
	return mount("FolkHud", function()
		return UI.hud(pg, { buttons = {
			{ label = "Index", icon = Icons.get("index"), color = C.hudBlue, opens = "Index" },
			{ label = "Shop", icon = Icons.get("shop"), color = C.hudShop, opens = "Shop" },
			{ label = "Animals", icon = Icons.get("animals"), color = C.orange, opens = "Animals" },
			{ label = "Daily", icon = Icons.get("gift"), color = C.hudPurple, opens = "Daily" },
			{ label = "Settings", icon = Icons.get("settings"), color = C.blue, opens = "Settings" },
		} })
	end, { open = function(name)
		Windows.toggle(name)
	end })
end

----------------------------------------------------------------------------------------
-- Shop (boost packs and gamepasses, Robux)
----------------------------------------------------------------------------------------
local function buildShop()
	local crates = {}
	for i, pack in ProductConfig.BoostPacks do
		table.insert(crates, { id = pack.id, rank = "BOOST x2", name = "+" .. pack.amount .. " MIN", color = PALS[i], art = Icons.get("boost"), price = tostring(pack.price), contents = {} })
	end
	local passes = {}
	for key, pass in ProductConfig.Gamepasses do
		table.insert(passes, { id = key, title = pass.title, desc = pass.desc, tag = "HOT!", color = key == "DoubleCash" and C.green or C.amber, art = Icons.get(key == "DoubleCash" and "cash" or "power"), price = tostring(pass.price) })
	end
	table.sort(passes, function(a, b)
		return a.id < b.id
	end)
	return mount("Shop", function()
		return UI.shop(pg, { title = "Shop", icon = Icons.get("shop"), giftIcon = Icons.get("gift"), crates = crates, passes = passes })
	end, {
		buy = function(offer)
			if ProductConfig.Gamepasses[offer] then
				Remotes.event("BuyProduct"):FireServer("Gamepass", offer)
			else
				Remotes.event("BuyProduct"):FireServer("BoostPack", offer)
			end
		end,
		gift = function()
			Windows.toast("GIFTING COMING SOON", "info")
		end,
	})
end

----------------------------------------------------------------------------------------
-- Treasure Chest Shop (in-game money): rarity tag, chest icon, name, Luck x<n>, price or EQUIP
----------------------------------------------------------------------------------------
local function buildChestShop(view: any)
	local crates = {}
	for k = 1, P.chestCount do
		local owned = view.chestsOwned[tostring(k)] or view.chestsOwned[k]
		local equipped = view.equippedChest == k
		local luck = P.chestLuck(k)
		table.insert(crates, {
			id = "chest" .. k,
			rank = equipped and "EQUIPPED" or ("LUCK x" .. Format.number(math.floor(luck * 10 + 0.5) / 10)),
			name = k == 1 and "Golf Chest" or ("Chest " .. k),
			color = PALS[(k - 1) % #PALS + 1],
			art = Icons.get("chest"),
			price = owned and (equipped and "EQUIPPED" or "EQUIP") or ("$" .. Format.number(P.chestPrice(k))),
			contents = {},
		})
	end
	local gui = mount("ChestShop", function()
		return UI.shop(pg, { title = "Treasure Chest Shop", icon = Icons.get("chest"), crates = crates })
	end, {
		buy = function(offer)
			local k = tonumber(tostring(offer):match("%d+"))
			if k then
				Remotes.event("BuyChest"):FireServer(k)
			end
		end,
	})
	moneyPrices(gui)
	return gui
end

----------------------------------------------------------------------------------------
-- My Animals: pets in the pen (badge E) and in the backpack; EQUIP / PICK UP, EQUIP BEST
----------------------------------------------------------------------------------------
local function petItem(p: any)
	local words = p.variant ~= "" and (p.variant .. " ") or ""
	return {
		id = p.uid,
		name = words .. p.name,
		rarity = kitRarity(p.tier),
		art = Icons.get("animals"),
		desc = p.rarity .. " - " .. Format.odds(p.odds),
		stats = { { "INCOME", Format.money(p.income) .. "/s" }, { "SELL", Format.money(p.income * P.sellSeconds) } },
		equipped = p.inPen,
		use = p.inPen and "PICK UP" or "EQUIP",
	}
end

local function buildAnimals(view: any)
	local inPen, bag = {}, {}
	for _, p in view.inventory do
		table.insert(p.inPen and inPen or bag, petItem(p))
	end
	local sections = {}
	if #inPen > 0 then
		table.insert(sections, { name = "Pen", color = C.green, icon = Icons.get("animals"), items = inPen })
	end
	table.insert(sections, { name = "Backpack " .. #bag, color = C.blue, icon = Icons.get("backpack"), items = bag })
	if #bag == 0 then
		-- the kit needs at least one tile to select; show a hint card
		bag[1] = { id = "none", name = "No animals", rarity = "Common", art = Icons.get("chest"), desc = "Hit a chest down the lane!", use = "SWING" }
	end
	local gui = mount("Animals", function()
		local g = UI.backpack(pg, { title = "My Animals", icon = Icons.get("animals"), slots = view.penCount .. "/" .. view.penCapacity, sections = sections })
		-- EQUIP BEST (orange) and SELL (red) on the top border, offline income under the sheet
		local stage = g.Root.Stage
		local best = K.button(stage, "EquipBest", 520, -26, 176, 50, 14, C.orange, 9, { action = "equipBest" })
		K.text(best, "Label", "EQUIP BEST", 88, 23, 22, 11)
		local sellB = K.button(stage, "SellSelected", 712, -26, 120, 50, 14, C.red, 9, { action = "sell" })
		K.text(sellB, "Label", "SELL", 60, 23, 22, 11)
		K.text(stage, "OfflineIncome", "OFFLINE INCOME: " .. Format.money(view.offlinePerHour) .. "/hour", 440, K.H + 22, 24, 9, C.lime[1])
		return g
	end, {
		pick = function(id)
			UI.selectItem(Windows.guis.Animals, id)
		end,
		use = function(id)
			if id == "none" then
				Windows.show("Animals", false)
				return
			end
			local p = Store.pet(id)
			if p and p.inPen then
				Remotes.event("PickUpAnimal"):FireServer(id)
			elseif p then
				Remotes.event("EquipAnimal"):FireServer(id)
			end
		end,
		equipBest = function()
			Remotes.event("EquipBest"):FireServer()
		end,
		sell = function()
			local id = Windows.guis.Animals and Windows.guis.Animals:GetAttribute("Selected")
			if id and id ~= "none" then
				Remotes.event("SellAnimal"):FireServer(id)
			end
		end,
	})
	return gui
end

----------------------------------------------------------------------------------------
-- Index: one section per world, black silhouettes until found
----------------------------------------------------------------------------------------
local Trails = { "Golden Trail +0.5% Cash", "Abyssal Trail +1.5% Cash", "Frost Trail +2% XP", "Dune Trail +2% Cash", "Magma Trail +2.5% Cash", "Toxic Trail +4.5% XP", "Prism Trail +3% Cash", "Shadow Trail +3% XP", "Harvest Trail +3.5% Cash", "Phantom Trail +4% XP", "Hazard Trail +4% Cash", "Carnival Trail +4.5% Cash", "Starfall Trail +2.75% Cash", "Frozen Trail +3% XP +3% Cash" }

local function buildIndex(view: any)
	local sections = {}
	local found = 0
	for w, world in MapConfig.Worlds do
		local items = {}
		for _, pet in Catalog.byWorld(w) do
			local d = view.discovered[tostring(pet.id)]
			if d then
				found += 1
			end
			table.insert(items, {
				id = tostring(pet.id),
				name = pet.name,
				rarity = kitRarity(pet.tier),
				art = Icons.get("animals"),
				found = d ~= nil,
				desc = Catalog.rarityName(pet.tier) .. (world.limited and " - LIMITED" or "") .. (d and ("  |  " .. table.concat((function()
					local f = {}
					for _, k in { "normal", "giant", "gold", "diamond" } do
						if d[k] then
							table.insert(f, string.upper(k))
						end
					end
					return f
				end)(), " ")) or ""),
				stats = { { "CHANCE", Format.odds(pet.baseOdds) }, { "INCOME", Format.money(pet.baseIncome) .. "/s" } },
			})
		end
		table.insert(sections, { name = world.name, color = PALS[(w - 1) % #PALS + 1], icon = Icons.get("star"), reward = Trails[w] or "", rewardArt = Icons.get("trophy"), items = items })
	end
	return mount("Index", function()
		return UI.index(pg, { title = "Animal Index", icon = Icons.get("index"), claim = "Unlocked: " .. found .. "/" .. view.petTotal, sections = sections })
	end, {
		pick = function(id)
			UI.selectItem(Windows.guis.Index, id)
		end,
		claim = function()
			Windows.toast("WORLD REWARDS: COMPLETE A WORLD", "info")
		end,
	})
end

----------------------------------------------------------------------------------------
-- Settings
----------------------------------------------------------------------------------------
local function buildSettings()
	return mount("Settings", function()
		return UI.settings(pg, { title = "Settings", icon = Icons.get("settings"), sections = {
			{ name = "Audio", color = C.green, icon = Icons.get("star"), rows = {
				{ id = "music", kind = "slider", title = "Music", desc = "Background tracks", value = 70, color = C.blue },
				{ id = "sfx", kind = "slider", title = "Sound", desc = "Hits, clicks and rewards", value = 100, color = C.pink },
			} },
			{ name = "Gameplay", color = C.blue, icon = Icons.get("power"), rows = {
				{ id = "tutorial", kind = "button", title = "Replay Tutorial", desc = "Watch the guide again", label = "REPLAY", color = C.gold },
			} },
		} })
	end, { __settings = true, change = function(id, value)
		if id == "music" then
			GameSounds.setVolume("Music", value)
		elseif id == "sfx" then
			GameSounds.setVolume("SFX", value)
			GameSounds.setVolume("UI", value)
		end
	end, press = function(id)
		if id == "tutorial" then
			Windows.show("Settings", false)
			Windows.replayTutorial:Fire()
		end
	end })
end
Windows.replayTutorial = Instance.new("BindableEvent")

----------------------------------------------------------------------------------------
-- Sell Animals (own screen): backpack value, SELL ALL
----------------------------------------------------------------------------------------
local function buildSell(view: any)
	local value, count = 0, 0
	for _, p in view.inventory do
		if not p.inPen and not p.locked then
			value += p.income * P.sellSeconds
			count += 1
		end
	end
	return mount("Sell", function()
		local gui, s, c, cw = K.shell(pg, { title = "Sell Animals", icon = Icons.get("cash") }, "Sell", "sell", "Sell Animals", Icons.get("cash"))
		K.text(c, "Value", "BACKPACK VALUE " .. Format.money(value), cw / 2, 80, 44, 5, C.lime[1])
		K.text(c, "Count", count == 0 and "NO ANIMALS IN BACKPACK" or (count .. " ANIMALS (LOCKED ONES STAY)"), cw / 2, 150, 28, 5, Color3.fromHex("2A2A2A"))
		K.sticker(c, "Coins", Icons.get("cash"), cw / 2, 290, 200, 4, true)
		local b = K.button(c, "SellAll", cw / 2 - 170, 420, 340, 84, 16, count == 0 and C.blue or C.red, 5, { action = "sellAll" })
		K.text(b, "Label", "SELL ALL", 170, 40, 44, 7)
		c.Size = UDim2.fromOffset(cw, 520)
		return gui
	end, { sellAll = function()
		Remotes.event("SellAll"):FireServer()
	end })
end

----------------------------------------------------------------------------------------
-- Daily Reward (own screen): 7-day calendar, today highlighted, CLAIM
----------------------------------------------------------------------------------------
local function dailyLabel(items: any): string
	local parts = {}
	for _, it in items do
		if it.kind == "money" then
			table.insert(parts, it.minutes .. "m $")
		elseif it.kind == "trainingBoost" then
			table.insert(parts, "BOOST")
		elseif it.kind == "luckBoost" then
			table.insert(parts, "LUCK x2")
		elseif it.kind == "extraChest" then
			table.insert(parts, "+1 CHEST")
		elseif it.kind == "pet" then
			table.insert(parts, "PET")
		end
	end
	return table.concat(parts, " + ")
end

local function buildDaily(view: any)
	local d = view.daily
	return mount("Daily", function()
		local gui, s, c, cw = K.shell(pg, { title = "Daily Reward", icon = Icons.get("calendar") }, "Daily", "daily", "Daily Reward", Icons.get("calendar"))
		local cardW, gap = 112, 8
		local x0 = (cw - (cardW * 7 + gap * 6)) / 2
		for day = 1, 7 do
			local claimed = day < d.nextDay or (not d.canClaim and day <= d.streak)
			local today = d.canClaim and day == d.nextDay
			local pal = today and C.gold or (claimed and C.lime or C.blue)
			local x = x0 + (day - 1) * (cardW + gap)
			K.shadow(c, "Day" .. day, x, 40, cardW, 200, 14, 1)
			local f = K.rect(c, "Day" .. day, x, 40, cardW, 200, 14, 2, pal[3])
			K.ink(f, today and 6 or 4, today and Color3.fromHex("FFE600") or nil)
			local face = K.rect(f, "Face", 0, 0, cardW, 194, 13, 2)
			K.grad(face, pal[1], pal[2])
			K.studs(face, Vector2.new(48, 48), 0.72, 13)
			K.text(f, "Title", "DAY " .. day, cardW / 2, 22, 22, 5)
			K.sticker(f, "Icon", Icons.get(day == 7 and "chest" or "gift"), cardW / 2, 92, 70, 4, today)
			local l = K.text(f, "Reward", dailyLabel(E.Daily.days[day]), cardW / 2, 160, 14, 5)
			l.TextWrapped = true
			if claimed then
				K.text(f, "Check", "✓", cardW - 18, 18, 30, 6, C.lime[1])
			end
		end
		local b = K.button(c, "Claim", cw / 2 - 160, 300, 320, 84, 16, d.canClaim and C.lime or C.blue, 5, { action = "claim", plain = not d.canClaim })
		K.text(b, "Label", d.canClaim and "CLAIM" or "COME BACK TOMORROW", 160, 40, d.canClaim and 44 or 24, 7)
		K.text(c, "Streak", "STREAK: " .. d.streak .. " / 7", cw / 2, 430, 28, 5, Color3.fromHex("2A2A2A"))
		c.Size = UDim2.fromOffset(cw, 470)
		return gui
	end, { claim = function()
		local v = Store.view
		if not v or not v.daily.canClaim then
			GameSounds.SFX.playUI("UIError")
			return
		end
		local g = Windows.guis.Daily
		local card = g and g:FindFirstChild("Day" .. v.daily.nextDay, true)
		task.spawn(Windows.playDailyClaim, card and card:IsA("GuiObject") and card or nil, v.daily.nextDay)
		Remotes.event("ClaimDaily"):FireServer()
	end })
end

----------------------------------------------------------------------------------------
-- Welcome Back (own screen): offline earnings with CLAIM and CLAIM x2 (Robux)
----------------------------------------------------------------------------------------
function Windows.welcomeBack(info: any)
	local price = info.price
	if info.productId and info.productId ~= 0 then
		local ok, pinfo = pcall(function()
			return MarketplaceService:GetProductInfo(info.productId, Enum.InfoType.Product)
		end)
		if ok and pinfo and pinfo.PriceInRobux then
			price = pinfo.PriceInRobux
		end
	end
	local amountLabel
	mount("WelcomeBack", function()
		local gui, s, c, cw = K.shell(pg, { title = "WELCOME BACK!", icon = Icons.get("clock") }, "WelcomeBack", "welcome", "WELCOME BACK!", Icons.get("clock"))
		K.text(c, "Away", "You were away " .. Format.duration(info.away), cw / 2, 40, 30, 5, Color3.fromHex("2A2A2A"))
		K.text(c, "Made", "Your pets made", cw / 2, 100, 30, 5, Color3.fromHex("2A2A2A"))
		K.rays(c, cw / 2, 210, 260, 2, C.lime[1])
		K.sticker(c, "Coins", Icons.get("cash"), cw / 2, 210, 150, 4, true)
		amountLabel = K.text(c, "Amount", "$0", cw / 2, 320, 60, 5, C.lime[1])
		K.text(c, "Rate", string.format("Offline rate %d%% - max %dh", info.rate * 100, info.maxHours), cw / 2, 372, 20, 5, Color3.fromHex("8A8A8A"))
		if info.capped then
			K.text(c, "Cap", "Offline storage full (" .. info.maxHours .. "h) - log in sooner!", cw / 2, 400, 20, 5, C.red[1])
		end
		local claim = K.button(c, "Claim", cw / 2 - 330, 430, 300, 80, 16, C.lime, 5, { action = "claim" })
		K.text(claim, "Label", "CLAIM", 150, 38, 42, 7)
		local double = K.button(c, "Double", cw / 2 + 30, 430, 300, 80, 16, C.gold, 5, { action = "double" })
		K.text(double, "Label", "CLAIM x2", 150, 28, 34, 7)
		K.text(double, "Price", K.ROBUX .. " " .. tostring(price), 150, 60, 20, 7)
		double:SetAttribute("Glint", true)
		c.Size = UDim2.fromOffset(cw, 540)
		return gui
	end, {
		claim = function()
			GameSounds.play("GoldShower")
			Remotes.event("ClaimOffline"):FireServer(false)
			Windows.show("WelcomeBack", false)
			Windows.offlineClaimed:Fire(false)
		end,
		double = function()
			Remotes.event("BuyProduct"):FireServer("OfflineDouble")
			Windows.show("WelcomeBack", false)
			Windows.offlineClaimed:Fire(true)
		end,
		close = function()
			-- closing credits 1x on the next join (the server keeps pendingOffline)
			Windows.show("WelcomeBack", false)
			Windows.offlineClaimed:Fire(false)
		end,
	})
	Windows.show("WelcomeBack", true)
	-- count up over 1.5 s
	local value = Instance.new("NumberValue")
	value.Changed:Connect(function(v)
		GameSounds.play("CoinCount")
		if amountLabel then
			amountLabel.Text = Format.money(v)
			local drop = amountLabel.Parent and amountLabel.Parent:FindFirstChild("AmountDrop")
			if drop then
				drop.Text = amountLabel.Text
			end
		end
	end)
	TweenService:Create(value, TweenInfo.new(1.5, Enum.EasingStyle.Quad), { Value = info.earned }):Play()
end
Windows.offlineClaimed = Instance.new("BindableEvent")

----------------------------------------------------------------------------------------
-- Daily reward claim animation (prompt 2, section 10.3): the card flips (0.4 s), confetti bursts,
-- each reward icon flies in a curve with a trail (0.6 s) to its place in the HUD. Day 7 is bigger.
-- Played on an overlay, so the window can rebuild underneath when the server answers.
----------------------------------------------------------------------------------------
local function hudTarget(kind: string): GuiObject?
	local hudGui = pg:FindFirstChild("GameHud")
	local stats = hudGui and hudGui:FindFirstChild("Stats")
	if not stats then
		return nil
	end
	local key = "Money"
	if kind == "trainingBoost" or kind == "luckBoost" then
		key = "Power"
	elseif kind == "extraChest" or kind == "pet" then
		key = "Backpack"
	end
	local t = stats:FindFirstChild(key)
	return t and t:IsA("GuiObject") and t or nil
end

local function iconFor(kind: string): string
	return Icons.get(({ money = "cash", trainingBoost = "boost", luckBoost = "luck", extraChest = "chest", pet = "animals" })[kind] or "gift")
end

-- a face built with scale-based layout, so squashing its width really flips it
local function flipFace(parent: Instance, pal: any, title: string, icon: string, footer: string)
	local f = Instance.new("Frame")
	f.Name = "Face"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.Parent = parent
	K.round(f, 14)
	K.ink(f, 5)
	K.grad(f, pal[1], pal[2])
	K.studs(f, Vector2.new(48, 48), 0.7, 13)
	local function label(text: string, y: number, h: number)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, y)
		l.Size = UDim2.fromScale(0.9, h)
		l.Text = text
		l.TextScaled = true
		l.FontFace = K.FONT
		l.TextColor3 = Color3.new(1, 1, 1)
		l.ZIndex = 3
		l.Parent = f
		local s = Instance.new("UIStroke")
		s.Name = "UIStroke"
		s.Thickness = 3
		s.LineJoinMode = Enum.LineJoinMode.Bevel
		s.Parent = l
	end
	label(title, 0.13, 0.16)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.48)
	img.Size = UDim2.fromScale(0.75, 0.42)
	img.ScaleType = Enum.ScaleType.Fit
	img.Image = icon
	img.ZIndex = 3
	img.Parent = f
	label(footer, 0.84, 0.16)
	return f
end

function Windows.playDailyClaim(card: GuiObject?, day: number)
	local items = E.Daily.days[day] or {}
	local overlay = Instance.new("ScreenGui")
	overlay.Name = "DailyClaimFx"
	overlay.IgnoreGuiInset = true
	overlay.DisplayOrder = 80
	overlay.ResetOnSpawn = false
	overlay.Parent = pg
	local vs = workspace.CurrentCamera.ViewportSize
	local center = card and (card.AbsolutePosition + card.AbsoluteSize / 2) or vs / 2
	local size = card and card.AbsoluteSize or Vector2.new(140, 250)
	if card then
		card.Visible = false
	end
	local big = day == 7
	-- day 7: spinning rays behind the card
	if big then
		local rays = K.art(overlay, "Rays", UI.ART.rays, center.X, center.Y, size.Y * 2.6, 1, 0.1)
		rays.ImageColor3 = C.gold[1]
		task.spawn(function()
			while rays.Parent do
				rays.Rotation += 2
				task.wait()
			end
		end)
	end
	local holder = Instance.new("Frame")
	holder.Name = "Card"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromOffset(center.X, center.Y)
	holder.Size = UDim2.fromOffset(size.X, size.Y)
	holder.ZIndex = 2
	holder.Parent = overlay
	local front = flipFace(holder, C.gold, "DAY " .. day, Icons.get(day == 7 and "chest" or "gift"), "TODAY")
	-- lift, flip to the back, settle
	GameSounds.play("DailyFlip")
	local grow = big and 1.35 or 1.15
	TweenService:Create(holder, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(size.X * grow, size.Y * grow) }):Play()
	task.wait(0.15)
	local half = TweenService:Create(holder, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, size.Y * grow) })
	half:Play()
	half.Completed:Wait()
	front:Destroy()
	local first = items[1]
	flipFace(holder, C.lime, "CLAIMED!", iconFor(first and first.kind or "gift"), "✓")
	TweenService:Create(holder, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(size.X * grow, size.Y * grow) }):Play()
	task.wait(0.2)
	-- confetti
	GameSounds.play("Confetti")
	local colors = { C.pink[1], C.gold[1], C.blue[1], C.lime[1], C.purple[1] }
	for i = 1, big and 70 or 36 do
		local p = Instance.new("Frame")
		p.BorderSizePixel = 0
		p.BackgroundColor3 = colors[(i % #colors) + 1]
		p.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromOffset(center.X, center.Y)
		p.Rotation = math.random(0, 360)
		p.ZIndex = 5
		p.Parent = overlay
		local vx, vy = (math.random() - 0.5) * 900, -math.random(300, 800)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 1.3 and p.Parent do
				local t = os.clock() - t0
				p.Position = UDim2.fromOffset(center.X + vx * t, center.Y + vy * t + 900 * t * t)
				p.Rotation += 12
				p.BackgroundTransparency = math.max(0, (t - 0.8) / 0.5)
				task.wait()
			end
			p:Destroy()
		end)
	end
	-- each reward flies in a curve with a trail to its HUD counter
	for i, item in items do
		task.delay((i - 1) * 0.25, function()
			local target = hudTarget(item.kind)
			local to = target and (target.AbsolutePosition + target.AbsoluteSize / 2) or Vector2.new(120, vs.Y - 80)
			local icon = K.art(overlay, "Reward", iconFor(item.kind), center.X, center.Y, 90, 6)
			GameSounds.play("RewardFly")
			local t0 = os.clock()
			local lastGhost = 0
			while os.clock() - t0 < 0.6 do
				local a = (os.clock() - t0) / 0.6
				local e = a * a * (3 - 2 * a)
				local p = center:Lerp(to, e) + Vector2.new(0, -math.sin(a * math.pi) * 220)
				icon.Position = UDim2.fromOffset(p.X, p.Y)
				icon.Size = UDim2.fromOffset(90 * (1 - a * 0.45), 90 * (1 - a * 0.45))
				if os.clock() - lastGhost > 0.03 then
					lastGhost = os.clock()
					local ghost = icon:Clone()
					ghost.ImageTransparency = 0.5
					ghost.ZIndex = 5
					ghost.Parent = overlay
					TweenService:Create(ghost, TweenInfo.new(0.25), { ImageTransparency = 1, Size = UDim2.fromOffset(20, 20) }):Play()
					task.delay(0.25, function()
						ghost:Destroy()
					end)
				end
				task.wait()
			end
			icon:Destroy()
			GameSounds.play("CoinPickup")
			if target then
				local s = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
				s.Parent = target
				s.Scale = 1.2
				TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end)
	end
	task.delay(1.6 + #items * 0.25, function()
		overlay:Destroy()
	end)
	task.delay(0.9, function()
		TweenService:Create(holder, TweenInfo.new(0.3), { Size = UDim2.fromOffset(0, 0) }):Play()
	end)
end

----------------------------------------------------------------------------------------
-- toasts (short messages at the top)
----------------------------------------------------------------------------------------
local toastGui: ScreenGui? = nil
function Windows.toast(text: string, kind: string?)
	if not toastGui then
		local g = Instance.new("ScreenGui")
		g.Name = "Toasts"
		g.ResetOnSpawn = false
		g.DisplayOrder = 60
		g.Parent = pg
		toastGui = g
	end
	local pal = ({ error = C.red, money = C.lime, reward = C.gold, luck = C.purple })[kind or ""] or C.blue
	if kind == "error" then
		GameSounds.SFX.playUI("UIError")
	elseif kind == "money" or kind == "reward" then
		GameSounds.SFX.playUI("CoinPickup")
	elseif kind == "luck" then
		GameSounds.play("LuckUsed")
	end
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, -80)
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Parent = toastGui
	local w = math.max(260, #text * 15 + 60)
	local f = K.rect(holder, "Toast", -w / 2, 0, w, 56, 14, 2, pal[3])
	K.ink(f, 4)
	local face = K.rect(f, "Face", 0, 0, w, 51, 13, 2)
	K.grad(face, pal[1], pal[2])
	K.studs(face, Vector2.new(48, 48), 0.7, 13)
	K.text(f, "Text", text, w / 2, 25, 24, 5)
	TweenService:Create(holder, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 90) }):Play()
	task.delay(2.4, function()
		local tw = TweenService:Create(holder, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -80) })
		tw:Play()
		tw.Completed:Wait()
		holder:Destroy()
	end)
end

----------------------------------------------------------------------------------------
-- server-wide banner for very rare openings: clover, <PLAYER> OPENED, <VARIANT> <PET>, 1 IN <N>
----------------------------------------------------------------------------------------
function Windows.announce(info: any)
	if type(info) ~= "table" then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Announcement"
	g.ResetOnSpawn = false
	g.DisplayOrder = 70
	g.IgnoreGuiInset = true
	g.Parent = pg
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, -160)
	holder.Size = UDim2.fromOffset(0, 0)
	holder.Parent = g
	local w = 760
	K.shadow(holder, "Banner", -w / 2, 0, w, 130, 18, 1)
	local f = K.rect(holder, "Banner", -w / 2, 0, w, 130, 18, 2, C.green[3])
	K.ink(f, 5)
	local face = K.rect(f, "Face", 0, 0, w, 124, 17, 2)
	K.grad(face, C.green[1], C.green[2])
	K.studs(face, Vector2.new(48, 48), 0.7, 17)
	K.rays(f, 70, 62, 170, 3, C.lime[1])
	K.sticker(f, "Clover", Icons.get("luck"), 70, 62, 100, 4, true)
	K.text(f, "Who", string.upper(tostring(info.player)) .. " OPENED", 400, 30, 28, 5)
	local name = ((info.variant and info.variant ~= "") and (info.variant .. " ") or "") .. string.upper(tostring(info.pet))
	K.text(f, "Pet", name, 400, 70, 34, 5, C.gold[1])
	K.text(f, "Odds", string.upper(Format.odds(info.odds or 1)), 400, 108, 22, 5)
	TweenService:Create(holder, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 70) }):Play()
	GameSounds.play("Announcement")
	task.delay(5, function()
		local tw = TweenService:Create(holder, TweenInfo.new(0.3), { Position = UDim2.new(0.5, 0, 0, -160) })
		tw:Play()
		tw.Completed:Wait()
		g:Destroy()
	end)
end

----------------------------------------------------------------------------------------
-- keep data windows in step with the server view
----------------------------------------------------------------------------------------
local function sig(view: any, keys: { string }): string
	local parts = {}
	for _, k in keys do
		local v = view[k]
		if type(v) == "table" then
			local inner = {}
			for kk, vv in v do
				table.insert(inner, tostring(kk) .. "=" .. (type(vv) == "table" and (tostring(vv.uid or "") .. tostring(vv.inPen) .. tostring(vv.locked)) or tostring(vv)))
			end
			table.sort(inner)
			table.insert(parts, table.concat(inner, ","))
		else
			table.insert(parts, tostring(v))
		end
	end
	return table.concat(parts, "|")
end

function Windows.start()
	buildHud()
	buildShop()
	buildSettings()
	local last = {}
	Store.watch(function(view)
		local plan = {
			ChestShop = { { "chestsOwned", "equippedChest" }, buildChestShop },
			Animals = { { "inventory", "penCount", "penCapacity" }, buildAnimals },
			Index = { { "discovered" }, buildIndex },
			Sell = { { "inventory" }, buildSell },
			Daily = { { "daily" }, buildDaily },
		}
		for name, entry in plan do
			local s = sig(view, entry[1])
			if last[name] ~= s then
				last[name] = s
				entry[2](view)
			end
		end
	end)
	-- daily reward is GUI only: a red dot on the rail's Daily button while a reward is ready,
	-- and the Daily window opens by itself once per session when there is something to claim
	local autoOpened = false
	Store.watch(function(view)
		local hudGui = Windows.guis.FolkHud
		local tile = hudGui and hudGui:FindFirstChild("TileDaily", true)
		if tile and tile:IsA("GuiObject") then
			local dot = tile:FindFirstChild("ReadyDot")
			if not dot then
				local d = K.rect(tile, "ReadyDot", 86, -10, 30, 30, 15, tile.ZIndex + 5, C.red[1])
				K.ink(d, 3)
				K.text(d, "Bang", "!", 15, 14, 20, tile.ZIndex + 6)
				dot = d
			end
			(dot :: GuiObject).Visible = view.daily.canClaim
		end
		if view.daily.canClaim and not autoOpened then
			autoOpened = true
			task.delay(4, function()
				-- wait until the welcome-back window (if any) is closed
				while Windows.isOpen("WelcomeBack") do
					task.wait(0.5)
				end
				local v = Store.view
				if v and v.daily.canClaim and not Windows.isOpen("Daily") then
					Windows.show("Daily", true)
				end
			end)
		end
	end)
	Remotes.event("Toast").OnClientEvent:Connect(Windows.toast)
	Remotes.event("OfflineInfo").OnClientEvent:Connect(Windows.welcomeBack)
	Remotes.event("Announcement").OnClientEvent:Connect(Windows.announce)
end

return Windows

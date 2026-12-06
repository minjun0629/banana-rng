local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Skin = require(script.Parent.Skin)
local Panels = require(script.Parent.Panels)
local localPlayer = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Banana")
local Catalog = require(shared:WaitForChild("AuraCatalog"))
local Config = require(shared:WaitForChild("Config"))
local AuraArt = require(shared:WaitForChild("AuraArt"))
local Audio = require(shared:WaitForChild("Audio"))
local remotes = shared:WaitForChild("Remotes")
local actionRemote = remotes:WaitForChild("Action")
local updateRemote = remotes:WaitForChild("Update")
local C = Skin.colors
Skin.onActivate = Audio.click

local panelInfo = {
	Inventory = {"Inventory", "Manage owned auras and choose what to equip."},
	Collection = {"Collection Book", "Discover auras across distinct regions and events."},
	Quests = {"Quests", "Claim rewards for today's field objectives."},
	Achievements = {"Achievements", "Track long-term discoveries and milestones."},
	Shop = {"Banana Shop", "Buy potions and cosmetics with your earned currencies."},
	Gear = {"Equipment", "Equip items and titles earned on your expedition."},
	Trade = {"Trade", "Exchange auras with another player in your server."},
	Settings = {"Settings", "Set roll behavior, alerts and effects."},
	Rankings = {"Rankings", "Find records from this server and across Roblox."},
	Atlas = {"Biome Atlas", "Visit regions to discover their exclusive aura pools."},
	Altar = {"Banana Altar", "Offer ingredients to craft and evolve exclusive auras."},
	Museum = {"Museum", "Curate the auras in your personal collection gallery."},
	History = {"Roll History", "Review recent outcomes, odds and personal records."},
	Pity = {"Pity", "Track the guaranteed rarities you are working toward."},
	Events = {"World Events", "Check the current event and learn where to interact."},
	Menu = {"Field Menu", "Choose an activity or open your records."},
}

local menuEntries = {
	{"Inventory", "Owned auras", C.Gold},
	{"Collection", "Discovered auras", C.Lavender},
	{"Quests", "Daily objectives", C.Teal},
	{"Achievements", "Long-term goals", C.Pale},
	{"Shop", "Potions and cosmetics", C.Gold},
	{"Gear", "Equipment bonuses", C.Teal},
	{"Atlas", "Travel and local pools", C.Teal},
	{"Events", "Live world activity", C.Rose},
	{"Altar", "Craft and evolve", C.Gold},
	{"Museum", "Personal gallery", C.Lavender},
	{"Trade", "Player exchanges", C.Lavender},
	{"Rankings", "Server and global", C.Gold},
	{"History", "Roll records", C.Pale},
	{"Pity", "Rarity guarantees", C.Teal},
	{"Settings", "Roll and effects", C.Muted},
}

local context = {
	state = {},
	catalog = Catalog,
	config = Config,
	selected = {},
	queries = {Inventory = "", Collection = ""},
	filters = {Inventory = 0, Collection = 0},
	sorts = {Inventory = 0, Collection = 0},
	pageLimits = {Inventory = 18, Collection = 18},
	rankId = "rolls",
	rankScope = "server",
}

local claimRequests = {}
local function send(action, payload)
	if action == "claim" and payload and payload.id then
		claimRequests[payload.id] = os.clock() + 8
	end
	actionRemote:FireServer(action, payload or {})
end
context.send = send

local gui = Skin.create("ScreenGui", localPlayer:WaitForChild("PlayerGui"), {
	Name = "BananaRNG",
	DisplayOrder = 12,
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})

local root = Skin.frame(gui, UDim2.fromScale(1, 1), nil, nil, nil, 1)
root.Name = "OrchardInterface"

local header = Skin.frame(root, UDim2.new(1, -36, 0, 62), UDim2.fromOffset(18, 16), C.Panel, 15, 0.07)
Skin.stroke(header, C.Line, 0.27)
Skin.gradient(header, Color3.new(1, 1, 1), Color3.fromRGB(181, 172, 205), 8)
local seal = Skin.frame(header, UDim2.fromOffset(32, 32), UDim2.fromOffset(16, 15), Color3.fromRGB(82, 64, 54), 7)
Skin.stroke(seal, C.Gold, 0.25)
local sealDiamond = Skin.frame(seal, UDim2.fromOffset(13, 13), UDim2.fromOffset(9.5, 9.5), Color3.new(1, 1, 1), 2)
sealDiamond.Rotation = 45
Skin.gradient(sealDiamond, C.Pale, C.Gold)
local brand = Skin.text(header, "BANANA RNG", 24, {
	Font = Skin.heading,
	Position = UDim2.fromOffset(61, 4),
	Size = UDim2.fromOffset(194, 36),
	TextColor3 = C.Pale,
})
local location = Skin.text(header, "Entering the archipelago…", 12, {
	Position = UDim2.fromOffset(62, 37),
	Size = UDim2.fromOffset(195, 15),
	TextColor3 = C.Muted,
})
local rightHeader = Skin.frame(header, UDim2.fromOffset(338, 42), UDim2.new(1, -351, 0.5, -21), nil, nil, 1)

local function stat(parent, label, offset)
	local box = Skin.frame(parent, UDim2.fromOffset(105, 42), UDim2.fromOffset(offset, 0), C.Ink, 8, 0.11)
	Skin.stroke(box, C.Line, 0.45)
	local name = Skin.text(box, label, 10, {
		Position = UDim2.fromOffset(9, 4),
		Size = UDim2.new(1, -18, 0, 12),
		TextColor3 = C.Muted,
		Font = Skin.bold,
	})
	local value = Skin.text(box, "—", 16, {
		Position = UDim2.fromOffset(9, 17),
		Size = UDim2.new(1, -18, 0, 22),
		TextColor3 = C.Pale,
		Font = Skin.medium,
	})
	return box, name, value
end

local luckBox, luckLabel, luckValue = stat(rightHeader, "LUCK", 0)
local rollsBox, rollsLabel, rollsValue = stat(rightHeader, "ROLLS", 114)
local goldBox, goldLabel, goldValue = stat(rightHeader, "GOLD", 228)

local lanes = Skin.frame(root, UDim2.fromOffset(152, 305), UDim2.fromOffset(18, 96), C.Panel, 14, 0.08)
Skin.padding(lanes, 8, 8)
Skin.stroke(lanes, C.Line, 0.4)
local laneLayout = Skin.list(lanes, 6)
local navButtons = {}
local laneData = {
	{"Inventory", "Inventory", "Auras"},
	{"Collection", "Collection", "Book"},
	{"Quests", "Quests", "Quests"},
	{"Shop", "Shop", "Shop"},
	{"Trade", "Trade", "Trade"},
	{"Menu", "Field Menu", "Menu"},
}

local activePanel
local redraw
local open
local toast
local small = false

for _, nav in ipairs(laneData) do
	local tab = nav[1]
	local button = Skin.button(lanes, nav[2], function()
		open(if activePanel == tab then nil else tab)
	end, {
		size = UDim2.new(1, 0, 0, 42),
		color = if tab == "Menu" then C.Elevated else C.Inset,
		textColor = if tab == "Menu" then C.Pale else C.Text,
	})
	navButtons[tab] = button
end

local eventButton = Skin.button(root, "World Events", function()
	open(if activePanel == "Events" then nil else "Events")
end, {
	size = UDim2.fromOffset(228, 40),
	position = UDim2.new(1, -246, 0, 92),
	color = C.Panel,
	strokeColor = C.Lavender,
	textColor = C.Lavender,
})

local auraBox = Skin.frame(root, UDim2.fromOffset(249, 52), UDim2.fromOffset(18, 407), C.Panel, 11, 0.09)
Skin.stroke(auraBox, C.Line, 0.47)
Skin.text(auraBox, "EQUIPPED AURA", 10, {
	Position = UDim2.fromOffset(11, 6),
	Size = UDim2.new(1, -22, 0, 15),
	TextColor3 = C.Quiet,
	Font = Skin.bold,
})
local equippedValue = Skin.text(auraBox, "None", 14, {
	Position = UDim2.fromOffset(11, 22),
	Size = UDim2.new(1, -22, 0, 22),
	Font = Skin.medium,
})

local toastStack = Skin.frame(root, UDim2.fromOffset(290, 10), UDim2.new(1, -308, 0, 144), nil, nil, 1)
toastStack.ZIndex = 50
local toastLayout = Skin.list(toastStack, 6)
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
local toastIndex = 0

toast = function(message, color)
	if type(message) ~= "string" or message == "" then
		return
	end
	toastIndex += 1
	local tile = Skin.frame(toastStack, UDim2.new(1, 0, 0, 52), nil, C.Panel, 9, 0.05)
	tile.LayoutOrder = -toastIndex
	Skin.stroke(tile, color or C.Gold, 0.34)
	Skin.frame(tile, UDim2.fromOffset(3, 29), UDim2.fromOffset(8, 11), color or C.Gold, 2)
	Skin.text(tile, message, 13, {
		Position = UDim2.fromOffset(19, 4),
		Size = UDim2.new(1, -29, 1, -8),
		TextColor3 = C.Text,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
	})
	local count = 0
	local oldest
	for _, child in ipairs(toastStack:GetChildren()) do
		if child:IsA("Frame") then
			count += 1
			if not oldest or child.LayoutOrder > oldest.LayoutOrder then
				oldest = child
			end
		end
	end
	if count > 3 and oldest then
		oldest:Destroy()
	end
	task.delay(4.8, function()
		if tile.Parent then
			tile:Destroy()
		end
	end)
end
context.toast = toast

local dock = Skin.frame(root, UDim2.fromOffset(472, 83), UDim2.new(0.5, 0, 1, -18), C.Panel, 17, 0.08)
dock.AnchorPoint = Vector2.new(0.5, 1)
Skin.stroke(dock, C.Gold, 0.54)
Skin.padding(dock, 7, 7)

local autoButton = Skin.button(dock, "AUTO OFF", function()
	local settings = context.state.settings or {}
	send("settings", {key = "auto", value = not settings.auto})
end, {size = UDim2.new(0.225, -4, 1, 0), textColor = C.Pale, radius = 12})

local rollButton = Skin.button(dock, "", nil, {
	primary = true,
	size = UDim2.new(0.55, -4, 1, 0),
	position = UDim2.new(0.225, 4, 0, 0),
	radius = 13,
})
Skin.gradient(rollButton, Color3.fromRGB(255, 255, 224), Color3.fromRGB(232, 155, 101), 84)
Skin.stroke(rollButton, Color3.fromRGB(255, 239, 174), 0.38, 1)
local rollCaption = Skin.text(rollButton, "ROLL", 29, {
	Font = Skin.heading,
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0.65, 0),
	TextColor3 = C.Ink,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Bottom,
})
local rollHint = Skin.text(rollButton, "R  ·  DRAW AN AURA", 10, {
	Font = Skin.bold,
	Position = UDim2.new(0, 0, 0.65, 0),
	Size = UDim2.new(1, 0, 0.29, 0),
	TextColor3 = Color3.fromRGB(64, 41, 32),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local meter = Skin.frame(rollButton, UDim2.new(0.8, 0, 0, 2), UDim2.new(0.1, 0, 1, -5), Color3.fromRGB(79, 57, 45), 1, 0.35)

local pityButton = Skin.button(dock, "PITY", function()
	open(if activePanel == "Pity" then nil else "Pity")
end, {
	size = UDim2.new(0.225, -4, 1, 0),
	position = UDim2.new(0.775, 4, 0, 0),
	textColor = C.Teal,
	radius = 12,
})

local recent = Skin.frame(root, UDim2.fromOffset(315, 40), UDim2.new(0.5, 0, 1, -113), C.Ink, 9, 0.13)
recent.AnchorPoint = Vector2.new(0.5, 1)
recent.Visible = false
local recentStroke = Skin.stroke(recent, C.Pale, 0.55)
local recentText = Skin.text(recent, "", 13, {
	Font = Skin.bold,
	TextXAlignment = Enum.TextXAlignment.Center,
	Position = UDim2.fromOffset(8, 0),
	Size = UDim2.new(1, -16, 1, 0),
})

local revealLayer = Skin.frame(root, UDim2.fromScale(1, 1), nil, nil, nil, 1)
revealLayer.Name = "RollReveal"
revealLayer.ZIndex = 18

local overlay = Skin.frame(root, UDim2.fromScale(1, 1), nil, C.Ink, nil, 0.39)
overlay.Name = "NavigationOverlay"
overlay.Visible = false
overlay.Active = true
overlay.ZIndex = 24
local backdrop = Skin.create("TextButton", overlay, {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	Selectable = false,
	AutoButtonColor = false,
})
backdrop.Activated:Connect(function() open(nil) end)

local panel = Skin.frame(overlay, UDim2.fromOffset(680, 560), UDim2.fromScale(0.5, 0.5), C.Panel, 18, 0.025)
panel.Name = "FieldPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Active = true
panel.ZIndex = 2
Skin.stroke(panel, C.Gold, 0.45)
local panelHead = Skin.frame(panel, UDim2.new(1, -24, 0, 69), UDim2.fromOffset(12, 11), C.Ink, 12, 0.15)
Skin.stroke(panelHead, C.Line, 0.35)
local panelTitle = Skin.text(panelHead, "", 26, {
	Position = UDim2.fromOffset(14, 5),
	Size = UDim2.new(1, -71, 0, 33),
	TextColor3 = C.Pale,
	Font = Skin.heading,
})
local panelDescription = Skin.text(panelHead, "", 12, {
	Position = UDim2.fromOffset(14, 38),
	Size = UDim2.new(1, -71, 0, 26),
	TextColor3 = C.Muted,
	TextWrapped = true,
	TextTruncate = Enum.TextTruncate.None,
})
local close = Skin.button(panelHead, "×", function() open(nil) end, {
	size = UDim2.fromOffset(42, 42),
	position = UDim2.new(1, -53, 0.5, -21),
	textColor = C.Pale,
	textSize = 23,
})
close.Name = "CloseFieldPanel"

local scroll = Skin.create("ScrollingFrame", panel, {
	Name = "Page",
	Size = UDim2.new(1, -19, 1, -98),
	Position = UDim2.fromOffset(11, 89),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.fromOffset(0, 0),
	BorderSizePixel = 0,
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = C.Gold,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
})
context.scroll = scroll
Skin.padding(scroll, 3, 2)
Skin.list(scroll, 8)

local renderTimer = false
local function redrawSoon()
	if renderTimer or not activePanel then
		return
	end
	renderTimer = true
	task.delay(0.18, function()
		renderTimer = false
		if activePanel and not UserInputService:GetFocusedTextBox() then
			redraw(false)
		end
	end)
end

local function menu()
	local columns = if scroll.AbsoluteSize.X >= 610 then 3 elseif scroll.AbsoluteSize.X >= 350 then 2 else 1
	local grid = Skin.frame(scroll, UDim2.new(1, 0, 0, 0), nil, nil, nil, 1)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	Skin.create("UIGridLayout", grid, {
		CellPadding = UDim2.fromOffset(8, 8),
		CellSize = UDim2.new(1 / columns, -6, 0, 63),
		FillDirectionMaxCells = columns,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for index, item in ipairs(menuEntries) do
		local tile = Skin.button(grid, "", function() open(item[1]) end, {
			color = C.Inset,
			strokeColor = item[3],
			strokeTransparency = 0.59,
		})
		tile.LayoutOrder = index
		Skin.frame(tile, UDim2.fromOffset(3, 34), UDim2.fromOffset(10, 14), item[3], 2)
		Skin.text(tile, panelInfo[item[1]][1], 15, {
			Position = UDim2.fromOffset(23, 8),
			Size = UDim2.new(1, -31, 0, 22),
			Font = Skin.bold,
		})
		Skin.text(tile, item[2], 12, {
			Position = UDim2.fromOffset(23, 32),
			Size = UDim2.new(1, -31, 0, 20),
			TextColor3 = C.Muted,
		})
	end
end

local function eventPanel()
	local data = context.state
	local event = (Config.events or {})[data.eventId]
	local queue = Skin.frame(scroll, UDim2.new(1, 0, 0, 99), nil, C.Inset, 11)
	Skin.stroke(queue, if event then event.color else C.Line, 0.37)
	Skin.text(queue, if event then event.name else "Quiet skies", 18, {
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -28, 0, 30),
		Font = Skin.bold,
		TextColor3 = if event then event.color else C.Pale,
	})
	Skin.text(queue, if event then event.description else "The next event will appear here when it starts.", 14, {
		Position = UDim2.fromOffset(14, 42),
		Size = UDim2.new(1, -28, 0, 46),
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
	})
	for _, eventId in ipairs(Config.eventOrder or {}) do
		local definition = Config.events[eventId]
		local tile = Skin.frame(scroll, UDim2.new(1, 0, 0, 66), nil, C.Inset, 10)
		Skin.stroke(tile, definition.color, 0.72)
		Skin.text(tile, definition.name, 15, {
			Position = UDim2.fromOffset(13, 5),
			Size = UDim2.new(1, -26, 0, 24),
			Font = Skin.bold,
			TextColor3 = definition.color,
		})
		Skin.text(tile, definition.description, 12, {
			Position = UDim2.fromOffset(13, 30),
			Size = UDim2.new(1, -26, 0, 29),
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextColor3 = C.Muted,
		})
	end
	local boss = context.boss or data.boss
	if boss and (boss.active or (boss.hp and boss.hp > 0)) then
		local health = string.format("%s / %s HP", Skin.number(boss.hp), Skin.number(boss.maxHp))
		Skin.button(scroll, "Strike Banana Colossus  ·  " .. health, function() send("boss", {}) end, {
			primary = true,
			size = UDim2.new(1, 0, 0, 42),
		})
	elseif boss and boss.nextSpawn and boss.nextSpawn > workspace:GetServerTimeNow() then
		Skin.text(scroll, "Orchard Guardian returns in " .. Skin.duration(boss.nextSpawn - workspace:GetServerTimeNow()), 14, {
			Size = UDim2.new(1, 0, 0, 34),
			TextColor3 = C.Pale,
		})
	end
end

local panelRenderers = {
	Inventory = function() Panels.auras(scroll, context, false) end,
	Collection = function() Panels.auras(scroll, context, true) end,
	Quests = function() Panels.goals(scroll, context, true) end,
	Achievements = function() Panels.goals(scroll, context, false) end,
	Shop = function() Panels.shop(scroll, context) end,
	Gear = function() Panels.gear(scroll, context) end,
	Trade = function() Panels.trade(scroll, context) end,
	Settings = function() Panels.settings(scroll, context) end,
	Rankings = function() Panels.ranking(scroll, context) end,
	Atlas = function() Panels.atlas(scroll, context) end,
	Altar = function() Panels.altar(scroll, context) end,
	Museum = function() Panels.museum(scroll, context) end,
	History = function() Panels.history(scroll, context) end,
	Pity = function() Panels.pity(scroll, context) end,
	Events = eventPanel,
	Menu = menu,
}

redraw = function(reset)
	if not activePanel then
		return
	end
	local prevCanvas = if reset then Vector2.zero else scroll.CanvasPosition
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	panelTitle.Text = panelInfo[activePanel][1]
	panelDescription.Text = panelInfo[activePanel][2]
	panelRenderers[activePanel]()
	task.defer(function()
		if scroll.Parent then
			scroll.CanvasPosition = prevCanvas
		end
	end)
end
context.redraw = function() redraw(false) end

context.requestRank = function()
	context.ranking = nil
	redraw(false)
	send("rank", {id = context.rankId, scope = context.rankScope})
end

open = function(tab)
	if tab and not panelInfo[tab] then
		return
	end
	Audio.click()
	activePanel = tab
	overlay.Visible = tab ~= nil
	if tab then
		redraw(true)
		if tab == "Rankings" then
			send("rank", {id = context.rankId, scope = context.rankScope})
		end
	end
end
context.open = open

local eventText = ""
local eventAccent = C.Lavender
local recentToken = 0
local cooldown = 1.7
local requestExpires = 0
local ready = false
local auraArtStarted = false
local currentReveal
local previousCadenceText = ""

local function updateStatus()
	local data = context.state
	local settings = data.settings or {}
	local region = (Config.biomes or {})[data.zone]
	local luck = (data.progress or {}).luck
	local currencies = data.currencies or {}
	location.Text = if region then region.name else "Entering the archipelago…"
	luckValue.Text = if luck then string.format("%.2f×", luck) else "—"
	rollsValue.Text = Skin.number(data.rolls)
	goldValue.Text = Skin.number(currencies.Gold)
	autoButton.Text = if settings.auto then "AUTO ON" else "AUTO OFF"
	autoButton.TextColor3 = if settings.auto then C.Teal else C.Pale
	local aura = Catalog.byId[data.equipped]
	equippedValue.Text = if aura then aura.name else "None"
	equippedValue.TextColor3 = if aura then aura.color else C.Muted
	local epicMisses = (data.pity or {}).Epic
	pityButton.Text = if epicMisses then "PITY  " .. tostring(epicMisses) else "PITY"
	eventAccent = C.Lavender
	eventText = "World Events"
	local event = (Config.events or {})[data.eventId]
	if event then
		eventText = event.name
		eventAccent = event.color or C.Lavender
	end
	eventButton.TextColor3 = eventAccent
end

local function layout()
	local full = root.AbsoluteSize
	small = full.X < 710 or full.Y < 490
	local narrow = full.X < 420
	local edge = if small then 8 else 18
	header.Size = UDim2.new(1, -2 * edge, 0, if small then 52 else 62)
	header.Position = UDim2.fromOffset(edge, if small then 7 else 16)
	brand.TextSize = if narrow then 19 else 24
	brand.Position = UDim2.fromOffset(if narrow then 41 else 61, 2)
	brand.Size = UDim2.fromOffset(if narrow then math.max(109, full.X - 184) else 205, if narrow then 29 else 36)
	location.Position = UDim2.fromOffset(if narrow then 41 else 62, if small then 32 else 39)
	location.Size = UDim2.fromOffset(if narrow then math.max(75, full.X - 190) else 200, 14)
	location.TextSize = if narrow then 10 else 12
	seal.Size = if narrow then UDim2.fromOffset(24, 24) else UDim2.fromOffset(32, 32)
	seal.Position = UDim2.fromOffset(if narrow then 8 else 16, if small then 10 else 15)
	sealDiamond.Position = if narrow then UDim2.fromOffset(5.5, 5.5) else UDim2.fromOffset(9.5, 9.5)
	rightHeader.Size = UDim2.fromOffset(if small then 122 else 338, 42)
	rightHeader.Position = UDim2.new(1, if small then -129 else -351, 0.5, -21)
	local stats = {{luckBox, luckLabel, luckValue}, {rollsBox, rollsLabel, rollsValue}, {goldBox, goldLabel, goldValue}}
	for index, statParts in ipairs(stats) do
		local offset = if small then 62 else 114
		statParts[1].Position = UDim2.fromOffset((index - 1) * offset, 0)
		statParts[1].Size = UDim2.fromOffset(if small then 55 else 105, 42)
		statParts[2].TextSize = if small then 9 else 10
		statParts[3].TextSize = if small then 13 else 16
	end
	goldBox.Visible = not small

	if small then
		lanes.Position = UDim2.fromOffset(edge, 66)
		lanes.Size = UDim2.new(1, -2 * edge, 0, 46)
		laneLayout.FillDirection = Enum.FillDirection.Horizontal
		laneLayout.Padding = UDim.new(0, 3)
		for _, nav in ipairs(laneData) do
			local button = navButtons[nav[1]]
			button.Text = nav[3]
			button.TextSize = if narrow then 10 else 12
			button.Size = UDim2.new(1 / #laneData, -3, 0, 30)
		end
		eventButton.Position = UDim2.new(1, -edge - 155, 0, 118)
		eventButton.Size = UDim2.fromOffset(155, 35)
		eventButton.TextSize = 11
		auraBox.Visible = full.Y >= 510
		auraBox.Position = UDim2.fromOffset(edge, 118)
		auraBox.Size = UDim2.fromOffset(math.clamp(full.X - 181, 102, 210), 41)
		equippedValue.Position = UDim2.fromOffset(11, 19)
		equippedValue.TextSize = 12
		toastStack.Position = UDim2.new(1, -edge - 220, 0, 166)
		toastStack.Size = UDim2.fromOffset(220, 10)
		dock.Size = UDim2.fromOffset(math.clamp(full.X - 16, 244, 430), if full.Y < 420 then 61 else 69)
		dock.Position = UDim2.new(0.5, 0, 1, -8)
		rollCaption.TextSize = 25
		recent.Size = UDim2.fromOffset(math.clamp(full.X - 30, 236, 320), 34)
		recent.Position = UDim2.new(0.5, 0, 1, if full.Y < 420 then -76 else -84)
	else
		lanes.Position = UDim2.fromOffset(edge, 93)
		lanes.Size = UDim2.fromOffset(152, 300)
		laneLayout.FillDirection = Enum.FillDirection.Vertical
		laneLayout.Padding = UDim.new(0, 6)
		for _, nav in ipairs(laneData) do
			local button = navButtons[nav[1]]
			button.Text = nav[2]
			button.TextSize = 13
			button.Size = UDim2.new(1, 0, 0, 42)
		end
		eventButton.Position = UDim2.new(1, -246, 0, 92)
		eventButton.Size = UDim2.fromOffset(228, 40)
		eventButton.TextSize = 13
		auraBox.Visible = true
		auraBox.Position = UDim2.fromOffset(18, 402)
		auraBox.Size = UDim2.fromOffset(249, 52)
		equippedValue.Position = UDim2.fromOffset(11, 22)
		equippedValue.TextSize = 14
		toastStack.Position = UDim2.new(1, -308, 0, 144)
		toastStack.Size = UDim2.fromOffset(290, 10)
		dock.Size = UDim2.fromOffset(472, 83)
		dock.Position = UDim2.new(0.5, 0, 1, -18)
		rollCaption.TextSize = 29
		recent.Size = UDim2.fromOffset(315, 40)
		recent.Position = UDim2.new(0.5, 0, 1, -110)
	end

	panel.Size = UDim2.fromOffset(math.clamp(full.X - (if small then 16 else 130), 250, 690), math.clamp(full.Y - (if small then 18 else 94), 198, 635))
	panelHead.Size = UDim2.new(1, -24, 0, if full.Y < 460 then 52 else 69)
	panelTitle.TextSize = if narrow then 23 else 26
	panelDescription.Visible = full.Y >= 460
	scroll.Size = UDim2.new(1, -19, 1, if full.Y < 460 then -81 else -98)
	scroll.Position = UDim2.fromOffset(11, if full.Y < 460 then 72 else 89)
	if activePanel == "Menu" then
		redraw(false)
	end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
task.defer(layout)

local function tween(target, seconds, values)
	local motion = TweenService:Create(target, TweenInfo.new(seconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), values)
	motion:Play()
	return motion
end

local function destroyReveal()
	if currentReveal then
		currentReveal:Destroy()
		currentReveal = nil
	end
end

local function showRoll(result)
	local aura = Catalog.byId[result.id]
	if not aura then
		return
	end
	Audio.roll(aura)
	requestExpires = 0
	local values = context.state.settings or {}
	local dramatic = aura.rank >= 7 and not values.reducedFx
	local label = aura.name .. "  ·  " .. Skin.odds(result.odds)
	if result.sold then
		label ..= "  ·  Sold"
	elseif result.isNew then
		label ..= "  ·  New"
	end
	recentText.Text = label
	recentText.TextColor3 = aura.color:Lerp(C.Text, 0.23)
	recentStroke.Color = aura.color
	recent.Visible = true
	recentToken += 1
	local token = recentToken
	task.delay(if dramatic then 5.5 else 3.5, function()
		if token == recentToken then
			recent.Visible = false
		end
	end)

	destroyReveal()
	if (values.quick or values.reducedFx) and not dramatic then
		return
	end
	if activePanel and not dramatic then
		return
	end

	local topRank = dramatic and aura.rank >= 9
	revealLayer.ZIndex = if topRank then 30 else 18
	local layer = Skin.frame(revealLayer, UDim2.fromScale(1, 1), nil, C.Ink, nil, if topRank then 0.05 elseif dramatic then 0.35 else 1)
	layer.Name = "Acquisition"
	currentReveal = layer
	local roomHeight = math.floor(math.clamp(root.AbsoluteSize.Y * (if dramatic then 0.62 else 0.45), 160, 440))
	local roomWidth = math.floor(math.clamp(root.AbsoluteSize.X - 36, 236, if dramatic then 510 else 385))
	local stage = Skin.frame(layer, UDim2.fromOffset(roomWidth, roomHeight), UDim2.fromScale(0.5, 0.45), C.Panel, 17, if dramatic then 0.13 else 0.23)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.ClipsDescendants = true
	Skin.stroke(stage, aura.color, 0.23, if dramatic then 2 else 1)
	Skin.gradient(stage, Color3.fromRGB(248, 241, 246), Color3.fromRGB(116, 106, 157))

	local wash = Skin.frame(stage, UDim2.fromScale(1, 1), nil, aura.color, 17, 0.92)
	local lens = Skin.frame(wash, UDim2.fromOffset(roomHeight * 0.66, roomHeight * 0.66), UDim2.fromScale(0.5, 0.43), aura.color, 14, 0.89)
	lens.Rotation = 45
	lens.AnchorPoint = Vector2.new(0.5, 0.5)
	Skin.stroke(lens, aura.accent, 0.47)
	local viewport = Skin.create("ViewportFrame", stage, {
		Size = UDim2.new(1, 0, 1, -48),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Ambient = aura.color:Lerp(C.Text, 0.54),
		LightColor = aura.accent or C.Pale,
		LightDirection = Vector3.new(-0.5, -0.7, -0.8),
	})
	local world = Skin.create("WorldModel", viewport)
	local camera = Skin.create("Camera", viewport, {FieldOfView = if topRank then 36 else 42})
	local lookAt = Vector3.new(0, if topRank then 1.55 else 1.05, 0)
	camera.CFrame = CFrame.lookAt(Vector3.new(if dramatic then 8 else 4, if dramatic then 4.5 else 2.7, if topRank then 13 else 9), lookAt)
	viewport.CurrentCamera = camera
	AuraArt.reveal(aura, CFrame.identity, world)
	tween(camera, if dramatic then 1.7 else 0.44, {
		CFrame = CFrame.lookAt(Vector3.new(if dramatic then -3.3 else 0.4, if topRank then 2.8 else 2.1, if topRank then 12 else 8.8), lookAt),
	})

	local names = Skin.frame(stage, UDim2.new(1, -15, 0, 75), UDim2.new(0, 7, 1, -81), C.Ink, 9, 0.12)
	Skin.stroke(names, aura.color, 0.56)
	Skin.text(names, string.upper(aura.tier), 11, {
		Size = UDim2.new(1, 0, 0, 14),
		Position = UDim2.fromOffset(0, 6),
		Font = Skin.bold,
		TextColor3 = aura.color,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Skin.text(names, aura.name, if roomWidth < 310 then 22 else 30, {
		Size = UDim2.new(1, -14, 0, 30),
		Position = UDim2.fromOffset(7, 21),
		Font = Skin.heading,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Skin.text(names, Skin.odds(result.odds) .. (if result.isNew then "  ·  New discovery" elseif result.sold then "  ·  Auto sold" else ""), 12, {
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.fromOffset(0, 53),
		TextColor3 = aura.color:Lerp(C.Text, 0.35),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	if dramatic then
		local skip = Skin.button(stage, "Skip", function()
			if currentReveal == layer then
				destroyReveal()
			end
		end, {
			size = UDim2.fromOffset(59, 34),
			position = UDim2.new(1, -65, 0, 6),
			textColor = C.Muted,
		})
		skip.ZIndex = 5
	end
	stage.Position = UDim2.fromScale(0.5, 0.48)
	tween(stage, 0.32, {Position = UDim2.fromScale(0.5, 0.43)})
	task.delay(if dramatic then 3.25 elseif values.fast then 0.49 else 0.94, function()
		if currentReveal == layer then
			destroyReveal()
		end
	end)
end

local function performRoll()
	if not ready or workspace:GetServerTimeNow() < (context.state.nextRollAt or 0) or os.clock() < requestExpires then
		return
	end
	requestExpires = os.clock() + 1.15
	Audio.windup()
	send("roll", {})
end
rollButton.Activated:Connect(performRoll)

UserInputService.InputBegan:Connect(function(input, wasProcessed)
	if wasProcessed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.R and not activePanel then
		performRoll()
	elseif input.KeyCode == Enum.KeyCode.I then
		open(if activePanel == "Inventory" then nil else "Inventory")
	elseif input.KeyCode == Enum.KeyCode.Tab then
		if not activePanel then
			open("Menu")
		end
	elseif input.KeyCode == Enum.KeyCode.Escape then
		if currentReveal then
			destroyReveal()
		end
		if activePanel then
			open(nil)
		end
	end
end)

local function applyPatch(data)
	local state = context.state
	for key, value in pairs(data) do
		if key ~= "changedAura" and key ~= "removedAura" then
			state[key] = value
		end
	end
	local changed = data.changedAura
	if changed then
		state.inventory = state.inventory or {}
		state.discovered = state.discovered or {}
		state.inventory[changed.id] = changed.inventory or nil
		if changed.discovered then
			state.discovered[changed.id] = changed.discovered
		end
	end
	if data.removedAura and state.inventory then
		state.inventory[data.removedAura] = nil
	end
end

local function refresh(isPatch)
	ready = true
	cooldown = tonumber(context.state.cooldown) or cooldown
	updateStatus()
	Audio.update(context.state)
	if not isPatch or (activePanel ~= "Menu" and activePanel ~= "Rankings" and activePanel ~= "Trade" and activePanel ~= "Settings") then
		redrawSoon()
	end
	if not auraArtStarted then
		auraArtStarted = true
		AuraArt.start(Catalog, function() return context.state.settings or {} end)
	end
end

updateRemote.OnClientEvent:Connect(function(kind, data)
	if kind == "state" and type(data) == "table" then
		context.state = data
		for _, goal in ipairs((data.progress or {}).goals or {}) do
			if goal.claimed and (claimRequests[goal.id] or 0) > os.clock() then
				claimRequests[goal.id] = nil
				Audio.milestone()
			end
		end
		if data.boss then
			context.boss = data.boss
		end
		refresh()
	elseif kind == "patch" and type(data) == "table" then
		applyPatch(data)
		refresh(true)
	elseif kind == "roll" and type(data) == "table" then
		showRoll(data)
	elseif kind == "notice" and type(data) == "table" then
		toast(data.text, C.Teal)
	elseif kind == "error" and type(data) == "table" then
		requestExpires = 0
		toast(data.text, C.Rose)
	elseif kind == "event" and type(data) == "table" then
		context.state.eventId = data.id
		context.state.eventEndsAt = data.endsAt
		local event = Config.events[data.id]
		if event then
			toast(event.name .. " has started", event.color)
		end
		updateStatus()
		Audio.update(context.state)
		redrawSoon()
	elseif kind == "rare" and type(data) == "table" then
		local aura = Catalog.byId[data.id]
		local settings = context.state.settings or {}
		if settings.notices ~= false and aura then
			toast(tostring(data.player) .. " found " .. aura.name .. "  ·  " .. aura.tier, aura.color)
		end
	elseif kind == "open" and type(data) == "string" then
		open(data)
	elseif kind == "ranking" and type(data) == "table" then
		if data.id == context.rankId and data.scope == context.rankScope then
			context.ranking = data
			redrawSoon()
		end
	elseif kind == "trade" and type(data) == "table" then
		context.trade = data
		if data.status == "request" and data.incoming then
			toast(data.partner.name .. " sent a trade request.", C.Lavender)
			if not activePanel then
				open("Trade")
			end
		elseif data.status == "closed" and data.message then
			toast(data.message, if data.success then C.Teal else C.Muted)
		end
		if activePanel == "Trade" then
			redraw(false)
		end
	elseif kind == "boss" and type(data) == "table" then
		context.boss = data
		if activePanel == "Events" then
			redrawSoon()
		end
	end
end)

Players.PlayerAdded:Connect(function()
	if activePanel == "Trade" then
		redrawSoon()
	end
end)
Players.PlayerRemoving:Connect(function()
	if activePanel == "Trade" then
		redrawSoon()
	end
end)

local elapsed = 0
RunService.Heartbeat:Connect(function(delta)
	elapsed += delta
	if elapsed < 0.09 then
		return
	end
	elapsed = 0
	local remaining = math.max((context.state.nextRollAt or 0) - workspace:GetServerTimeNow(), 0)
	local loading = not ready
	local rolling = not loading and requestExpires > os.clock()
	rollCaption.Text = if loading then "LOADING" elseif rolling then "ROLLING" else "ROLL"
	local caption
	if loading then
		caption = "CONNECTING"
	elseif rolling then
		caption = "AWAITING REVEAL"
	elseif remaining > 0.1 then
		caption = string.format("NEXT ROLL  %.1fs", remaining)
	else
		caption = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "DRAW AN AURA" else "R  ·  DRAW AN AURA"
	end
	if caption ~= previousCadenceText then
		previousCadenceText = caption
		rollHint.Text = caption
	end
	meter.Size = UDim2.new(math.clamp(1 - remaining / math.max(cooldown, 0.1), 0, 1) * 0.8, 0, 0, 2)
	local ends = context.state.eventEndsAt
	local stillActive = context.state.eventId and type(ends) == "number" and ends > workspace:GetServerTimeNow()
	eventButton.Text = if stillActive then eventText .. "  ·  " .. Skin.duration(ends - workspace:GetServerTimeNow()) else eventText
end)

send("snapshot", {})
task.delay(4, function()
	if not ready then
		send("snapshot", {})
	end
end)

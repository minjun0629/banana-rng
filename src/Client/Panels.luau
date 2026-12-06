local Players = game:GetService("Players")

local Skin = require(script.Parent.Skin)

local Panels = {}
local C = Skin.colors
local PAGE_SIZE = 18
local PITY_CAPS = {Epic = 32, Legendary = 145, Mythical = 520, Divine = 1500}

local function title(parent, text, color)
	local label = Skin.text(parent, text, 14, {
		Size = UDim2.new(1, 0, 0, 29),
		Font = Skin.bold,
		TextColor3 = color or C.Gold,
	})
	return label
end

local function body(parent, text, height, color)
	return Skin.text(parent, text, 13, {
		Size = UDim2.new(1, 0, 0, height or 36),
		TextColor3 = color or C.Muted,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
	})
end

local function column(parent, padding)
	local frame = Skin.frame(parent, UDim2.new(1, 0, 0, 0), nil, nil, nil, 1)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	Skin.list(frame, padding or 7)
	return frame
end

local function card(parent, accent)
	local frame = column(parent, 6)
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = C.Inset
	Skin.padding(frame, 13, 10)
	Skin.corner(frame, 12)
	Skin.stroke(frame, accent or C.Line, 0.45)
	return frame
end

local function row(parent, height)
	return Skin.frame(parent, UDim2.new(1, 0, 0, height), nil, nil, nil, 1)
end

local function chain(parent, options)
	local frame = row(parent, 43)
	local count = #options
	for index, option in ipairs(options) do
		local button = Skin.button(frame, option[1], option[2], {
			primary = option[3],
			size = UDim2.new(1 / count, -5, 1, 0),
			position = UDim2.new((index - 1) / count, if index > 1 then 3 else 0, 0, 0),
		})
		if option.disabled then
			button.Active = false
			button.Selectable = false
			button.TextColor3 = C.Quiet
			button.BackgroundColor3 = C.Panel
		end
	end
	return frame
end

local function progress(parent, current, target, color)
	local fraction = math.clamp(current / math.max(target, 1), 0, 1)
	local track = Skin.frame(parent, UDim2.new(1, 0, 0, 5), nil, C.Line, 3)
	if fraction > 0 then
		Skin.frame(track, UDim2.fromScale(fraction, 1), nil, color or C.Gold, 3)
	end
end

local function ordered(map)
	local items = {}
	for id, value in pairs(map or {}) do
		table.insert(items, {id = id, value = value})
	end
	table.sort(items, function(a, b)
		local av = type(a.value) == "table" and a.value or {}
		local bv = type(b.value) == "table" and b.value or {}
		if av.order and bv.order and av.order ~= bv.order then
			return av.order < bv.order
		end
		if av.price and bv.price and av.price ~= bv.price then
			return av.price < bv.price
		end
		return (av.name or a.id) < (bv.name or b.id)
	end)
	return items
end

local function rewardText(reward)
	local parts = {}
	for _, currency in ipairs({"Gold", "Essence", "Crystal"}) do
		if reward[currency] then
			table.insert(parts, Skin.number(reward[currency]) .. " " .. currency)
		end
	end
	if reward.title then
		table.insert(parts, "Title")
	end
	if reward.cosmetic then
		table.insert(parts, "Cosmetic")
	end
	return table.concat(parts, "  ·  ")
end

local function itemEffects(item)
	local effects = {}
	if item.luck and item.luck ~= 0 then
		table.insert(effects, string.format("+%.2g Luck", item.luck))
	end
	if item.speed and item.speed ~= 0 then
		table.insert(effects, string.format("+%.0f%% Roll speed", item.speed * 100))
	end
	if item.eventBonus and item.eventBonus ~= 0 then
		table.insert(effects, string.format("+%.0f%% Event luck", item.eventBonus * 100))
	end
	if item.duration then
		table.insert(effects, Skin.duration(item.duration))
	end
	return table.concat(effects, "  ·  ")
end

local function price(item)
	return Skin.number(item.price or 0) .. " " .. (item.currency or "Gold")
end

local function send(ctx, action, id)
	ctx.send(action, {id = id})
end

local function auraName(ctx, id)
	local aura = ctx.catalog.byId[id]
	return if aura then aura.name else id or "None"
end

local function sigil(parent, aura, locked)
	local color = if locked then C.Line else aura.color
	local base = Skin.frame(parent, UDim2.fromOffset(39, 39), UDim2.fromOffset(9, 8), color:Lerp(C.Ink, 0.83), 9)
	Skin.stroke(base, color, 0.55)
	local diamond = Skin.frame(base, UDim2.fromOffset(14, 14), UDim2.fromOffset(12.5, 12.5), color, 2)
	diamond.Rotation = 45 + (aura.seed or 1) % 4 * 8
	Skin.stroke(diamond, color:Lerp(C.Text, 0.35), 0.45)
	if not locked then
		Skin.gradient(diamond, aura.accent or C.Pale, color)
		diamond.BackgroundTransparency = 0.58
		Skin.text(base, aura.icon or "◆", 17, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = aura.accent or C.Pale,
			Font = Enum.Font.SourceSansBold,
		})
		local fleck = Skin.frame(base, UDim2.fromOffset(4, 4), UDim2.fromOffset(28, 8), aura.accent or C.Pale, 1)
		fleck.Rotation = 45
	end
	return base
end

local function resultRow(parent, aura, info, locked, use)
	local button = Skin.button(parent, "", use, {
		color = C.Inset,
		strokeColor = if locked then C.Line else aura.color,
		strokeTransparency = 0.67,
		size = UDim2.new(1, 0, 0, 55),
	})
	sigil(button, aura, locked)
	Skin.text(button, if locked then "Undiscovered aura" else aura.name, 15, {
		Position = UDim2.fromOffset(57, 6),
		Size = UDim2.new(1, -67, 0, 21),
		Font = Skin.bold,
		TextColor3 = if locked then C.Muted else C.Text,
	})
	Skin.text(button, info, 12, {
		Position = UDim2.fromOffset(57, 29),
		Size = UDim2.new(1, -67, 0, 18),
		TextColor3 = if locked then C.Quiet else aura.color:Lerp(C.Text, 0.2),
	})
	return button
end

local function details(parent, ctx, aura, library)
	local status = ctx.state
	local owned = (status.inventory or {})[aura.id]
	local seen = (status.discovered or {})[aura.id]
	local first = (seen or owned or {}).first
	local count = if owned then owned.count else 0
	local frame = card(parent, aura.color)
	title(frame, aura.name, aura.color)
	body(frame, aura.description or aura.tier, 43)
	local base = if aura.craftOnly then "Altar recipe" else Skin.odds(aura.baseOdds) .. " base"
	local currentOdds = (status.liveOdds or {})[aura.id]
	local live = if currentOdds then Skin.odds(currentOdds) .. " now" elseif aura.craftOnly then "Craft the recipe" else "Outside current pool"
	body(frame, string.format("%s  ·  %s  ·  %s", aura.tier, base, live), 35)
	if first then
		body(frame, string.format("First seen %s  ·  %s finds  ·  %s owned", Skin.date(first), Skin.number((seen or owned).total), Skin.number(count)), 30)
	end
	if not library and count > 0 then
		local starred = (status.favorites or {})[aura.id]
		local equipped = status.equipped == aura.id
		chain(frame, {
			{if equipped then "Unequip" else "Equip aura", function()
				send(ctx, "equip", aura.id)
			end, true},
			{if starred then "Unfavorite" else "Favorite", function()
				send(ctx, "favorite", aura.id)
			end},
		})
		chain(frame, {
			{"Sell one", function()
				ctx.send("sell", {id = aura.id, count = 1})
			end, disabled = starred or equipped},
			{"Salvage one", function()
				ctx.send("salvage", {id = aura.id, count = 1})
			end, disabled = starred or equipped},
		})
	end
	return frame
end

local function rarityName(ctx, rank)
	local tier = ctx.catalog.tiers[rank]
	return tier and (tier.name or tier.id) or "All rarities"
end

function Panels.auras(parent, ctx, collection)
	local state = ctx.state
	local inventory = state.inventory or {}
	local discovered = state.discovered or {}
	local progressState = state.progress or {}
	local tab = if collection then "Collection" else "Inventory"
	local query = ctx.queries[tab]
	local filter = ctx.filters[tab]
	local sort = ctx.sorts[tab]
	local shownCount = ctx.pageLimits[tab]
	if collection then
		local summary = card(parent, C.Gold)
		title(summary, string.format("%d / %d discovered", progressState.collectionCount or 0, progressState.collectionTotal or #ctx.catalog.list))
		progress(summary, progressState.collectionCount or 0, progressState.collectionTotal or #ctx.catalog.list, C.Gold)
		local cells = {}
		local tierCounts = progressState.collectionByRank or {}
		for index, tier in ipairs(ctx.catalog.tiers) do
			local entry = tierCounts[index] or tierCounts[tier.id] or {}
			if type(entry) == "number" then
				entry = {count = entry}
			end
			table.insert(cells, string.format("%s %d/%d", tier.name or tier.id, entry.collected or entry.count or entry.current or 0, entry.total or entry.target or 0))
		end
		for from = 1, #cells, 3 do
			body(summary, table.concat(cells, "  ·  ", from, math.min(from + 2, #cells)), 28)
		end
	else
		local total = 0
		for _ in pairs(inventory) do
			total += 1
		end
		local summary = card(parent)
		title(summary, string.format("%d / %d storage slots used", total, progressState.capacity or 120))
	end

	local input = Skin.input(parent, "Search by name, biome or rarity", {text = query})
	local filters = row(parent, 40)
	local results = column(parent, 7)
	local selected = ctx.selected[tab]

	local function rebuild()
		for _, child in ipairs(results:GetChildren()) do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		local visible = {}
		local needle = string.lower(query)
		for _, aura in ipairs(ctx.catalog.list) do
			local owned = inventory[aura.id]
			local seen = discovered[aura.id]
			local tags = string.lower(aura.name .. " " .. aura.tier .. " " .. (aura.biome or ""))
			local searchTags = tags
			if collection and not seen and not owned then
				searchTags = string.lower(aura.tier .. " " .. (aura.biome or ""))
			end
			local matches = (filter == 0 or aura.rank == filter) and (needle == "" or string.find(searchTags, needle, 1, true))
			if (collection or owned) and matches then
				table.insert(visible, aura)
			end
		end
		table.sort(visible, function(a, b)
			if sort == 1 and a.name ~= b.name then
				return a.name < b.name
			end
			if sort == 2 then
				local sa = (discovered[a.id] or inventory[a.id] or {}).last or 0
				local sb = (discovered[b.id] or inventory[b.id] or {}).last or 0
				if sa ~= sb then
					return sa > sb
				end
			end
			if a.rank ~= b.rank then
				return a.rank > b.rank
			end
			if a.weight ~= b.weight then
				return a.weight < b.weight
			end
			return a.id < b.id
		end)

		local selectedAura = ctx.catalog.byId[selected]
		if selectedAura and (inventory[selected] or (collection and discovered[selected])) then
			details(results, ctx, selectedAura, collection)
		end

		for index = 1, math.min(shownCount, #visible) do
			local aura = visible[index]
			local owned = inventory[aura.id]
			local locked = not owned and not discovered[aura.id]
			local info = aura.tier .. "  ·  " .. (if aura.craftOnly then "Altar recipe" else Skin.odds(aura.baseOdds))
			if not collection and owned then
				info ..= "  ·  ×" .. Skin.number(owned.count)
				if (state.favorites or {})[aura.id] then
					info ..= "  ·  Favorite"
				end
			end
			if state.equipped == aura.id then
				info ..= "  ·  Equipped"
			end
			resultRow(results, aura, info, locked, function()
				if not locked then
					selected = if selected == aura.id then nil else aura.id
					ctx.selected[tab] = selected
					rebuild()
					ctx.scroll.CanvasPosition = Vector2.zero
				end
			end)
		end
		if #visible == 0 then
			body(results, if collection then "No auras match these filters." else "No owned auras match these filters. Roll to find an aura.", 56)
		elseif #visible > shownCount then
			chain(results, {{"Show more", function()
				shownCount += PAGE_SIZE
				ctx.pageLimits[tab] = shownCount
				rebuild()
			end}})
		end
	end

	local names = {"Rarest first", "Name", "Most recent"}
	Skin.button(filters, rarityName(ctx, filter), function(button)
		filter = (filter + 1) % (#ctx.catalog.tiers + 1)
		ctx.filters[tab] = filter
		ctx.pageLimits[tab] = PAGE_SIZE
		shownCount = PAGE_SIZE
		button.Text = rarityName(ctx, filter)
		rebuild()
	end, {size = UDim2.new(0.5, -4, 1, 0)})
	Skin.button(filters, names[sort + 1], function(button)
		sort = (sort + 1) % #names
		ctx.sorts[tab] = sort
		button.Text = names[sort + 1]
		rebuild()
	end, {size = UDim2.new(0.5, -4, 1, 0), position = UDim2.new(0.5, 4, 0, 0)})

	input:GetPropertyChangedSignal("Text"):Connect(function()
		query = input.Text
		ctx.queries[tab] = query
		shownCount = PAGE_SIZE
		ctx.pageLimits[tab] = PAGE_SIZE
		rebuild()
	end)
	rebuild()
end

function Panels.goals(parent, ctx, daily)
	local goalEntries = (ctx.state.progress or {}).goals or {}
	local kinds = if daily then {"Daily"} else {"Achievement", "Collection"}
	local resetAt = (ctx.state.progress or {}).dailyResetAt
	if daily and resetAt then
		body(parent, "Daily objectives reset at " .. os.date("!%H:%M UTC", resetAt) .. ".", 29)
	end
	for _, kind in ipairs(kinds) do
		title(parent, if kind == "Daily" then "Daily objectives" elseif kind == "Collection" then "Collection milestones" else "Achievements")
		for _, goal in ipairs(goalEntries) do
			if goal.kind == kind then
				local tile = card(parent, if goal.current >= goal.target then C.Teal else nil)
				title(tile, goal.name, C.Text)
				body(tile, goal.description or "", 38)
				progress(tile, goal.current, goal.target, C.Teal)
				body(tile, string.format("%s / %s  ·  %s", Skin.number(goal.current), Skin.number(goal.target), rewardText(goal.reward or {})), 35)
				if goal.claimed or goal.current >= goal.target then
					chain(tile, {{if goal.claimed then "Claimed" else "Claim reward", function()
						send(ctx, "claim", goal.id)
					end, not goal.claimed, disabled = goal.claimed}})
				end
			end
		end
	end
	if #goalEntries == 0 then
		body(parent, "Objectives appear once your progress is loaded.", 42)
	end
end

function Panels.shop(parent, ctx)
	local wallet = ctx.state.currencies or {}
	local summary = card(parent, C.Gold)
	title(summary, "Wallet")
	body(summary, string.format("%s Gold  ·  %s Essence  ·  %s Crystal", Skin.number(wallet.Gold or 0), Skin.number(wallet.Essence or 0), Skin.number(wallet.Crystal or 0)), 38)
	if (wallet.Patron or 0) > 0 then
		body(summary, Skin.number(wallet.Patron) .. " Patron credits", 24, C.Lavender)
	end

	title(parent, "Potions")
	for _, entry in ipairs(ordered(ctx.config.potions)) do
		local id, item = entry.id, entry.value
		local count = (ctx.state.potions or {})[id] or 0
		local tile = card(parent)
		title(tile, item.name, C.Text)
		body(tile, item.description or "", 36)
		local active = (ctx.state.activePotions or {})[item.group or id]
		local activeSeconds = if active and active.id == id then active.endsAt - workspace:GetServerTimeNow() else 0
		local duration = if activeSeconds > 0 then "  ·  Active " .. Skin.duration(activeSeconds) else ""
		body(tile, itemEffects(item) .. "  ·  " .. tostring(count) .. " owned" .. duration, 30, C.Teal)
		body(tile, string.format("%s family · One active potion per family", item.group or "Potion"), 25)
		chain(tile, {
			{"Buy · " .. price(item), function() send(ctx, "buy", id) end, true, disabled = (wallet[item.currency or "Gold"] or 0) < (item.price or 0)},
			{"Use potion", function() send(ctx, "usePotion", id) end, disabled = count == 0},
		})
	end

	title(parent, "Cosmetics")
	for _, entry in ipairs(ordered(ctx.config.cosmetics)) do
		local id, item = entry.id, entry.value
		local owned = (ctx.state.cosmetics or {})[id]
		local worn = ctx.state.equippedCosmetic == id
		local tile = card(parent)
		title(tile, item.name, C.Text)
		body(tile, item.description or "", 36)
		if owned or item.price then
			chain(tile, {{if owned then (if worn then "Remove cosmetic" else "Equip cosmetic") else "Buy · " .. price(item), function()
				send(ctx, if owned then "equipCosmetic" else "buyCosmetic", id)
			end, true, disabled = not owned and (wallet[item.currency or "Gold"] or 0) < (item.price or 0)}})
		end
	end

	local paidAvailable = false
	for _, group in ipairs({ctx.config.passes or {}, ctx.config.products or {}}) do
		for _, entry in ipairs(ordered(group)) do
			local id, item = entry.id, entry.value
			if (item.assetId or item.robuxId or item.marketplaceId or 0) > 0 then
				if not paidAvailable then
					title(parent, "Robux offers")
					paidAvailable = true
				end
				local tile = card(parent, C.Lavender)
				title(tile, item.name, C.Text)
				body(tile, item.description or "", 40)
				chain(tile, {{"View Roblox price", function()
					send(ctx, "prompt", id)
				end}})
			end
		end
	end
end

function Panels.gear(parent, ctx)
	local ownedGear = ctx.state.gear or {}
	local wallet = ctx.state.currencies or {}
	for _, entry in ipairs(ordered(ctx.config.gear)) do
		local id, item = entry.id, entry.value
		local owned = ownedGear[id]
		local worn = ctx.state.equippedGear == id
		local tile = card(parent, if worn then C.Gold else nil)
		title(tile, item.name, C.Text)
		body(tile, item.description or "", 38)
		body(tile, itemEffects(item), 30, C.Teal)
		chain(tile, {{if owned then (if worn then "Remove equipment" else "Equip") else "Buy · " .. price(item), function()
			send(ctx, if owned then "equipGear" else "buy", id)
		end, true, disabled = not owned and (wallet[item.currency or "Gold"] or 0) < (item.price or 0)}})
	end

	title(parent, "Titles")
	for id, owned in pairs(ctx.state.titles or {}) do
		if owned then
			local worn = ctx.state.equippedTitle == id
			chain(parent, {{if worn then "Remove title · " .. id else "Wear title · " .. id, function()
				send(ctx, "equipTitle", id)
			end}})
		end
	end
end

function Panels.atlas(parent, ctx)
	local current = ctx.state.zone
	for _, entry in ipairs(ordered(ctx.config.biomes)) do
		local id, biome = entry.id, entry.value
		local tile = card(parent, biome.color)
		title(tile, biome.name or id, biome.color or C.Text)
		body(tile, biome.description or "Travel to this region to change the eligible aura pool.", 39)
		local quest = biome.quest
		if type(quest) == "string" then
			body(tile, quest, 34, C.Teal)
		end
		local needed = biome.requiredCollection or 0
		local collected = (ctx.state.progress or {}).collectionCount or 0
		local locked = needed > collected and ctx.state.eventId ~= biome.accessEvent
		if needed > 0 then
			local entryEvent = (ctx.config.events or {})[biome.accessEvent]
			body(tile, string.format("Discover %d auras or enter during %s.", needed, entryEvent and entryEvent.name or "its world event"), 36, C.Gold)
		end
		if biome.luck and biome.luck > 0 then
			body(tile, string.format("+%.2f Luck in this region", biome.luck), 25, C.Teal)
		end
		chain(tile, {{if id == current then "Current region" elseif locked then "Locked" else "Travel", function() send(ctx, "travel", id) end, true, disabled = id == current or locked}})
	end
end

function Panels.altar(parent, ctx)
	for _, entry in ipairs(ordered(ctx.config.recipes)) do
		local id, recipe = entry.id, entry.value
		local tile = card(parent, C.Gold)
		title(tile, recipe.name or auraName(ctx, recipe.output), C.Text)
		body(tile, recipe.description or "", 40)
		title(tile, string.format("%s  ·  %s", recipe.kind or "Fusion", auraName(ctx, recipe.output)), C.Teal)
		local possible = true
		for _, ingredient in ipairs(recipe.ingredients or {}) do
			local owned = ((ctx.state.inventory or {})[ingredient.id] or {}).count or 0
			possible = possible and owned >= ingredient.count and not (ctx.state.favorites or {})[ingredient.id] and ctx.state.equipped ~= ingredient.id
			body(tile, string.format("%s  ×%d  ·  %s owned", auraName(ctx, ingredient.id), ingredient.count, Skin.number(owned)), 24)
		end
		local balance = (ctx.state.currencies or {})[recipe.currency or "Essence"] or 0
		possible = possible and balance >= (recipe.price or 0)
		chain(tile, {{"Offer · " .. price(recipe), function() send(ctx, "craft", id) end, true, disabled = not possible}})
	end
end

function Panels.museum(parent, ctx)
	local displayed = ctx.state.museum or {}
	local limit = (ctx.state.progress or {}).museumLimit or 5
	local summary = card(parent, C.Lavender)
	title(summary, string.format("%d / %d exhibits", #displayed, limit))
	body(summary, "Select an owned aura to exhibit it in your gallery. An exhibit stays in your inventory.", 47)
	for _, id in ipairs(displayed) do
		local aura = ctx.catalog.byId[id]
		if aura then
			resultRow(parent, aura, "Remove from gallery", false, function() send(ctx, "exhibit", id) end)
		end
	end
	if #displayed >= limit then
		body(parent, "Remove an exhibit to free up a display slot.", 40)
		return
	end
	title(parent, "Owned auras")
	local owned = {}
	for id, entry in pairs(ctx.state.inventory or {}) do
		local aura = ctx.catalog.byId[id]
		if aura and entry.count > 0 and not table.find(displayed, id) then
			table.insert(owned, aura)
		end
	end
	table.sort(owned, function(a, b)
		return a.weight < b.weight
	end)
	for index = 1, math.min(ctx.museumLimit or PAGE_SIZE, #owned) do
		local aura = owned[index]
		resultRow(parent, aura, "Add to gallery", false, function() send(ctx, "exhibit", aura.id) end)
	end
	if #owned > (ctx.museumLimit or PAGE_SIZE) then
		chain(parent, {{"Show more auras", function()
			ctx.museumLimit = (ctx.museumLimit or PAGE_SIZE) + PAGE_SIZE
			ctx.redraw()
		end}})
	end
end

local function settingsAction(ctx, key, value)
	ctx.send("settings", {key = key, value = value})
end

function Panels.settings(parent, ctx)
	local values = ctx.state.settings or {}
	local optionGroups = {
		{"Roll controls", {
			{"auto", "Auto Roll", "Repeat rolls while this session is active."},
			{"fast", "Fast Roll", "Use a shorter reveal."},
			{"quick", "Quick Roll", "Use a compact reveal for routine results."},
		}},
		{"Presentation", {
			{"reducedFx", "Reduced effects", "Simplifies particles and skips large screen motion."},
			{"mute", "Mute game audio", "Pause ambient music and roll effects."},
			{"notices", "Rare announcements", "Show rare aura finds from around this server."},
		}},
	}
	for _, group in ipairs(optionGroups) do
		title(parent, group[1])
		for _, option in ipairs(group[2]) do
			local key = option[1]
			local enabled = values[key] == true
			local tile = card(parent)
			title(tile, option[2], C.Text)
			body(tile, option[3], 35)
			chain(tile, {{if enabled then "On" else "Off", function()
				settingsAction(ctx, key, not enabled)
			end, enabled}})
		end
	end

	title(parent, "Auto Sell and stop conditions")
	local autoSell = card(parent)
	local below = values.sellBelow or 0
	local protect = values.protectRank or 4
	body(autoSell, "Favorites and protected rarities stay in your inventory.", 38)
	chain(autoSell, {{if below <= 1 then "Auto Sell off" else "Sell below " .. rarityName(ctx, below), function()
		settingsAction(ctx, "sellBelow", if below >= #ctx.catalog.tiers then 0 else math.max(2, below + 1))
	end}})
	chain(autoSell, {{"Protect " .. rarityName(ctx, protect) .. " and up", function()
		settingsAction(ctx, "protectRank", (protect % #ctx.catalog.tiers) + 1)
	end}})

	local stopAura = values.stopAura
	local stopTile = card(parent)
	body(stopTile, if stopAura and stopAura ~= "" then "Auto Roll stops on " .. auraName(ctx, stopAura) .. "." else "Auto Roll has no aura stop condition.", 42)
	local search = Skin.input(stopTile, "Type the full aura name")
	local buttons = chain(stopTile, {
		{"Set stop aura", function()
			local query = search.Text:lower():match("^%s*(.-)%s*$")
			for _, aura in ipairs(ctx.catalog.list) do
				if aura.name:lower() == query or aura.id:lower() == query then
					settingsAction(ctx, "stopAura", aura.id)
					return
				end
			end
			ctx.toast("Enter a full aura name from the collection.", C.Rose)
		end, true},
		{"Clear", function() settingsAction(ctx, "stopAura", "") end},
	})
	buttons.Name = "StopAuraControls"
end

function Panels.history(parent, ctx)
	local data = ctx.state
	local headline = card(parent, C.Gold)
	title(headline, "Roll record")
	body(headline, string.format("%s rolls  ·  %s longest streak", Skin.number(data.rolls or 0), Skin.number(data.bestStreak or 0)), 36)
	local best = ctx.catalog.byId[data.bestAura]
	if best then
		body(headline, best.name .. "  ·  " .. Skin.odds(data.bestOdds), 34, best.color)
	end
	if #(data.history or {}) == 0 then
		body(parent, "Your first roll will appear here.", 42)
	end
	for _, entry in ipairs(data.history or {}) do
		local aura = ctx.catalog.byId[entry.id]
		if aura then
			resultRow(parent, aura, Skin.odds(entry.odds) .. "  ·  " .. Skin.date(entry.time) .. (if entry.sold then "  ·  Auto sold" else ""), false, function()
				ctx.selected.Collection = aura.id
				ctx.open("Collection")
			end)
		end
	end
end

function Panels.ranking(parent, ctx)
	local scope = ctx.rankScope
	local id = ctx.rankId
	local categories = ctx.config.rankingOrder or {}
	local category = (ctx.config.rankings or {})[id]
	local selection = card(parent)
	chain(selection, {
		{"This server", function()
			ctx.rankScope = "server"
			ctx.requestRank()
		end, scope == "server"},
		{"Global", function()
			ctx.rankScope = "global"
			ctx.requestRank()
		end, scope == "global"},
	})
	chain(selection, {{
		if category then category.name else "Category",
		function()
			local index = table.find(categories, id) or 0
			ctx.rankId = categories[index % math.max(1, #categories) + 1] or "rolls"
			ctx.requestRank()
		end,
	}})
	if category and category.description then
		body(selection, category.description, 35)
	end
	local data = ctx.ranking
	local matches = data and data.scope == scope and data.id == id
	if not matches then
		body(parent, "Loading rankings…", 40)
		return
	end
	local entries = data.entries or {}
	if #entries == 0 then
		body(parent, data.error or "No published scores for this board yet.", 45)
	end
	for index, entry in ipairs(entries) do
		local tile = card(parent, if index == 1 then C.Gold else nil)
		title(tile, string.format("%02d  %s", index, entry.name or tostring(entry.userId)), if index == 1 then C.Gold else C.Text)
		local value = entry.value
		local text = if id == "rarity" then Skin.odds(value) elseif id == "luck" then string.format("%.2f× Luck", value) else Skin.number(value)
		body(tile, text, 27)
	end
end

local function offerList(parent, ctx, heading, items, tint)
	local tile = card(parent, tint)
	title(tile, heading, tint)
	if not next(items) then
		body(tile, "No auras offered", 27)
		return
	end
	for _, entry in ipairs(ordered(items)) do
		local aura = ctx.catalog.byId[entry.id]
		body(tile, string.format("%s  ×%s", auraName(ctx, entry.id), Skin.number(entry.value)), 30, if aura then aura.color else C.Text)
	end
end

function Panels.trade(parent, ctx)
	local data = ctx.trade
	if data and data.status == "request" then
		local pending = card(parent, C.Lavender)
		title(pending, if data.incoming then "Incoming trade" else "Trade request sent")
		body(pending, data.partner.name, 32)
		if data.incoming then
			chain(pending, {
				{"Accept", function() ctx.send("tradeRespond", {accept = true, userId = data.partner.userId}) end, true},
				{"Decline", function() ctx.send("tradeRespond", {accept = false, userId = data.partner.userId}) end},
			})
		else
			chain(pending, {{"Withdraw request", function() ctx.send("tradeCancel", {}) end}})
		end
		return
	end

	if data and data.status == "active" then
		local partner = data.partner.name
		local mine, theirs = data.mine or {}, data.theirs or {}
		offerList(parent, ctx, if data.confirmed then "Your offer · Confirmed" elseif data.ready then "Your offer · Ready" else "Your offer", mine, C.Teal)
		offerList(parent, ctx, partner .. (if data.partnerConfirmed then " · Confirmed" elseif data.partnerReady then " · Ready" else ""), theirs, C.Lavender)
		if data.processing then
			body(parent, "Both players confirmed. The server is saving the exchange.", 48, C.Teal)
			return
		end

		local inventory = ctx.state.inventory or {}
		local options = {}
		for id, entry in pairs(inventory) do
			if entry.count > 0 and not (ctx.state.favorites or {})[id] and ctx.state.equipped ~= id and ctx.catalog.byId[id] then
				table.insert(options, id)
			end
		end
		table.sort(options, function(a, b) return auraName(ctx, a) < auraName(ctx, b) end)
		local choice = ctx.tradeAura
		if not choice or not table.find(options, choice) then
			choice = options[1]
		end
		local editor = card(parent)
		title(editor, "Offer editor", C.Text)
		body(editor, "Editing either offer clears both approvals. Set quantity to zero to remove an aura.", 53)
		if choice then
			local filterBox = Skin.input(editor, "Type an aura name", {text = auraName(ctx, choice)})
			local countBox = Skin.input(editor, "Quantity", {text = tostring(mine[choice] or 1)})
			filterBox.FocusLost:Connect(function()
				local query = filterBox.Text:lower():match("^%s*(.-)%s*$")
				for _, candidate in ipairs(options) do
					if auraName(ctx, candidate):lower() == query or candidate:lower() == query then
						choice = candidate
						ctx.tradeAura = candidate
						filterBox.Text = auraName(ctx, candidate)
						countBox.Text = tostring(mine[candidate] or 1)
						return
					end
				end
			end)
			chain(editor, {
				{"Next owned aura", function()
					local index = table.find(options, choice) or 0
					choice = options[index % #options + 1]
					ctx.tradeAura = choice
					filterBox.Text = auraName(ctx, choice)
					countBox.Text = tostring(mine[choice] or 1)
				end},
				{"Update offer", function()
					local query = filterBox.Text:lower():match("^%s*(.-)%s*$")
					if auraName(ctx, choice):lower() ~= query and choice:lower() ~= query then
						ctx.toast("Choose an owned aura by its full name.", C.Rose)
						return
					end
					local count = tonumber(countBox.Text)
					if count and count >= 0 and count == math.floor(count) and count <= inventory[choice].count then
						ctx.send("tradeOffer", {id = choice, count = count, revision = data.revision})
					else
						ctx.toast("Enter a whole quantity within your available copies.", C.Rose)
					end
				end, true},
			})
		else
			body(editor, "Roll for tradeable auras or remove a favorite before adding it.", 46)
		end

		local actions = card(parent, C.Gold)
		local final = data.canConfirm == true
		body(actions, if final then "Review both offers. Confirming will transfer the listed auras once both players confirm." else "Review the two offers and mark yours ready to begin final confirmation.", 52)
		chain(actions, {
			{"Cancel", function() ctx.send("tradeCancel", {}) end},
			{if final then (if data.confirmed then "Confirmed" else "Confirm transfer") elseif data.ready then "Ready" else "Ready to trade", function()
				ctx.send(if final then "tradeConfirm" else "tradeReady", {revision = data.revision})
			end, true, disabled = data.confirmed or (data.ready and not final)},
		})
		return
	end

	if data and data.status == "closed" and data.message then
		body(parent, data.message, 46, if data.success then C.Teal else C.Muted)
	end
	title(parent, "Players in this server")
	local count = 0
	for _, candidate in ipairs(Players:GetPlayers()) do
		if candidate ~= Players.LocalPlayer then
			count += 1
			local tile = card(parent)
			title(tile, candidate.DisplayName .. "  @" .. candidate.Name, C.Text)
			chain(tile, {{"Send trade request", function() ctx.send("tradeRequest", {userId = candidate.UserId}) end}})
		end
	end
	if count == 0 then
		body(parent, "Trading opens when another player joins this server.", 46)
	end
	if #(ctx.state.tradeHistory or {}) > 0 then
		title(parent, "Recent exchanges")
		for _, entry in ipairs(ctx.state.tradeHistory) do
			local tile = card(parent)
			title(tile, (entry.partnerName or tostring(entry.partnerId)) .. "  ·  " .. Skin.date(entry.at), C.Text)
			for _, direction in ipairs({{"Sent", entry.sent}, {"Received", entry.received}}) do
				for _, item in ipairs(ordered(direction[2])) do
					body(tile, string.format("%s  ·  %s ×%s", direction[1], auraName(ctx, item.id), Skin.number(item.value)), 24)
				end
			end
		end
	end
end

function Panels.pity(parent, ctx)
	local status = ctx.state
	for _, id in ipairs({"Epic", "Legendary", "Mythical", "Divine"}) do
		local misses = (status.pity or {})[id] or 0
		local tierDef = nil
		for _, tier in ipairs(ctx.catalog.tiers) do
			if tier.id == id then
				tierDef = tier
				break
			end
		end
		local cap = PITY_CAPS[id]
		local tile = card(parent, tierDef and tierDef.color)
		title(tile, id .. "+", tierDef and tierDef.color or C.Text)
		body(tile, string.format("%s / %s qualifying misses", Skin.number(misses), Skin.number(cap)), 32)
		progress(tile, misses / math.max(1, cap - 1), 1, tierDef and tierDef.color)
		body(tile, string.format("Bonus starts after %s misses. Pity guarantees an eligible aura on draw %s.", Skin.number(math.ceil(cap * 0.55)), Skin.number(cap)), 47)
		if misses >= cap - 1 then
			body(tile, "Your next draw triggers this guarantee.", 28, C.Teal)
		end
	end
end

return Panels

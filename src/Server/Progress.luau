local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Banana")
local Config = require(Shared.Config)
local Catalog = require(Shared.AuraCatalog)

local Progress = {}
local DAY = 86400
local MAX_CURRENCY = 1000000000000
local MAX_STACK = 1000000000

local function utcDay()
	return math.floor(os.time() / DAY)
end

local function finite(value, fallback)
	if type(value) == "number" and value == value and math.abs(value) < math.huge then
		return value
	end
	return fallback
end

local function integer(value, fallback, minimum, maximum)
	return math.clamp(math.floor(finite(value, fallback)), minimum, maximum)
end

local function asTable(value)
	return type(value) == "table" and value or {}
end

local function membership(values, allowed)
	local clean = {}
	for id, owned in pairs(asTable(values)) do
		if owned == true and (not allowed or allowed[id]) then
			clean[id] = true
		end
	end
	return clean
end

local function dailyDefault()
	return {day = utcDay(), rolls = 0, rare = 0, potions = 0, events = 0, visits = {}, claimed = {}}
end

local function daily(data, readOnly)
	if data.daily.day ~= utcDay() then
		local nextDay = dailyDefault()
		if not readOnly then
			data.daily = nextDay
		end
		return nextDay
	end
	return data.daily
end

function Progress.dailyView(data)
	return daily(data, true)
end

local function collectionCount(data)
	local count = 0
	for id in pairs(data.discovered or {}) do
		if Catalog.byId[id] then
			count += 1
		end
	end
	return count
end

local function dictionarySize(values)
	local count = 0
	for _ in pairs(values) do
		count += 1
	end
	return count
end

function Progress.default()
	return {
		currencies = {Gold = 240, Essence = 0, Crystal = 0, Patron = 0},
		potions = {luck_potion = 2, speed_potion = 1},
		gear = {},
		activePotions = {},
		cosmetics = {},
		titles = {},
		visited = {},
		daily = dailyDefault(),
		achievements = {},
		collectionClaims = {},
		eventCount = 0,
		bossWins = 0,
		museum = {},
		commerce = {passes = {}},
		maxLuck = 1,
	}
end

function Progress.normalize(data)
	local defaults = Progress.default()
	local currencies = asTable(data.currencies)
	for name, default in pairs(defaults.currencies) do
		currencies[name] = integer(currencies[name], default, 0, MAX_CURRENCY)
	end
	data.currencies = currencies

	local potions = type(data.potions) == "table" and data.potions or defaults.potions
	data.potions = {}
	for id, count in pairs(potions) do
		local safeCount = integer(count, 0, 0, MAX_STACK)
		if Config.potions[id] and safeCount > 0 then
			data.potions[id] = safeCount
		end
	end
	data.gear = membership(data.gear, Config.gear)
	data.cosmetics = membership(data.cosmetics, Config.cosmetics)
	data.titles = membership(data.titles)
	data.visited = membership(data.visited, Config.biomes)
	data.achievements = membership(data.achievements)
	data.collectionClaims = membership(data.collectionClaims)
	data.eventCount = integer(data.eventCount, 0, 0, MAX_STACK)
	data.bossWins = integer(data.bossWins, 0, 0, MAX_STACK)
	data.maxLuck = math.clamp(finite(data.maxLuck, 1), 1, 4)
	data.equippedGear = type(data.equippedGear) == "string" and data.gear[data.equippedGear] and data.equippedGear or nil
	data.equippedCosmetic = type(data.equippedCosmetic) == "string" and data.cosmetics[data.equippedCosmetic] and data.equippedCosmetic or nil
	data.equippedTitle = type(data.equippedTitle) == "string" and data.titles[data.equippedTitle] and data.equippedTitle or nil

	local progress = asTable(data.daily)
	if progress.day == defaults.daily.day then
		for _, key in ipairs({"rolls", "rare", "potions", "events"}) do
			progress[key] = integer(progress[key], 0, 0, MAX_STACK)
		end
		progress.visits = membership(progress.visits, Config.biomes)
		progress.claimed = membership(progress.claimed)
		data.daily = progress
	else
		data.daily = defaults.daily
	end

	local now = os.time()
	local activePotions = asTable(data.activePotions)
	data.activePotions = {}
	for category, active in pairs(activePotions) do
		local definition = type(active) == "table" and Config.potions[active.id]
		local expires = definition and integer(active.endsAt, 0, 0, now + definition.duration * 2)
		if definition and definition.group == category and expires > now then
			data.activePotions[category] = {id = definition.id, endsAt = expires}
		end
	end

	local commerce = asTable(data.commerce)
	commerce.passes = membership(commerce.passes, Config.passes)
	data.commerce = commerce
	local museum = asTable(data.museum)
	data.museum = {}
	local seen = {}
	for _, id in ipairs(museum) do
		if #data.museum >= Progress.museumLimit(data) then
			break
		end
		if type(id) == "string" and Catalog.byId[id] and not seen[id] then
			data.museum[#data.museum + 1] = id
			seen[id] = true
		end
	end
	return data
end

function Progress.capacity(data)
	local count = collectionCount(data)
	local freeBonus = 0
	if count >= 30 then freeBonus += 12 end
	if count >= 60 then freeBonus += 12 end
	if count >= 90 then freeBonus += 24 end
	local passes = data.commerce.passes
	return Config.inventorySlots + freeBonus + (passes.archivist and Config.passes.archivist.inventorySlots or 0)
end

function Progress.museumLimit(data)
	local passes = data.commerce.passes
	return Config.museumSlots + (passes.archivist and Config.passes.archivist.museumSlots or 0)
end

function Progress.autoLimit(data)
	if data.commerce.passes.automaton then
		return 0
	end
	return Config.autoRollBatch
end

function Progress.canTravel(data, biomeId, eventId)
	local biome = Config.biomes[biomeId]
	if not biome then
		return false, "등록되지 않은 목적지입니다."
	end
	if biome.requiredCollection and eventId ~= biome.accessEvent and collectionCount(data) < biome.requiredCollection then
		return false, ("도감에 오라 %d종을 등록하면 들어갈 수 있습니다."):format(biome.requiredCollection)
	end
	return true
end

function Progress.modifiers(data, eventId, zone)
	local biome = Config.biomes[zone]
	local luck, speed, eventBonus = 1 + (biome and biome.luck or 0), 0, 0
	local gear = Config.gear[data.equippedGear]
	if gear then
		luck += gear.luck or 0
		speed += gear.speed or 0
		eventBonus += gear.eventBonus or 0
	end
	local now = os.time()
	for _, active in pairs(data.activePotions) do
		if active.endsAt > now then
			local potion = Config.potions[active.id]
			luck += potion.luck or 0
			speed += potion.speed or 0
			eventBonus += potion.eventBonus or 0
		end
	end
	local event = Config.events[eventId]
	if event then
		luck += event.luck or 0
	end
	luck = math.clamp(luck, 1, 4)
	return luck, math.clamp(speed, 0, 0.60), math.clamp(eventBonus, 0, 1)
end

function Progress.recordLuck(data, eventId, zone)
	local now = os.time()
	for category, active in pairs(data.activePotions) do
		if active.endsAt <= now then
			data.activePotions[category] = nil
		end
	end
	local luck = Progress.modifiers(data, eventId, zone)
	data.maxLuck = math.max(data.maxLuck, luck)
	return luck
end

local function credit(data, currency, amount)
	data.currencies[currency] = math.min(MAX_CURRENCY, data.currencies[currency] + amount)
end

local function reward(data, bundle)
	for _, currency in ipairs({"Gold", "Essence", "Crystal", "Patron"}) do
		if bundle[currency] then
			credit(data, currency, bundle[currency])
		end
	end
	if bundle.title then
		data.titles[bundle.title] = true
		if not data.equippedTitle then
			data.equippedTitle = bundle.title
		end
	end
	if bundle.cosmetic then
		data.cosmetics[bundle.cosmetic] = true
	end
end

function Progress.applyPass(data, id)
	local pass = Config.passes[id]
	if not pass then return false end
	data.commerce.passes[id] = true
	if pass.cosmetic then
		data.cosmetics[pass.cosmetic] = true
	end
	return true
end

function Progress.grantProduct(data, id)
	local product = Config.products[id]
	if not product then return false end
	reward(data, product.reward)
	return true
end

function Progress.grantAura(data, id, count, sold, odds)
	local aura = Catalog.byId[id]
	if not aura then return false end
	count = integer(count, 1, 1, MAX_STACK)
	local now = os.time()
	local discovered = data.discovered[id]
	local isNew = discovered == nil
	if not discovered then
		discovered = {first = now, last = now, total = 0}
		data.discovered[id] = discovered
	end
	discovered.last = now
	discovered.total = math.min(MAX_STACK, discovered.total + count)
	if odds then
		discovered.odds = odds
	end
	if not sold then
		local owned = data.inventory[id]
		if not owned then
			owned = {count = 0, first = now, last = now, total = discovered.total}
			data.inventory[id] = owned
		end
		owned.count = math.min(MAX_STACK, owned.count + count)
		owned.last = now
		owned.total = discovered.total
		if odds then
			owned.odds = odds
		end
	end
	return isNew
end

function Progress.onRoll(data, aura, sold)
	local today = daily(data)
	today.rolls += 1
	if aura.rank >= 3 then
		today.rare += 1
	end
	credit(data, "Gold", 2 + math.min(aura.rank - 1, 5))
	if sold then
		credit(data, "Gold", Progress.saleValue(aura))
	end
end

function Progress.visit(data, biome)
	if Config.biomes[biome] then
		data.visited[biome] = true
		daily(data).visits[biome] = true
	end
end

function Progress.onEvent(data)
	local today = daily(data)
	today.events += 1
	data.eventCount += 1
end

function Progress.onBoss(data)
	data.bossWins += 1
	Progress.onEvent(data)
	reward(data, {Gold = 180, Essence = 28, Crystal = 2})
end

local dailyGoals = {
	{id = "daily_rolls", name = "방대한 표본", description = "오늘 Roll을 500회 완료하세요.", target = 500, reward = {Gold = 400, Essence = 35}, metric = "rolls"},
	{id = "daily_rare", name = "은빛 표본", description = "오늘 Rare 이상의 오라를 하나 획득하세요.", target = 1, reward = {Gold = 100, Essence = 8}, metric = "rare"},
	{id = "daily_potion", name = "연구실의 한 모금", description = "오늘 물약을 하나 사용하세요.", target = 1, reward = {Gold = 120}, metric = "potions"},
	{id = "daily_travel", name = "현장 조사", target = 1, reward = {Gold = 150, Essence = 7}},
	{id = "daily_event", name = "이변 관측", description = "오늘 월드 이벤트에 참여하세요.", target = 1, reward = {Gold = 125, Crystal = 1}, metric = "events"},
}

local achievements = {
	{id = "legendary", name = "황금 시대", description = "Legendary 오라를 처음 발견하세요.", target = 1, reward = {Gold = 350, title = "Golden Adept"}, exactRank = 5},
	{id = "mythical", name = "잎사귀의 신화", description = "Mythical 오라를 처음 발견하세요.", target = 1, reward = {Essence = 45, title = "Mythkeeper"}, exactRank = 6},
	{id = "roll_veteran", name = "만 번의 눈금", description = "Roll을 총 10,000회 완료하세요.", target = 10000, reward = {Gold = 1800, Crystal = 5, title = "Gilded Veteran"}, metric = "rolls"},
	{id = "secret", name = "닫힌 금고", description = "Secret 이상의 오라를 처음 발견하세요.", target = 1, reward = {Crystal = 9, title = "Keeper of the Peel"}, minRank = 10},
	{id = "pathfinder", name = "경계 너머", description = "아홉 바이옴을 모두 탐험하세요.", target = 9, reward = {Gold = 700, Crystal = 3, title = "Peelwalker"}, metric = "visits"},
	{id = "collection_50", name = "정글 분류학", description = "고유한 오라 50종을 도감에 등록하세요.", target = 50, reward = {Essence = 100, title = "Royal Botanist"}, metric = "collection"},
	{id = "boss", name = "돌아온 수호자", description = "바나나 수호자 전투를 한 번 완료하세요.", target = 1, reward = {Gold = 250, Crystal = 2, title = "Orchard Defender"}, metric = "bossWins"},
}
local collectionGoals = {
	{id = "collection_quarter", name = "표본 수집가", fraction = 0.25, reward = {Gold = 280, Essence = 40, title = "Field Collector"}},
	{id = "collection_half", name = "현장 식물학자", fraction = 0.50, reward = {Gold = 580, Crystal = 4, title = "Field Botanist", cosmetic = "botanist_lantern"}},
	{id = "collection_three_quarters", name = "왕립 기록관", fraction = 0.75, reward = {Essence = 150, Crystal = 8, title = "Royal Archivist"}},
	{id = "collection_complete", name = "도감 완성", fraction = 1, reward = {Gold = 3000, Crystal = 20, title = "Zenith Curator", cosmetic = "zenith_halo"}},
}

local function addGoal(goals, definition, kind, current, target, claimed, description)
	goals[#goals + 1] = {
		id = definition.id,
		name = definition.name,
		description = description or definition.description,
		kind = kind,
		current = math.min(current, target),
		target = target,
		claimed = claimed[definition.id] == true,
		reward = definition.reward,
	}
end

local function goalsAndCounts(data)
	local today = daily(data, true)
	local zoneOrder = Config.biomeOrder
	local destination = zoneOrder[2 + today.day % 6]
	local goals = {}
	for _, definition in ipairs(dailyGoals) do
		local current = today[definition.metric] or 0
		local description
		if definition.id == "daily_travel" then
			current = today.visits[destination] and 1 or 0
			description = ("오늘 %s에 방문하세요."):format(Config.biomes[destination].name)
		end
		addGoal(goals, definition, "Daily", current, definition.target, today.claimed, description)
	end

	local countsByRank = {}
	local collected = 0
	for _, aura in ipairs(Catalog.list) do
		local counts = countsByRank[aura.rank]
		if not counts then
			counts = {collected = 0, total = 0}
			countsByRank[aura.rank] = counts
		end
		counts.total += 1
		if data.discovered[aura.id] then
			counts.collected += 1
			collected += 1
		end
	end

	for _, definition in ipairs(achievements) do
		local current = data[definition.metric] or 0
		if definition.exactRank then
			local counts = countsByRank[definition.exactRank]
			current = counts and counts.collected or 0
		elseif definition.minRank then
			for rank = definition.minRank, 11 do
				local counts = countsByRank[rank]
				current += counts and counts.collected or 0
			end
		elseif definition.metric == "visits" then
			current = dictionarySize(data.visited)
		elseif definition.metric == "collection" then
			current = collected
		end
		addGoal(goals, definition, "Achievement", current, definition.target, data.achievements)
	end
	local total = #Catalog.list
	for _, definition in ipairs(collectionGoals) do
		local target = math.ceil(total * definition.fraction)
		addGoal(goals, definition, "Collection", collected, target, data.collectionClaims, ("도감에 오라 %d종을 등록하세요."):format(target))
	end
	return goals, collected, total, countsByRank
end

function Progress.view(data, eventId, zone)
	local luck, speed, eventBonus = Progress.modifiers(data, eventId, zone)
	local goals, collected, total, byRank = goalsAndCounts(data)
	return {
		luck = luck,
		speed = speed,
		eventBonus = eventBonus,
		biomeLuck = Config.biomes[zone] and Config.biomes[zone].luck or 0,
		goals = goals,
		collectionCount = collected,
		collectionTotal = total,
		collectionByRank = byRank,
		dailyResetAt = (utcDay() + 1) * DAY,
		capacity = Progress.capacity(data),
		autoLimit = Progress.autoLimit(data),
		museumLimit = Progress.museumLimit(data),
	}
end

function Progress.saleValue(aura)
	return aura.rank * aura.rank * 3 + 2
end

function Progress.salvageValue(aura)
	return math.ceil(aura.rank ^ 1.65)
end

local function removeAura(data, id, count)
	local owned = data.inventory[id]
	owned.count -= count
	if owned.count == 0 then
		data.inventory[id] = nil
		if data.equipped == id then
			data.equipped = nil
		end
		local slot = table.find(data.museum, id)
		if slot then
			table.remove(data.museum, slot)
		end
	end
end

local function charge(data, definition)
	local currency = definition.currency
	local price = definition.price
	if not price then return false, "구매할 수 없는 아이템입니다." end
	if data.currencies[currency] < price then
		return false, ("%s 재화가 부족합니다."):format(currency)
	end
	data.currencies[currency] -= price
	return true
end

local function buy(data, id, cosmeticsOnly)
	local potion = not cosmeticsOnly and Config.potions[id]
	local gear = not cosmeticsOnly and Config.gear[id]
	local cosmetic = Config.cosmetics[id]
	local item = potion or gear or cosmetic
	if not item then return false, "상점에 등록되지 않은 아이템입니다." end
	if (gear and data.gear[id]) or (cosmetic and data.cosmetics[id]) then
		return false, "이미 보유 중인 아이템입니다."
	end
	local ok, message = charge(data, item)
	if not ok then return false, message end
	if potion then
		data.potions[id] = (data.potions[id] or 0) + 1
	elseif gear then
		data.gear[id] = true
	else
		data.cosmetics[id] = true
	end
	return true, ("%s 구매 완료"):format(item.name)
end

local function usePotion(data, id)
	local potion = Config.potions[id]
	if not potion or (data.potions[id] or 0) < 1 then
		return false, "보유 중인 물약이 없습니다."
	end

	local now = os.time()
	local active = data.activePotions[potion.group]
	if active and active.endsAt > now and active.id ~= id then
		local current = Config.potions[active.id]
		local currentStrength = current.luck or current.speed or current.eventBonus
		local newStrength = potion.luck or potion.speed or potion.eventBonus
		if currentStrength > newStrength then
			return false, "같은 계열의 더 강한 물약이 적용 중입니다."
		end
	end

	local expiration = active and active.id == id and math.max(now, active.endsAt) or now
	if expiration > now + potion.duration then
		return false, "같은 물약의 지속 시간이 이미 최대입니다."
	end
	data.potions[id] -= 1
	if data.potions[id] == 0 then
		data.potions[id] = nil
	end
	data.activePotions[potion.group] = {id = id, endsAt = expiration + potion.duration}
	daily(data).potions += 1
	return true, ("%s 효과 적용"):format(potion.name)
end

local function claim(data, id)
	local goals = goalsAndCounts(data)
	for _, goal in ipairs(goals) do
		if goal.id == id then
			if goal.claimed then return false, "이미 수령한 보상입니다." end
			if goal.current < goal.target then return false, "목표를 먼저 완료하세요." end
			local claimed = daily(data).claimed
			if goal.kind == "Achievement" then
				claimed = data.achievements
			elseif goal.kind == "Collection" then
				claimed = data.collectionClaims
			end
			claimed[id] = true
			reward(data, goal.reward)
			return true, ("%s 보상 수령"):format(goal.name)
		end
	end
	return false, "등록되지 않은 목표입니다."
end

local function craft(data, id)
	local recipe = Config.recipes[id]
	if not recipe or not Catalog.byId[recipe.output] then
		return false, "등록되지 않은 제단 의식입니다."
	end
	local closingSlots = 0
	for _, ingredient in ipairs(recipe.ingredients) do
		local owned = data.inventory[ingredient.id]
		if not owned or owned.count < ingredient.count then
			local aura = Catalog.byId[ingredient.id]
			return false, ("%s 재료가 부족합니다."):format(aura and aura.name or ingredient.id)
		end
		if data.favorites[ingredient.id] or data.equipped == ingredient.id then
			return false, "즐겨찾기와 장착을 해제해야 재료로 사용할 수 있습니다."
		end
		if owned.count == ingredient.count then
			closingSlots += 1
		end
	end
	if not data.inventory[recipe.output] and dictionarySize(data.inventory) - closingSlots >= Progress.capacity(data) then
		return false, "오라 보관 슬롯이 가득 찼습니다."
	end

	local ok, message = charge(data, recipe)
	if not ok then return false, message end
	for _, ingredient in ipairs(recipe.ingredients) do
		removeAura(data, ingredient.id, ingredient.count)
	end
	Progress.grantAura(data, recipe.output)
	return true, ("%s 제단 의식 완료"):format(recipe.name)
end

local function sellOrSalvage(data, id, count, salvage)
	local aura = Catalog.byId[id]
	local own = data.inventory[id]
	if not aura or not own then return false, "해당 오라를 보유하고 있지 않습니다." end
	if type(count) ~= "number" or count ~= math.floor(count) or count < 1 or count > own.count then
		return false, "처리할 오라 수량이 올바르지 않습니다."
	end
	if data.favorites[id] or data.equipped == id then
		return false, "즐겨찾기와 장착을 해제해야 오라를 처리할 수 있습니다."
	end
	local currency = salvage and "Essence" or "Gold"
	local value = salvage and Progress.salvageValue(aura) or Progress.saleValue(aura)
	removeAura(data, id, count)
	credit(data, currency, value * count)
	return true, ("+%d %s"):format(value * count, currency)
end

local function exhibit(data, id)
	if not data.inventory[id] then
		return false, "보유 중인 오라만 전시할 수 있습니다."
	end
	local existingSlot = table.find(data.museum, id)
	if existingSlot then
		table.remove(data.museum, existingSlot)
		return true, "오라 전시를 종료했습니다."
	end
	if #data.museum >= Progress.museumLimit(data) then
		return false, "박물관에 빈 전시대가 없습니다."
	end
	table.insert(data.museum, id)
	return true, "박물관에 오라를 전시했습니다."
end

local toggleFields = {
	equipGear = {owned = "gear", equipped = "equippedGear"},
	equipCosmetic = {owned = "cosmetics", equipped = "equippedCosmetic"},
	equipTitle = {owned = "titles", equipped = "equippedTitle"},
}

function Progress.action(data, action, payload)
	local id = type(payload) == "table" and payload.id
	if type(id) ~= "string" or #id > 100 then
		return false, "올바르지 않은 요청입니다."
	end

	local toggle = toggleFields[action]
	if toggle then
		if not data[toggle.owned][id] then return false, "보유 중인 아이템이 아닙니다." end
		if data[toggle.equipped] == id then
			data[toggle.equipped] = nil
			return true, "장착을 해제했습니다."
		end
		data[toggle.equipped] = id
		return true, "장착했습니다."
	end
	if action == "buy" or action == "buyCosmetic" then
		return buy(data, id, action == "buyCosmetic")
	elseif action == "usePotion" then
		return usePotion(data, id)
	elseif action == "claim" then
		return claim(data, id)
	elseif action == "craft" then
		return craft(data, id)
	elseif action == "sell" or action == "salvage" then
		return sellOrSalvage(data, id, payload.count, action == "salvage")
	elseif action == "exhibit" then
		return exhibit(data, id)
	end
	return false, "지원하지 않는 요청입니다."
end

return Progress

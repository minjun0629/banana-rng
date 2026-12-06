local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Banana = ReplicatedStorage:WaitForChild("Banana")
local Catalog = require(Banana.AuraCatalog)
local Config = require(Banana.Config)
local Rng = require(script.Parent.Rng)
local Progress = require(script.Parent.Progress)
local Profiles = require(script.Parent.Profiles)
local Trade = require(script.Parent.Trade)
local Rankings = require(script.Parent.Rankings)
local World = require(script.Parent.World)

local remoteFolder = Banana:WaitForChild("Remotes")
local actionRemote = remoteFolder:WaitForChild("Action")
local updateRemote = remoteFolder:WaitForChild("Update")
local random = Random.new()
local sessions = {}
local activeEvent, eventEndsAt, nextEventAt, lastEvent
local activeEventClaim
local boss = {hp = 0, maxHp = 0, endsAt = 0, nextSpawn = 0, participants = {}}
local studio = RunService:IsStudio()
local closing = false

local settingsDefaults = {
	auto = false, fast = false, quick = false, sellBelow = 0, protectRank = 4,
	stopAura = "", reducedFx = false, hideOtherAuras = false, mute = false, notices = true, allowTrades = true,
}
local progressActions = {
	buy = true, usePotion = true, equipGear = true, buyCosmetic = true, equipCosmetic = true,
	sell = true, salvage = true,
	equipTitle = true, claim = true, craft = true, exhibit = true,
}
local tradeActions = {
	tradeRequest = true, tradeRespond = true, tradeOffer = true,
	tradeReady = true, tradeConfirm = true, tradeCancel = true,
}

local function safeCount(value, maximum)
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then return 0 end
	return math.min(math.floor(value), maximum or 1000000000)
end

local function countMap(map)
	local count = 0
	for _ in pairs(map) do
		count += 1
	end
	return count
end

local function now()
	return Workspace:GetServerTimeNow()
end

local function normalize(data)
	data = Progress.normalize(data) or data
	data.version = 2
	data.rolls = safeCount(data.rolls)
	data.bestRank = safeCount(data.bestRank, 11)
	data.bestOdds = if type(data.bestOdds) == "number" and data.bestOdds == data.bestOdds
		then math.clamp(data.bestOdds, 0, Catalog.totalTickets) else 0
	data.bestAura = if Catalog.byId[data.bestAura] then data.bestAura else nil
	data.streak = safeCount(data.streak)
	data.bestStreak = math.max(data.streak, safeCount(data.bestStreak))
	data.streakAura = if Catalog.byId[data.streakAura] then data.streakAura else nil
	data.inventory = if type(data.inventory) == "table" then data.inventory else {}
	data.discovered = if type(data.discovered) == "table" then data.discovered else {}
	data.history = if type(data.history) == "table" then data.history else {}
	data.tradeHistory = if type(data.tradeHistory) == "table" then data.tradeHistory else {}
	data.eventClaims = if type(data.eventClaims) == "table" then data.eventClaims else {}
	data.lastCache = safeCount(data.lastCache, 4102444800)
	data.pity = if type(data.pity) == "table" then data.pity else {}
	data.favorites = if type(data.favorites) == "table" then data.favorites else {}
	data.settings = if type(data.settings) == "table" then data.settings else {}
	for key, default in pairs(settingsDefaults) do
		if type(data.settings[key]) ~= type(default) then data.settings[key] = default end
	end
	data.settings.sellBelow = safeCount(data.settings.sellBelow, 11)
	data.settings.protectRank = math.clamp(safeCount(data.settings.protectRank, 11), 1, 11)
	if not Catalog.byId[data.settings.stopAura] then data.settings.stopAura = "" end
	for id, record in pairs(data.inventory) do
		if not Catalog.byId[id] or type(record) ~= "table" or safeCount(record.count) < 1 then
			data.inventory[id] = nil
		else
			record.count = safeCount(record.count)
			record.first = safeCount(record.first, 4102444800)
			record.last = math.max(record.first, safeCount(record.last, 4102444800))
			record.total = math.max(record.count, safeCount(record.total))
			if type(data.discovered[id]) ~= "table" then
				data.discovered[id] = {first = record.first, last = record.last, total = record.total}
			end
		end
	end
	for id, record in pairs(data.discovered) do
		if not Catalog.byId[id] or type(record) ~= "table" then data.discovered[id] = nil end
	end
	for id, favorite in pairs(data.favorites) do
		if not Catalog.byId[id] or favorite ~= true then data.favorites[id] = nil end
	end
	if data.equipped and not data.inventory[data.equipped] then data.equipped = nil end
	for _, rule in ipairs(Rng.pity) do
		data.pity[rule.id] = safeCount(data.pity[rule.id], rule.cap - 1)
	end
	while #data.history > 36 do table.remove(data.history) end
	return data
end

local function defaults()
	return normalize(Progress.default())
end

local function send(player, kind, payload)
	if player.Parent == Players then
		updateRemote:FireClient(player, kind, payload)
	end
end

local function message(player, text, failed)
	if text then send(player, if failed then "error" else "notice", {text = text}) end
end

local function settingsView(data, session)
	local result = table.clone(data.settings)
	result.auto = session.auto == true
	return result
end

local function appearance(player, data)
	player:SetAttribute("BananaAura", data.equipped or "")
	player:SetAttribute("BananaGear", data.equippedGear or "")
	player:SetAttribute("BananaCosmetic", data.equippedCosmetic or "")
	player:SetAttribute("BananaTitle", data.equippedTitle and data.titles[data.equippedTitle] and data.equippedTitle or "")
	player:SetAttribute("BananaReducedFX", data.settings.reducedFx)
end

local function distribution(data, zone)
	local luck, _, eventBonus = Progress.modifiers(data, activeEvent, zone)
	return Rng.distribution(Catalog, zone, activeEvent, luck, eventBonus, data.pity)
end

local function getOdds(data, zone)
	local _, odds = distribution(data, zone)
	return odds
end

local function cooldown(data, zone)
	local _, speed = Progress.modifiers(data, activeEvent, zone)
	return math.max(0.62, 2.15 * (1 - math.clamp(speed, 0, 0.52)) * (if data.settings.fast then 0.79 else 1))
end

local function bossView()
	return {hp = boss.hp, maxHp = boss.maxHp, endsAt = boss.endsAt, nextSpawn = boss.nextSpawn}
end

local function allowedZone(player, data)
	local zone = World.zone(player)
	if Config.biomes[zone] and Progress.canTravel(data, zone, activeEvent) then
		return zone
	end
	return "Grassland"
end

local function snapshot(player)
	local data, session = Profiles.get(player), sessions[player]
	if not data or not session or not session.loaded then return end
	local zone = allowedZone(player, data)
	appearance(player, data)
	local view = {
		rolls = data.rolls, inventory = data.inventory, discovered = data.discovered, pity = data.pity,
		equipped = data.equipped, favorites = data.favorites, history = data.history, tradeHistory = data.tradeHistory,
		bestRank = data.bestRank, bestOdds = data.bestOdds, bestAura = data.bestAura,
		streak = data.streak, bestStreak = data.bestStreak, settings = settingsView(data, session),
		currencies = data.currencies, potions = data.potions, gear = data.gear, equippedGear = data.equippedGear,
		activePotions = data.activePotions, cosmetics = data.cosmetics, equippedCosmetic = data.equippedCosmetic,
		titles = data.titles, equippedTitle = data.equippedTitle, visited = data.visited, museum = data.museum,
		daily = Progress.dailyView(data), achievements = data.achievements, collectionClaims = data.collectionClaims,
		progress = Progress.view(data, activeEvent, zone), zone = zone, eventId = activeEvent, eventEndsAt = eventEndsAt or 0,
		cooldown = cooldown(data, zone), nextRollAt = session.nextRollAt,
		liveOdds = getOdds(data, zone), boss = bossView(), serverTime = now(), durable = Profiles.isDurable(),
	}
	send(player, "state", view)
end

local function changed(player)
	local data = Profiles.get(player)
	if data and Profiles.ready(player) then
		Progress.recordLuck(data, activeEvent, allowedZone(player, data))
	end
	snapshot(player)
	Rankings.record(player)
end

local function safeString(value, maximum)
	return type(value) == "string" and #value > 0 and #value <= (maximum or 64)
end

local function setSetting(player, data, session, payload)
	local key, value = payload.key, payload.value
	if not safeString(key) or settingsDefaults[key] == nil then return false end
	if key == "sellBelow" or key == "protectRank" then
		if type(value) ~= "number" or value ~= math.floor(value) or value < (if key == "sellBelow" then 0 else 1) or value > 11 then return false end
	elseif key == "stopAura" then
		if value ~= "" and (not safeString(value) or not Catalog.byId[value]) then return false end
	elseif type(value) ~= "boolean" then
		return false
	end
	data.settings[key] = value
	if key == "auto" then
		session.auto = value
		session.autoRolls = 0
	end
	return true
end

local function roll(player, automatic)
	local session = sessions[player]
	if not session or not session.loaded or not Profiles.ready(player) then return end
	local data = Profiles.get(player)
	local time = now()
	if time < session.nextRollAt then return end
	if countMap(data.inventory) >= Progress.capacity(data) then
		session.auto = false
		data.settings.auto = false
		session.nextRollAt = time + 0.5
		message(player, "인벤토리가 가득 찼습니다. 오라를 판매하거나 분해해 주세요.", true)
		snapshot(player)
		return
	end

	local zone = allowedZone(player, data)
	session.nextRollAt = time + cooldown(data, zone)
	if zone ~= session.zone then
		session.zone = zone
		Progress.visit(data, zone)
	end
	Progress.recordLuck(data, activeEvent, zone)
	local weights, odds, denominator = distribution(data, zone)
	local aura = Rng.draw(Catalog, weights, denominator, random)
	local chance = odds[aura.id]
	local isNew = data.discovered[aura.id] == nil
	local sold = aura.rank < data.settings.sellBelow and aura.rank < data.settings.protectRank
		and not data.favorites[aura.id] and not isNew
	local nextStreak = if data.streakAura == aura.id then data.streak + 1 else 1

	data.rolls += 1
	data.streak, data.streakAura = nextStreak, aura.id
	data.bestStreak = math.max(data.bestStreak, nextStreak)
	data.bestRank = math.max(data.bestRank, aura.rank)
	if chance > data.bestOdds then
		data.bestOdds, data.bestAura = chance, aura.id
	end
	Rng.advance(data.pity, aura)
	Progress.grantAura(data, aura.id, 1, sold, chance)
	Progress.onRoll(data, aura, sold)
	if not sold and not Catalog.byId[data.equipped] then
		data.equipped = aura.id
		appearance(player, data)
	end
	if automatic then session.autoRolls += 1 end
	local stopId = data.settings.stopAura
	local autoLimit = Progress.autoLimit(data)
	if session.auto and ((stopId ~= "" and aura.id == stopId) or (autoLimit > 0 and session.autoRolls >= autoLimit)) then
		session.auto = false
		data.settings.auto = false
		message(player, if aura.id == stopId then "지정한 오라를 획득해 Auto Roll을 정지했습니다." else "Auto Roll 묶음이 끝났습니다.")
	end
	local entry = {id = aura.id, time = os.time(), odds = chance, sold = sold}
	table.insert(data.history, 1, entry)
	if #data.history > 36 then table.remove(data.history) end
	local progress = Progress.view(data, activeEvent, zone)
	send(player, "patch", {
		changedAura = {id = aura.id, inventory = data.inventory[aura.id], discovered = data.discovered[aura.id]},
		rolls = data.rolls, pity = data.pity, zone = zone, history = data.history,
		equipped = data.equipped or false, currencies = data.currencies, progress = progress,
		bestRank = data.bestRank, bestOdds = data.bestOdds, bestAura = data.bestAura,
		streak = data.streak, bestStreak = data.bestStreak, settings = settingsView(data, session),
		liveOdds = getOdds(data, zone), cooldown = cooldown(data, zone), nextRollAt = session.nextRollAt,
	})
	send(player, "roll", {id = aura.id, odds = chance, sold = sold, isNew = isNew, streak = nextStreak, time = entry.time})
	if aura.rank >= 8 then
		for target in pairs(sessions) do
			local targetData = Profiles.get(target)
			if targetData and (target == player or targetData.settings.notices) then
				send(target, "rare", {id = aura.id, player = player.DisplayName, odds = chance})
			end
		end
	end
	if isNew or data.rolls % 12 == 0 then Rankings.record(player) end
end

local function markEvent(data)
	if not activeEventClaim or table.find(data.eventClaims, activeEventClaim) then return false end
	table.insert(data.eventClaims, 1, activeEventClaim)
	if #data.eventClaims > 12 then table.remove(data.eventClaims) end
	Progress.onEvent(data)
	return true
end

local function travel(player, data, id, source)
	if not safeString(id) or not Config.biomes[id] then return false, "이동할 지역을 선택해 주세요." end
	if not Progress.canTravel(data, id, activeEvent) then
		return false, "이 지역에 필요한 도감 기록이나 월드 이벤트를 확인해 주세요."
	end
	local ok, reason = World.travel(player, id)
	if not ok then return false, reason or "이동할 캐릭터를 찾을 수 없습니다." end
	sessions[player].zone = id
	Progress.visit(data, id)
	if activeEvent and (source == activeEvent or Config.biomes[id].accessEvent == activeEvent) then
		markEvent(data)
	end
	changed(player)
	return true
end

local function participate(player, data, id)
	if id == "Cache" then
		if os.time() - data.lastCache < 45 then return false, "아직 새로운 재료가 모이지 않았습니다." end
		data.lastCache = os.time()
		data.currencies.Essence += 4
		data.currencies.Gold += 20
		changed(player)
		return true, "숨겨진 바구니에서 골드와 정수를 찾았습니다."
	end
	if id ~= activeEvent or not id or now() >= eventEndsAt then return false, "진행 중인 이벤트를 확인해 주세요." end
	if not markEvent(data) then return false, "이 이벤트의 조사 기록을 이미 남겼습니다." end
	data.currencies.Essence += if id == "MeteorShower" then 12 else 5
	data.currencies.Gold += 50
	changed(player)
	return true, "월드 이벤트 조사 기록이 등록되었습니다."
end

local function publishBoss()
	World.boss(boss.hp, boss.maxHp, boss.endsAt)
	updateRemote:FireAllClients("boss", bossView())
end

local function grantPendingBoss(player, data, session)
	local pending = session.pendingBoss or 0
	if pending == 0 or not Profiles.ready(player) then return end
	session.pendingBoss = 0
	for _ = 1, pending do Progress.onBoss(data) end
	changed(player)
	message(player, "과수원 수호자를 쓰러뜨렸습니다. 참여 보상이 지급되었습니다.")
end

local function bossAttack(player, data)
	local session = sessions[player]
	local time = now()
	if boss.hp <= 0 or time >= boss.endsAt then return false, "수호자가 제단에 나타나지 않았습니다." end
	if not World.near(player, "boss") then return false, "광장의 수호자에게 가까이 가세요." end
	if time < (session.nextAttack or 0) then return false end
	session.nextAttack = time + 0.8
	local equipped = Catalog.byId[data.equipped]
	local damage = 8 + (if equipped then equipped.rank * 3 else 0)
	boss.participants[player] = (boss.participants[player] or 0) + damage
	boss.hp = math.max(0, boss.hp - damage)
	if boss.hp == 0 then
		for candidate, contributed in pairs(boss.participants) do
			local profile = Profiles.get(candidate)
			local participant = sessions[candidate]
			if contributed >= 16 and profile and participant then
				participant.pendingBoss = (participant.pendingBoss or 0) + 1
				grantPendingBoss(candidate, profile, participant)
			end
		end
		boss.participants = {}
		boss.nextSpawn = time + (if studio then 110 else 360)
		updateRemote:FireAllClients("notice", {text = "과수원 수호자가 쓰러졌습니다."})
	end
	publishBoss()
	return true
end

local function worldAction(player, action, argument)
	local data = Profiles.get(player)
	if not data or not sessions[player] or not sessions[player].loaded then return end
	if not Profiles.ready(player) then
		message(player, "현재 데이터를 처리 중입니다.", true)
		return
	end
	local ok, text
	if action == "travel" then
		local id = if type(argument) == "table" then argument.id else argument
		local source = if type(argument) == "table" then argument.source else nil
		ok, text = travel(player, data, id, source)
	elseif action == "open" then
		send(player, "open", argument)
	elseif action == "interact" then
		ok, text = participate(player, data, argument)
	elseif action == "boss" then
		ok, text = bossAttack(player, data)
	elseif action == "exhibit" then
		send(player, "open", "Museum")
	end
	message(player, text, ok == false)
end

local function promptPurchase(player, id)
	if not safeString(id) or not Profiles.isDurable() then return false, "구매는 게시된 게임에서 사용할 수 있습니다." end
	local pass, product = Config.passes[id], Config.products[id]
	local item = pass or product
	if not item or type(item.marketplaceId) ~= "number" or item.marketplaceId <= 0 then
		return false, "이 상품은 판매 준비 중입니다."
	end
	local ok = pcall(function()
		if pass then
			MarketplaceService:PromptGamePassPurchase(player, pass.marketplaceId)
		else
			MarketplaceService:PromptProductPurchase(player, product.marketplaceId)
		end
	end)
	return ok, if ok then nil else "Roblox 구매 창을 열지 못했습니다."
end

local function ingress(player, action, payload)
	if closing or not safeString(action, 24) then return end
	local session = sessions[player]
	if not session or not session.loaded then return end
	local time = now()
	session.tokens = math.min(18, session.tokens + (time - session.lastRequest) * 6)
	session.lastRequest = time
	local cost = if action == "rank" then 6 elseif action == "snapshot" or action == "prompt" then 4 else 1
	if session.tokens < cost then return end
	session.tokens -= cost
	if payload == nil then payload = {} end
	if type(payload) ~= "table" then return end
	local data = Profiles.get(player)
	if not data then return end
	if action == "snapshot" then snapshot(player); return end
	if action == "rank" then
		if not safeString(payload.id) or not Config.rankings[payload.id] or (payload.scope ~= "server" and payload.scope ~= "global") then return end
		local entries, problem = Rankings.list(player, payload.id, payload.scope)
		send(player, "ranking", {id = payload.id, scope = payload.scope, entries = entries or {}, error = problem})
		return
	end
	if action == "prompt" then
		local ok, text = promptPurchase(player, payload.id)
		message(player, text, not ok)
		return
	end
	if not Profiles.ready(player) then
		if action ~= "roll" then message(player, "저장 또는 거래 동기화 중입니다.", true) end
		return
	end
	if action == "roll" then roll(player, false); return end
	local ok, text
	if tradeActions[action] then
		ok, text = Trade.action(player, action, payload)
	elseif action == "settings" then
		ok = setSetting(player, data, session, payload)
	elseif action == "equip" then
		local id = payload.id
		if id == "" or (safeString(id) and data.inventory[id]) then
			data.equipped = if id == "" or data.equipped == id then nil else id
			ok = true
		end
	elseif action == "favorite" then
		local id = payload.id
		if safeString(id) and data.discovered[id] then
			data.favorites[id] = if data.favorites[id] then nil else true
			ok = true
		end
	elseif action == "travel" then
		ok, text = travel(player, data, payload.id)
		message(player, text, not ok)
		return
	elseif action == "boss" then
		ok, text = bossAttack(player, data)
		message(player, text, not ok)
		return
	elseif action == "discovery" then
		if activeEvent and World.near(player, "interact", activeEvent) then ok, text = participate(player, data, activeEvent) end
	elseif progressActions[action] then
		if not safeString(payload.id) then return end
		ok, text = Progress.action(data, action, payload)
	else
		return
	end
	message(player, text or (if ok == false and action == "settings" then "설정값을 확인해 주세요." else nil), not ok)
	if ok and not tradeActions[action] then changed(player) end
end

local function updatePasses(player)
	for id, pass in pairs(Config.passes) do
		if pass.marketplaceId > 0 then
			local success, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.marketplaceId)
			end)
			local data = Profiles.get(player)
			if success and owned and data and Profiles.ready(player) then Progress.applyPass(data, id) end
		end
	end
	snapshot(player)
end

local function playerAdded(player)
	if sessions[player] then return end
	local time = now()
	local session = {auto = false, autoRolls = 0, nextRollAt = 0, tokens = 18, lastRequest = time, zone = "Grassland"}
	sessions[player] = session
	local data, problem = Profiles.load(player)
	if not data then
		sessions[player] = nil
		if player.Parent == Players then player:Kick(problem or "저장 데이터를 열 수 없습니다.") end
		return
	end
	if player.Parent ~= Players then
		Profiles.release(player)
		sessions[player] = nil
		return
	end
	Trade.recover(player)
	data = Profiles.get(player)
	if not data then return end
	session.loaded = true
	session.zone = allowedZone(player, data)
	Progress.visit(data, session.zone)
	player.CharacterAdded:Connect(function()
		local current = Profiles.get(player)
		if current then appearance(player, current) end
	end)
	changed(player)
	task.spawn(updatePasses, player)
end

Profiles.start(defaults, normalize)
Rankings.start(Profiles, function(data)
	return Progress.modifiers(data, activeEvent)
end)
Trade.start(Profiles, send, changed, Catalog, function(_, data)
	return Progress.capacity(data)
end)
World.start(worldAction)
nextEventAt = now() + (if studio then 26 else 75)
boss.nextSpawn = now() + (if studio then 40 else 180)
actionRemote.OnServerEvent:Connect(ingress)
Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(function(player)
	Trade.leave(player)
	Rankings.record(player)
	sessions[player] = nil
	Profiles.release(player)
end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(playerAdded, player) end

local function commerceGrant(receipt)
	local key
	for id, product in pairs(Config.products) do
		if product.marketplaceId > 0 and receipt.ProductId == product.marketplaceId then key = id; break end
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not key or not player or not sessions[player] or not sessions[player].loaded then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local granted = Profiles.receipt(player, receipt.PurchaseId, function(data)
		return Progress.grantProduct(data, key)
	end)
	if granted then
		changed(player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

MarketplaceService.ProcessReceipt = commerceGrant
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _, purchased)
	if purchased and sessions[player] then task.spawn(updatePasses, player) end
end)

local function chooseEvent()
	local options = {}
	for _, id in ipairs(Config.eventOrder) do
		if id ~= lastEvent then table.insert(options, id) end
	end
	return options[random:NextInteger(1, #options)]
end

task.spawn(function()
	local nextStatus = 0
	while not closing and task.wait(0.15) do
		local time = now()
		for player, session in pairs(sessions) do
			if session.auto and time >= session.nextRollAt then roll(player, true) end
		end
		if time < nextStatus then continue end
		nextStatus = time + 1
		if activeEvent and time >= eventEndsAt then
			lastEvent, activeEvent, eventEndsAt, activeEventClaim = activeEvent, nil, nil, nil
			World.event(nil)
			nextEventAt = time + (if studio then 38 else random:NextInteger(135, 230))
			updateRemote:FireAllClients("event", {endsAt = 0})
			for player in pairs(sessions) do changed(player) end
		elseif not activeEvent and time >= nextEventAt then
			activeEvent = chooseEvent()
			activeEventClaim = ("%s:%s:%d"):format(game.JobId, activeEvent, math.floor(time))
			eventEndsAt = time + Config.events[activeEvent].duration
			World.event(activeEvent)
			updateRemote:FireAllClients("event", {id = activeEvent, endsAt = eventEndsAt})
			for player in pairs(sessions) do changed(player) end
		end
		if boss.hp > 0 and time >= boss.endsAt then
			boss.hp = 0
			boss.participants = {}
			boss.nextSpawn = time + (if studio then 110 else 360)
			publishBoss()
		elseif boss.hp == 0 and time >= boss.nextSpawn then
			boss.hp = 225 + math.min(3000, #Players:GetPlayers() * 65)
			boss.maxHp = boss.hp
			boss.endsAt = time + 125
			boss.participants = {}
			publishBoss()
			updateRemote:FireAllClients("notice", {text = "광장에 과수원 수호자가 나타났습니다."})
		end
		for player, session in pairs(sessions) do
			local data = Profiles.get(player)
			if not session.loaded or not data or not Profiles.ready(player) then continue end
			grantPendingBoss(player, data, session)
			local zone = allowedZone(player, data)
			if session.zone ~= zone then
				session.zone = zone
				Progress.visit(data, zone)
				changed(player)
			end
			if time >= (session.nextRefresh or 0) then
				session.nextRefresh = time + 20
				snapshot(player)
			end
		end
	end
end)

game:BindToClose(function()
	closing = true
	Profiles.flush()
end)
game:BindToClose(Rankings.flush)

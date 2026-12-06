local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Trade = {}
local REQUEST_LIFETIME = 30
local SESSION_LIFETIME = 150
local PREPARE_LIFETIME = 45
local OFFER_LIMIT = 8
local MAX_QUANTITY = 1_000_000
local MAX_STACK = 1_000_000_000
local HISTORY_LIMIT = 40

local profiles
local catalog
local notify
local onChanged
local capacity
local byUser = {}
local latestRequest = {}
local recoveryAt = {}
local needsRefresh = {}

local function peer(player)
	return {userId = player.UserId, name = player.DisplayName}
end

local function sideIndex(session, player)
	return if session.members[1] == player then 1 else 2
end

local function other(index)
	return 3 - index
end

local function count(map)
	local total = 0
	for _ in pairs(map) do
		total += 1
	end
	return total
end

local function send(player, payload)
	if player.Parent == Players then
		notify(player, "trade", payload)
	end
end

local function present(session)
	for index, player in ipairs(session.members) do
		local partner = peer(session.members[other(index)])
		if session.phase == "request" then
			send(player, {status = "request", incoming = index == 2, partner = partner})
		else
			send(player, {
				status = "active",
				partner = partner,
				revision = session.revision,
				mine = session.offers[index],
				theirs = session.offers[other(index)],
				ready = session.ready[index],
				partnerReady = session.ready[other(index)],
				confirmed = session.confirmed[index],
				partnerConfirmed = session.confirmed[other(index)],
				canConfirm = session.phase == "active" and session.ready[1] and session.ready[2],
				processing = session.phase == "processing",
			})
		end
	end
end

local function close(session, success, message)
	for _, player in ipairs(session.members) do
		if byUser[player.UserId] == session then
			byUser[player.UserId] = nil
			send(player, {status = "closed", success = success, message = message})
		end
	end
end

local function validRevision(session, payload)
	return type(payload.revision) == "number" and payload.revision == session.revision
end

local function canOffer(data, id, amount)
	local record = data.inventory[id]
	return catalog.byId[id] ~= nil and record ~= nil and amount <= record.count
		and not data.favorites[id] and (data.equipped ~= id or amount < record.count)
end

local function validate(session)
	for index, player in ipairs(session.members) do
		local data = profiles.get(player)
		if not data then
			return false, "참가자의 인벤토리를 열 수 없습니다."
		end
		local myOffer = session.offers[index]
		local incoming = session.offers[other(index)]
		for id, amount in pairs(myOffer) do
			if not canOffer(data, id, amount) then
				return false, "보유 수량 또는 보호된 오라가 변경되었습니다."
			end
		end
		for id, amount in pairs(incoming) do
			local owned = data.inventory[id]
			if owned and owned.count - (myOffer[id] or 0) + amount > MAX_STACK then
				return false, "받을 오라가 보유 수량 한도를 초과합니다."
			end
		end
		if capacity then
			local unique = count(data.inventory)
			local projected = table.clone(data)
			projected.discovered = table.clone(data.discovered)
			for id, amount in pairs(myOffer) do
				if amount == data.inventory[id].count and not incoming[id] then
					unique -= 1
				end
			end
			for id in pairs(incoming) do
				projected.discovered[id] = projected.discovered[id] or true
				if not data.inventory[id] then
					unique += 1
				end
			end
			if unique > math.max(count(data.inventory), capacity(player, projected)) then
				return false, "거래를 완료하면 인벤토리 보관 한도를 초과합니다."
			end
		end
	end
	return true
end

local function apply(data, record, id)
	local a = if record.members[1].userId == id then 1 elseif record.members[2].userId == id then 2 else nil
	if not a then
		return nil
	end
	local b = other(a)
	local at = record.resolvedAt
	local sent = record.offers[a]
	local received = record.offers[b]
	local nextData = profiles.copy(data)
	for auraId, amount in pairs(sent) do
		local entry = nextData.inventory[auraId]
		if not entry or entry.count < amount then
			return nil
		end
		entry.count -= amount
		if entry.count == 0 then
			nextData.inventory[auraId] = nil
			if not received[auraId] then
				if nextData.equipped == auraId then
					nextData.equipped = ""
				end
				local museumSlot = nextData.museum and table.find(nextData.museum, auraId)
				if museumSlot then
					table.remove(nextData.museum, museumSlot)
				end
			end
		end
	end
	for auraId, amount in pairs(received) do
		local inventory = nextData.inventory[auraId] or {count = 0, first = at, total = 0}
		local discovered = nextData.discovered[auraId] or {first = at, total = 0}
		local sourceOdds = record.odds and record.odds[b]
		local odds = sourceOdds and sourceOdds[auraId]
		inventory.count += amount
		inventory.last = at
		discovered.last = at
		discovered.total = math.min(MAX_STACK, (discovered.total or 0) + amount)
		inventory.total = discovered.total
		inventory.odds = odds or inventory.odds
		discovered.odds = odds or discovered.odds
		nextData.inventory[auraId] = inventory
		nextData.discovered[auraId] = discovered
	end
	nextData.tradeHistory = nextData.tradeHistory or {}
	table.insert(nextData.tradeHistory, 1, {
		id = record.id,
		partnerId = record.members[b].userId,
		partnerName = record.members[b].name,
		at = at,
		sent = sent,
		received = received,
	})
	while #nextData.tradeHistory > HISTORY_LIMIT do
		table.remove(nextData.tradeHistory)
	end
	return nextData
end

local function decide(id, state, staleOnly)
	return profiles.journal(id, function(current)
		if not current or current.state ~= "preparing" then
			return current
		end
		if staleOnly and os.time() < current.createdAt + PREPARE_LIFETIME then
			return current
		end
		current.state = state
		current.resolvedAt = os.time()
		return current
	end)
end

local function settle(slot, entry)
	if not slot.pendingTrade or slot.pendingTrade.id ~= entry.id then
		return false
	end
	if entry.state == "aborted" then
		return profiles.writeLocked(slot, slot.data, nil)
	end
	if entry.state ~= "committed" then
		return false
	end
	local nextData = apply(slot.data, entry, slot.id)
	if not nextData then
		warn("[BANANA RNG] Committed trade needs review", entry.id, slot.id)
		return false
	end
	return profiles.writeLocked(slot, nextData, nil)
end

local function commit(session, a, b)
	local valid, reason = validate(session)
	if not valid then
		return false, reason
	end
	local id = HttpService:GenerateGUID(false)
	local record = {
		id = id,
		state = "preparing",
		createdAt = os.time(),
		members = {peer(session.members[1]), peer(session.members[2])},
		offers = profiles.copy(session.offers),
		odds = {{}, {}},
	}
	for index, slot in ipairs({a, b}) do
		for auraId in pairs(record.offers[index]) do
			record.odds[index][auraId] = slot.data.inventory[auraId].odds
		end
	end
	local journalOk, created = profiles.journal(id, function(current)
		return current or record
	end)
	if not journalOk or not created or created.state ~= "preparing" then
		return false, "거래를 준비하지 못했습니다. 다시 시도해 주세요."
	end
	local reservation = {id = id}
	local firstSaved = profiles.writeLocked(a, a.data, reservation)
	local secondSaved = firstSaved and profiles.writeLocked(b, b.data, reservation)
	local wanted = if firstSaved and secondSaved then "committed" else "aborted"
	local decided, outcome = decide(id, wanted, false)
	if not decided and wanted == "committed" then
		-- A timed-out request may have committed. Both transitions inspect the same
		-- journal key and terminal decisions are immutable.
		decided, outcome = decide(id, "aborted", false)
	end
	if not decided or not outcome then
		return false, "거래 처리 결과를 확인 중입니다. 연결을 유지해 주세요."
	end
	local firstComplete = if a.pendingTrade then settle(a, outcome) else true
	local secondComplete = if b.pendingTrade then settle(b, outcome) else true
	if outcome.state == "committed" then
		return true, if firstComplete and secondComplete then "거래가 완료되었습니다." else "거래가 확정되었습니다. 인벤토리를 동기화하는 중입니다."
	end
	return false, "거래를 취소했습니다. 보유 오라를 유지합니다."
end

function Trade.start(profileModule, sendUpdate, didChange, auraCatalog, inventoryCapacity)
	profiles = profileModule
	notify = sendUpdate
	onChanged = didChange
	catalog = auraCatalog
	capacity = inventoryCapacity
	task.spawn(function()
		while true do
			task.wait(4)
			Trade.sweep()
		end
	end)
end

function Trade.recover(player)
	local pending = profiles.pendingTrade(player)
	if not pending then
		return true
	end
	local slot = profiles.begin(player, true)
	if not slot then
		return false
	end
	local success = false
	local ok, outcome = decide(pending.id, "aborted", true)
	if ok and outcome then
		success = settle(slot, outcome)
	end
	profiles.finish(slot)
	if success then
		needsRefresh[player.UserId] = nil
		onChanged(player)
	end
	return success
end

function Trade.sweep()
	local now = os.clock()
	for id, session in pairs(byUser) do
		if session.phase ~= "processing" and session.expires <= now and byUser[id] == session then
			close(session, false, "거래 시간이 만료되었습니다.")
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local id = player.UserId
		if profiles.pendingTrade(player) and now >= (recoveryAt[id] or 0) then
			recoveryAt[id] = now + 12
			task.spawn(Trade.recover, player)
		elseif needsRefresh[id] and profiles.ready(player) then
			needsRefresh[id] = nil
			onChanged(player)
		end
	end
end

function Trade.leave(player)
	local id = player.UserId
	local session = byUser[id]
	if session and session.phase ~= "processing" then
		close(session, false, "참가자가 서버를 떠났습니다.")
	end
	recoveryAt[id] = nil
	latestRequest[id] = nil
	needsRefresh[id] = nil
end

function Trade.action(player, action, payload)
	payload = if type(payload) == "table" then payload else {}
	local id = player.UserId
	local session = byUser[id]
	if action == "tradeRequest" then
		local targetId = payload.userId
		if type(targetId) ~= "number" or targetId ~= math.floor(targetId) or math.abs(targetId) > 9e15 or targetId == id then
			return false, "유효한 거래 상대를 선택해 주세요."
		end
		local now = os.clock()
		if latestRequest[id] and now - latestRequest[id] < 4 then
			return false, "잠시 후 다시 거래를 요청해 주세요."
		end
		local target = Players:GetPlayerByUserId(targetId)
		local targetData = target and profiles.get(target)
		if not target or not targetData or session or byUser[targetId] or not profiles.ready(player) or not profiles.ready(target)
			or (targetData.settings and targetData.settings.allowTrades == false)
		then
			return false, "현재 거래할 수 없는 플레이어입니다."
		end
		latestRequest[id] = now
		session = {
			phase = "request",
			members = {player, target},
			expires = now + REQUEST_LIFETIME,
			offers = {{}, {}},
			ready = {false, false},
			confirmed = {false, false},
			revision = 1,
		}
		byUser[id] = session
		byUser[targetId] = session
		present(session)
		return true
	end
	if not session or session.phase == "processing" then
		return false, "현재 수정할 수 있는 거래가 없습니다."
	end
	local index = sideIndex(session, player)
	if action == "tradeCancel" then
		close(session, false, "거래를 취소했습니다.")
		return true
	end
	if session.expires <= os.clock() then
		close(session, false, "거래 시간이 만료되었습니다.")
		return false, "만료된 거래입니다."
	end
	if action == "tradeRespond" then
		if session.phase ~= "request" or index ~= 2 or type(payload.accept) ~= "boolean"
			or payload.userId ~= session.members[1].UserId
		then
			return false, "유효한 거래 요청이 없습니다."
		end
		if not payload.accept then
			close(session, false, "거래 요청을 거절했습니다.")
			return true
		end
		session.phase = "active"
		session.expires = os.clock() + SESSION_LIFETIME
		present(session)
		return true
	end
	if session.phase ~= "active" or not validRevision(session, payload) then
		return false, "거래 목록이 변경되었습니다. 최신 목록을 확인해 주세요."
	end
	if action == "tradeOffer" then
		local auraId, amount = payload.id, payload.count
		if type(auraId) ~= "string" or #auraId > 64 or not catalog.byId[auraId]
			or type(amount) ~= "number" or amount ~= math.floor(amount) or amount < 0 or amount > MAX_QUANTITY
		then
			return false, "거래할 오라와 수량을 확인해 주세요."
		end
		local mine = session.offers[index]
		local data = profiles.get(player)
		if not profiles.ready(player) or (amount > 0 and (not canOffer(data, auraId, amount)
			or (not mine[auraId] and count(mine) >= OFFER_LIMIT)))
		then
			return false, "보호되지 않은 보유 오라를 최대 8종까지 선택할 수 있습니다."
		end
		local nextAmount = if amount > 0 then amount else nil
		if mine[auraId] ~= nextAmount then
			mine[auraId] = nextAmount
			session.revision += 1
			session.ready = {false, false}
			session.confirmed = {false, false}
		end
	elseif action == "tradeReady" then
		if not next(session.offers[1]) and not next(session.offers[2]) then
			return false, "거래할 오라를 한 종류 이상 선택해 주세요."
		end
		session.ready[index] = true
	elseif action == "tradeConfirm" then
		if not session.ready[1] or not session.ready[2] then
			return false, "두 참가자가 모두 1차 확인을 마쳐야 합니다."
		end
		session.confirmed[index] = true
		if session.confirmed[1] and session.confirmed[2] then
			local a = profiles.begin(session.members[1])
			local b = profiles.begin(session.members[2])
			if not a or not b then
				if a then profiles.finish(a) end
				if b then profiles.finish(b) end
				session.confirmed = {false, false}
				present(session)
				return false, "플레이어 데이터를 처리 중입니다. 다시 확인해 주세요."
			end
			session.phase = "processing"
			present(session)
			local ok, success, message = pcall(commit, session, a, b)
			profiles.finish(a)
			profiles.finish(b)
			if not ok then
				warn("[BANANA RNG] Trade service", success)
				success = false
				message = "거래 처리를 완료하지 못했습니다. 저장 결과를 확인합니다."
			end
			close(session, success, message)
			for _, member in ipairs(session.members) do
				if member.Parent == Players and not profiles.ready(member) then
					needsRefresh[member.UserId] = true
				end
				onChanged(member)
			end
			return true
		end
	else
		return false, "지원하지 않는 거래 기능입니다."
	end
	session.expires = os.clock() + SESSION_LIFETIME
	present(session)
	return true
end

return Trade

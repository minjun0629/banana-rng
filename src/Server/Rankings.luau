local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")

local Rankings = {}
local METRICS = {"rolls", "rarity", "collection", "luck", "events"}
local VALID = {rolls = true, rarity = true, collection = true, luck = true, events = true}
local LIMIT = 20
local LUCK_SCALE = 1000
local MAX_SCORE = 9_000_000_000_000_000
local WRITE_INTERVAL = 105
local PAGE_TTL = 30

local profiles
local computeLuck
local stores = {}
local queued = {}
local running = {}
local lastSaved = {}
local nextWrite = {}
local cache = {}
local cacheBusy = {}
local names = {}
local closing = false

local function nonnegative(number)
	return if type(number) == "number" and number == number then math.max(0, number) else 0
end

local function safeInteger(number)
	return math.floor(math.min(MAX_SCORE, nonnegative(number)))
end

local function collectionSize(discovered)
	local size = 0
	for _ in pairs(discovered or {}) do
		size += 1
	end
	return size
end

local function eventScore(data)
	return math.max(nonnegative(data.eventCount), nonnegative(data.eventsParticipated), nonnegative(data.eventParticipations))
end

local function score(data, metric)
	if metric == "rolls" then
		return safeInteger(data.rolls)
	elseif metric == "rarity" then
		return safeInteger(data.bestOdds)
	elseif metric == "collection" then
		return safeInteger(collectionSize(data.discovered))
	elseif metric == "luck" then
		local current = if computeLuck then computeLuck(data) else 0
		return safeInteger(math.max(nonnegative(current), nonnegative(data.maxLuck)) * LUCK_SCALE + 0.5)
	elseif metric == "events" then
		return safeInteger(eventScore(data))
	end
	return 0
end

local function displayValue(metric, value)
	return if metric == "luck" then value / LUCK_SCALE else value
end

local function eligibleForGlobal()
	return profiles.isDurable()
end

local function writeRank(userId, bundle)
	local id = tostring(userId)
	local saved = lastSaved[userId] or {}
	lastSaved[userId] = saved
	for _, metric in ipairs(METRICS) do
		local value = bundle[metric]
		if value > (saved[metric] or 0) then
			local ok, result = pcall(function()
				return stores[metric]:UpdateAsync(id, function(old)
					if type(old) == "number" and old >= value then
						return nil
					end
					return value
				end)
			end)
			if ok then
				saved[metric] = value
			else
				warn("[BANANA RNG] Ranking write", metric, userId, result)
			end
		end
	end
	running[userId] = nil
	local remaining = queued[userId]
	if remaining then
		local allSaved = true
		for _, metric in ipairs(METRICS) do
			if remaining[metric] > (saved[metric] or 0) then
				allSaved = false
				break
			end
		end
		if allSaved then
			queued[userId] = nil
		end
	end
end

local function pump()
	if not eligibleForGlobal() then
		return
	end
	local now = os.clock()
	local started = 0
	for id, bundle in pairs(queued) do
		if not running[id] and now >= (nextWrite[id] or 0) then
			running[id] = true
			nextWrite[id] = now + WRITE_INTERVAL
			task.spawn(writeRank, id, table.clone(bundle))
			started += 1
			if started == 2 then
				break
			end
		end
	end
end

function Rankings.start(profileModule, luckCallback)
	profiles = profileModule
	computeLuck = luckCallback
	if eligibleForGlobal() then
		for _, metric in ipairs(METRICS) do
			stores[metric] = DataStoreService:GetOrderedDataStore("BananaRngRanks_v1_" .. metric)
		end
	end
	task.spawn(function()
		while not closing do
			task.wait(5)
			pump()
		end
	end)
end

function Rankings.record(player)
	local data = profiles.get(player)
	if not data or not eligibleForGlobal() or player.UserId <= 0 then
		return
	end
	local id = player.UserId
	local known = lastSaved[id] or {}
	local bundle = queued[id] or {}
	local changed = false
	for _, metric in ipairs(METRICS) do
		bundle[metric] = math.max(score(data, metric), bundle[metric] or 0)
		if bundle[metric] > (known[metric] or 0) then
			changed = true
		end
	end
	if changed then
		queued[id] = bundle
	end
end

function Rankings.flush()
	closing = true
	local finalQueue = {}
	for id in pairs(queued) do
		finalQueue[id] = true
	end
	local deadline = os.clock() + 8
	while next(finalQueue) and os.clock() < deadline do
		local started = 0
		for id in pairs(finalQueue) do
			if not running[id] then
				finalQueue[id] = nil
				local bundle = queued[id]
				if bundle then
					running[id] = true
					task.spawn(writeRank, id, table.clone(bundle))
					started += 1
					if started == 2 then
						break
					end
				end
			end
		end
		task.wait(0.2)
	end
	while next(running) and os.clock() < deadline do
		task.wait(0.2)
	end
end

local function serverRanking(metric)
	local entries = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local data = profiles.get(player)
		if data then
			table.insert(entries, {
				userId = player.UserId,
				name = player.DisplayName,
				value = displayValue(metric, score(data, metric)),
			})
		end
	end
	table.sort(entries, function(a, b)
		return if a.value == b.value then a.userId < b.userId else a.value > b.value
	end)
	for index = #entries, LIMIT + 1, -1 do
		entries[index] = nil
	end
	return entries
end

local function resolveNames(entries)
	local lookup = {}
	for _, entry in ipairs(entries) do
		local active = Players:GetPlayerByUserId(entry.userId)
		if active then
			names[entry.userId] = active.DisplayName
		elseif not names[entry.userId] then
			table.insert(lookup, entry.userId)
		end
	end
	if #lookup > 0 then
		local ok, users = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, lookup)
		if ok then
			for _, user in ipairs(users) do
				names[user.Id] = user.DisplayName
			end
		end
	end
	for _, entry in ipairs(entries) do
		entry.name = names[entry.userId] or ("탐험가 #" .. entry.userId)
	end
end

local function globalRanking(metric)
	if not eligibleForGlobal() then
		return nil, "게시된 경험에 저장 서비스를 연결하면 글로벌 랭킹을 확인할 수 있습니다."
	end
	local hit = cache[metric]
	if hit and hit.untilTime > os.clock() then
		return hit.entries, hit.message
	end
	if cacheBusy[metric] then
		return if hit then hit.entries else nil, "글로벌 랭킹을 불러오는 중입니다."
	end
	cacheBusy[metric] = true
	local ok, result = pcall(function()
		local page = stores[metric]:GetSortedAsync(false, LIMIT, 1)
		return page:GetCurrentPage()
	end)
	local entries
	local message
	if ok then
		entries = {}
		for _, item in ipairs(result) do
			local id = tonumber(item.key)
			if id and type(item.value) == "number" then
				table.insert(entries, {userId = id, value = displayValue(metric, item.value)})
			end
		end
		resolveNames(entries)
	else
		warn("[BANANA RNG] Ranking read", metric, result)
		entries = if hit then hit.entries else nil
		message = "글로벌 랭킹을 일시적으로 불러올 수 없습니다."
	end
	cacheBusy[metric] = nil
	cache[metric] = {entries = entries, message = message, untilTime = os.clock() + (if ok then PAGE_TTL else 10)}
	return entries, message
end

function Rankings.list(_player, metric, scope)
	if not VALID[metric] or (scope ~= "server" and scope ~= "global") then
		return nil, "유효한 랭킹과 범위를 선택해 주세요."
	end
	if scope == "server" then
		return serverRanking(metric)
	end
	return globalRanking(metric)
end

return Rankings

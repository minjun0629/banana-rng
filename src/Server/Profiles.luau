-- The profile key owns its lease, purchase receipts, and trade reservation.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Profiles = {}
local LEASE_SECONDS = 150
local SAVE_SECONDS = 45
local VERSION = 2
local SESSION = game.JobId .. ":" .. HttpService:GenerateGUID(false)
local slots = {}
local loading = {}
local localStores = {}
local studioMemory = RunService:IsStudio() and game.PlaceId == 0
local closing = false
local newProfile
local normalizeProfile
local profileStore
local journalStore

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in pairs(value) do
		result[key] = copy(item)
	end
	return result
end

local function userId(player)
	return if type(player) == "number" then player else player.UserId
end

local function keyFor(id)
	return "user:" .. tostring(id)
end

local function retry(callback, tries)
	local detail
	for attempt = 1, tries or 4 do
		local ok, value = pcall(callback)
		if ok then
			return true, value
		end
		detail = tostring(value)
		if attempt < (tries or 4) then
			task.wait(0.3 * 2 ^ (attempt - 1) + math.random() * 0.1)
		end
	end
	return false, detail
end

local function isStudioAccessError(message)
	if not RunService:IsStudio() or type(message) ~= "string" then
		return false
	end
	local lower = string.lower(message)
	return string.find(lower, "studioaccesstoapisnotallowed", 1, true)
		or string.find(lower, "studio access to apis", 1, true)
		or string.find(lower, "publish this place", 1, true)
		or string.find(lower, "this place must be published", 1, true)
		or string.find(lower, "api services are not enabled", 1, true)
end

local function update(store, name, key, transform)
	if studioMemory then
		local records = localStores[name]
		if not records then
			records = {}
			localStores[name] = records
		end
		local replacement = transform(copy(records[key]))
		if replacement == nil then
			return nil
		end
		records[key] = copy(replacement)
		return copy(replacement)
	end
	return store:UpdateAsync(key, transform)
end

local function envelope(value)
	if type(value) ~= "table" then
		return {data = newProfile(), sequence = 0, receipts = {}}
	end
	if type(value.data) ~= "table" then
		return {data = value, sequence = 0, receipts = {}}
	end
	value.sequence = tonumber(value.sequence) or 0
	value.receipts = if type(value.receipts) == "table" then value.receipts else {}
	return value
end

local function normalized(data)
	local result = normalizeProfile and normalizeProfile(data)
	return if type(result) == "table" then result else data
end

local function lockedElsewhere(record)
	return type(record.lock) == "table"
		and record.lock.owner ~= SESSION
		and type(record.lock.expiresAt) == "number"
		and record.lock.expiresAt > os.time()
end

local function adopt(slot, record)
	-- Preserve the view of the live outer table for the gameplay controllers.
	table.clear(slot.data)
	for name, item in pairs(record.data) do
		slot.data[name] = item
	end
	slot.sequence = record.sequence
	slot.receipts = record.receipts
	slot.pendingTrade = record.pendingTrade
	slot.lockUntil = if record.lock then record.lock.expiresAt else 0
	slot.lastSave = os.clock()
	slot.pendingWrite = nil
end

local function executeWrite(slot)
	local operation = slot.pendingWrite
	local ok, record = retry(function()
		return update(profileStore, "profiles", slot.key, function(current)
			if type(current) ~= "table" then
				return nil
			end
			local ownsLease = type(current.lock) == "table" and current.lock.owner == SESSION
			if current.operation == operation.id and (operation.release or ownsLease) then
				return current
			end
			if not ownsLease or current.sequence ~= operation.sequence then
				return nil
			end
			local replacement = {
				version = VERSION,
				data = operation.data,
				sequence = operation.sequence + 1,
				operation = operation.id,
				receipts = operation.receipts,
				pendingTrade = operation.pendingTrade,
			}
			if not operation.release then
				replacement.lock = {owner = SESSION, expiresAt = os.time() + LEASE_SECONDS}
			end
			return replacement
		end)
	end, 3)
	if not ok then
		warn("[BANANA RNG] Profile write pending", slot.id, record)
		return false, "저장 응답을 확인하는 중입니다."
	end
	if record == nil then
		slot.lost = true
		slot.pendingWrite = nil
		return false, "다른 서버에서 저장 세션을 열었습니다."
	end
	adopt(slot, record)
	return true
end

function Profiles.start(defaultFactory, normalizer)
	newProfile = defaultFactory
	normalizeProfile = normalizer
	if not studioMemory then
		profileStore = DataStoreService:GetDataStore("BananaRngProfiles_v1")
		journalStore = DataStoreService:GetDataStore("BananaRngTradeJournal_v1")
	end
	task.spawn(function()
		while not closing do
			task.wait(5)
			for id, slot in pairs(slots) do
				if not slot.releasing and not slot.busy and not slot.lost
					and (slot.pendingWrite or os.clock() - slot.lastSave >= SAVE_SECONDS)
				then
					task.spawn(Profiles.save, id)
				end
				if slot.lost and slot.player.Parent then
					slot.player:Kick("이 서버에서 저장 세션을 유지할 수 없습니다. 다시 접속해 주세요.")
				end
			end
		end
	end)
end

function Profiles.isDurable()
	return not studioMemory
end

function Profiles.load(player)
	local id = userId(player)
	if slots[id] or loading[id] or closing then
		return nil, "이미 플레이어 데이터를 열고 있습니다."
	end
	loading[id] = true
	local key = keyFor(id)
	local function claim()
		return update(profileStore, "profiles", key, function(value)
			local record = envelope(value)
			if (tonumber(record.version) or 0) > VERSION or lockedElsewhere(record) then
				return nil
			end
			record.data = normalized(record.data)
			record.version = VERSION
			record.lock = {owner = SESSION, expiresAt = os.time() + LEASE_SECONDS}
			return record
		end)
	end
	local ok, record = retry(claim, 3)
	if not ok and isStudioAccessError(record) then
		studioMemory = true
		warn("[BANANA RNG] Studio API unavailable, using a local test session.")
		ok, record = retry(claim, 1)
	end
	loading[id] = nil
	if not ok then
		warn("[BANANA RNG] Profile load failed", id, record)
		return nil, "플레이어 데이터를 불러오지 못했습니다. 잠시 후 다시 접속해 주세요."
	end
	if not record then
		return nil, "이전 서버가 데이터를 저장 중입니다. 잠시 후 다시 접속해 주세요."
	end
	local slot = {id = id, key = key, data = {}, player = player}
	adopt(slot, record)
	slots[id] = slot
	return slot.data
end

function Profiles.get(player)
	local slot = slots[userId(player)]
	return if slot then slot.data else nil
end

function Profiles.pendingTrade(player)
	local slot = slots[userId(player)]
	return if slot then slot.pendingTrade else nil
end

function Profiles.ready(player)
	local slot = slots[userId(player)]
	return slot ~= nil and not slot.busy and not slot.releasing and not slot.pendingWrite and not slot.pendingTrade
		and not slot.lost and slot.lockUntil > os.time()
end

function Profiles.begin(player, allowPendingTrade)
	local slot = slots[userId(player)]
	if not slot or slot.busy or slot.releasing or slot.pendingWrite or slot.lost
		or slot.lockUntil <= os.time() or (slot.pendingTrade and not allowPendingTrade)
	then
		return nil
	end
	slot.busy = true
	return slot
end

function Profiles.finish(slot)
	slot.busy = nil
end

function Profiles.writeLocked(slot, data, pendingTrade, receipts, release)
	if not slot.busy or slot.pendingWrite or slot.lost then
		return false, "다른 저장 요청을 처리하는 중입니다."
	end
	slot.pendingWrite = {
		id = HttpService:GenerateGUID(false),
		data = copy(data),
		sequence = slot.sequence,
		receipts = copy(receipts or slot.receipts),
		pendingTrade = copy(pendingTrade),
		release = release == true,
	}
	return executeWrite(slot)
end

function Profiles.save(player, release)
	local slot = slots[userId(player)]
	if not slot or slot.busy or slot.lost or (slot.releasing and not release) then
		return false
	end
	slot.busy = true
	local ok, message
	if slot.pendingWrite then
		ok, message = executeWrite(slot)
		if ok and release and slot.lockUntil > 0 then
			ok, message = Profiles.writeLocked(slot, slot.data, slot.pendingTrade, nil, true)
		end
	else
		ok, message = Profiles.writeLocked(slot, slot.data, slot.pendingTrade, nil, release)
	end
	slot.busy = nil
	return ok, message
end

function Profiles.release(player)
	local id = userId(player)
	local slot = slots[id]
	if not slot or slot.releasing then
		return
	end
	slot.releasing = true
	local deadline = os.clock() + 15
	while slot.busy and os.clock() < deadline do
		task.wait(0.1)
	end
	if not slot.busy then
		local ok = Profiles.save(id, true)
		while not ok and not slot.lost and os.clock() < deadline do
			task.wait(0.4)
			ok = Profiles.save(id, true)
		end
	end
	if slots[id] == slot then
		slots[id] = nil
	end
end

function Profiles.flush()
	closing = true
	for id in pairs(slots) do
		task.spawn(Profiles.release, id)
	end
	local deadline = os.clock() + 23
	while next(slots) and os.clock() < deadline do
		task.wait(0.1)
	end
end

function Profiles.receipt(player, purchaseId, grant)
	if type(purchaseId) ~= "string" or #purchaseId == 0 or #purchaseId > 100 or not Profiles.isDurable() then
		return false
	end
	local slot = Profiles.begin(player)
	if not slot then
		return false
	end
	if slot.receipts[purchaseId] then
		Profiles.finish(slot)
		return true
	end
	local data = copy(slot.data)
	local granted, valid = pcall(grant, data)
	if not granted or valid == false then
		warn("[BANANA RNG] Receipt grant failed", purchaseId, valid)
		Profiles.finish(slot)
		return false
	end
	local receipts = copy(slot.receipts)
	receipts[purchaseId] = os.time()
	local saved = Profiles.writeLocked(slot, data, nil, receipts)
	Profiles.finish(slot)
	return saved == true
end

function Profiles.journal(id, transform)
	return retry(function()
		return update(journalStore, "trades", "trade:" .. id, transform)
	end, 3)
end

Profiles.copy = copy

return Profiles

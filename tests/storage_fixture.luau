local timestamp = 2000000000
local elapsed = 1
local os = {time = function() return timestamp end, clock = function() return elapsed end}
local task = {spawn = function() end, wait = function(delay) elapsed += delay or 0 end}
local function copy(value)
	if type(value) ~= "table" then return value end
	local result = {}
	for key, item in pairs(value) do result[key] = copy(item) end
	return result
end
local stores = {}
local fault
local function getStore(_, name)
	if stores[name] then return stores[name] end
	local store = {data = {}, name = name}
	function store:UpdateAsync(key, callback)
		local nextValue = callback(copy(self.data[key]))
		if fault then fault("before", self.name, key, nextValue) end
		if nextValue then self.data[key] = copy(nextValue) end
		if fault then fault("after", self.name, key, nextValue) end
		return copy(nextValue)
	end
	function store:GetSortedAsync()
		local entries = {}
		for key, value in pairs(self.data) do table.insert(entries, {key = key, value = value}) end
		table.sort(entries, function(a, b) return a.value > b.value end)
		return {GetCurrentPage = function() return entries end}
	end
	stores[name] = store
	return store
end
local playerList = {}
local players = {
	GetPlayers = function() return playerList end,
	GetPlayerByUserId = function(_, id)
		for _, player in ipairs(playerList) do if player.UserId == id then return player end end
	end,
}
local guid = 0
local studio = false
local services = {
	DataStoreService = {GetDataStore = getStore, GetOrderedDataStore = getStore},
	HttpService = {GenerateGUID = function() guid += 1 return "test-" .. guid end},
	RunService = {IsStudio = function() return studio end},
	Players = players,
	UserService = {GetUserInfosByUserIdsAsync = function() return {{Id = 12, DisplayName = "Archived"}} end},
}
local game = {JobId = "mock", PlaceId = 123}
function game:GetService(name) return services[name] end
local function warn(...) end
local function profilesModule()
	-- INCLUDE_Profiles --
end
local function tradeModule()
	-- INCLUDE_Trade --
end
local function rankingsModule()
	-- INCLUDE_Rankings --
end
local function setup()
	local profiles = profilesModule()
	profiles.start(function()
		return {rolls = 0, inventory = {}, discovered = {}, favorites = {}, museum = {}, settings = {}, maxLuck = 1}
	end, function(data)
		data.migrated = true
		return data
	end)
	return profiles
end
local messages = {}
local function gameplay(profiles)
	local trade = tradeModule()
	trade.start(profiles, function(player, event, payload)
		assert(event == "trade")
		messages[player.UserId] = copy(payload)
	end, function() end, {byId = {gold = {}, ruby = {}}})
	return trade
end
local function player(id)
	local p = {UserId = id, DisplayName = "P" .. id, Parent = players}
	table.insert(playerList, p)
	return p
end
local function setInventory(data, id, number)
	data.inventory[id] = {count = number, first = timestamp, last = timestamp, total = number, odds = 100}
	data.discovered[id] = {first = timestamp, last = timestamp, total = number, odds = 100}
end
local function negotiate(trade, a, b, both)
	elapsed += 5
	assert(trade.action(a, "tradeRequest", {userId = b.UserId}))
	assert(messages[b.UserId].incoming)
	assert(not trade.action(b, "tradeRespond", {accept = true, userId = 999}))
	assert(trade.action(b, "tradeRespond", {accept = true, userId = a.UserId}))
	assert(not trade.action(a, "tradeOffer", {id = "gold", count = -1, revision = 1}))
	assert(not trade.action(a, "tradeOffer", {id = "gold", count = 1, revision = 99}))
	assert(trade.action(a, "tradeOffer", {id = "gold", count = 1, revision = 1}))
	if both then
		assert(trade.action(a, "tradeReady", {revision = 2}))
		assert(trade.action(b, "tradeOffer", {id = "ruby", count = 2, revision = 2}))
		assert(not messages[a.UserId].ready)
		assert(not trade.action(a, "tradeConfirm", {revision = 2}))
	end
	local revision = messages[b.UserId].revision
	assert(not trade.action(a, "tradeConfirm", {revision = revision}))
	assert(trade.action(a, "tradeReady", {revision = revision}))
	assert(trade.action(b, "tradeReady", {revision = revision}))
	assert(trade.action(a, "tradeConfirm", {revision = revision}))
	assert(trade.action(b, "tradeConfirm", {revision = revision}))
end

local p = setup()
local a, b = player(10), player(11)
local ad, bd = assert(p.load(a)), assert(p.load(b))
assert(ad.migrated and p.ready(a))
local concurrent = setup()
assert(not concurrent.load(a))
setInventory(ad, "gold", 1)
setInventory(bd, "ruby", 4)
ad.museum = {"gold"}
local trade = gameplay(p)
assert(trade.action(a, "tradeRequest", {userId = b.UserId}))
assert(trade.action(b, "tradeRespond", {accept = true, userId = a.UserId}))
ad.favorites.gold = true
assert(not trade.action(a, "tradeOffer", {id = "gold", count = 1, revision = 1}))
ad.favorites.gold = nil
ad.equipped = "gold"
assert(not trade.action(a, "tradeOffer", {id = "gold", count = 1, revision = 1}))
ad.equipped = nil
assert(trade.action(a, "tradeCancel"))
negotiate(trade, a, b, true)
assert(ad.inventory.gold == nil and #ad.museum == 0)
assert(ad.inventory.ruby.count == 2 and ad.inventory.ruby.odds == 100)
assert(bd.inventory.ruby.count == 2 and bd.inventory.gold.count == 1)
assert(#ad.tradeHistory == 1 and #bd.tradeHistory == 1)
assert(messages[a.UserId].success and messages[b.UserId].success)

local grantCalls = 0
local function grant(data)
	grantCalls += 1
	data.gold = (data.gold or 0) + 100
	return true
end
local failures = 3
fault = function(when, storeName, key, nextValue)
	if when == "after" and storeName == "BananaRngProfiles_v1" and key == "user:10" and nextValue
		and nextValue.receipts["r1"] and failures > 0
	then
		failures -= 1
		error("Lost response after successful receipt write")
	end
end
assert(not p.receipt(a, "r1", grant))
assert(not p.ready(a))
fault = nil
assert(p.save(a))
assert(p.receipt(a, "r1", grant))
assert(grantCalls == 1 and ad.gold == 100)

setInventory(ad, "gold", 1)
failures = 3
fault = function(when, storeName, key, nextValue)
	if when == "before" and storeName == "BananaRngProfiles_v1" and key == "user:11" and nextValue
		and nextValue.pendingTrade and failures > 0
	then
		failures -= 1
		error("Second reservation write offline")
	end
end
negotiate(trade, a, b, false)
assert(not messages[a.UserId].success and ad.inventory.gold.count == 1 and bd.inventory.gold.count == 1)
fault = nil
assert(p.save(b))
assert(p.pendingTrade(b) and not p.ready(b))
assert(trade.recover(b))
assert(p.ready(a) and p.ready(b) and #ad.tradeHistory == 1 and #bd.tradeHistory == 1)

failures = 3
fault = function(when, storeName, _, nextValue)
	if when == "after" and storeName == "BananaRngTradeJournal_v1" and nextValue and nextValue.state == "committed" and failures > 0 then
		failures -= 1
		error("Journal confirmation response lost")
	end
end
negotiate(trade, a, b, false)
assert(messages[a.UserId].success and bd.inventory.gold.count == 2)
assert(#ad.tradeHistory == 2 and #bd.tradeHistory == 2)
fault = nil

setInventory(ad, "gold", 1)
failures = 3
fault = function(when, storeName, key, nextValue)
	if when == "before" and storeName == "BananaRngProfiles_v1" and key == "user:10" and nextValue
		and not nextValue.pendingTrade and nextValue.data.inventory.gold == nil and failures > 0
	then
		failures -= 1
		error("One committed participant cannot settle yet")
	end
end
negotiate(trade, a, b, false)
assert(messages[a.UserId].success and not p.ready(a))
assert(p.ready(b) and bd.inventory.gold.count == 3)
timestamp += 151
fault = nil
local rejoined = setup()
local ad2 = assert(rejoined.load(a))
assert(not rejoined.ready(a) and ad2.inventory.gold.count == 1)
local rejoinedTrade = gameplay(rejoined)
assert(rejoinedTrade.recover(a))
assert(rejoined.ready(a) and not ad2.inventory.gold and #ad2.tradeHistory == 3)
assert(rejoinedTrade.recover(a))
assert(#ad2.tradeHistory == 3 and bd.inventory.gold.count == 3)

ad2.rolls = 110
ad2.maxLuck = 3.369
local ranks = rankingsModule()
ranks.start(rejoined, function(data) return data.maxLuck end)
local entries = ranks.list(a, "rolls", "server")
assert(#entries == 1 and entries[1].value == 110 and entries[1].userId == 10)
local global = stores["BananaRngRanks_v1_luck"]
global.data["12"] = 1999
entries = ranks.list(a, "luck", "global")
assert(#entries == 1 and entries[1].value == 1.999 and entries[1].name == "Archived")
rejoined.release(a)
assert(not rejoined.get(a))
assert(concurrent.load(a).rolls == 110)

studio = true
game.PlaceId = 0
local studioProfile = setup()
assert(not studioProfile.isDurable())
local guest = player(-42)
assert(studioProfile.load(guest))
assert(not studioProfile.receipt(guest, "studio", grant))
print("Passed profile lease/migration, receipt idempotency, guarded two-party trades, aborted/committed recovery, studio fallback, ranking sort.")

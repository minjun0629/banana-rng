-- Headless ingress and scheduler integration with deterministic Roblox service doubles.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local function load(path, bindings)
	local chunk, message = loadstring(fs.readFile(path), "@" .. path)
	assert(chunk, message)
	setfenv(chunk, setmetatable(bindings, {__index = getfenv(0)}))
	return chunk()
end

local function copy(value)
	if type(value) ~= "table" then return value end
	local new = {}
	for key, child in pairs(value) do new[key] = copy(child) end
	return new
end

local function signal()
	local listeners = {}
	return {
		Connect = function(_, callback) table.insert(listeners, callback) end,
		Fire = function(_, ...) for _, callback in ipairs(listeners) do callback(...) end end,
	}
end

local time = 1000
local scheduled = {}
local function run(thread, ...)
	local ok, interval = coroutine.resume(thread, ...)
	assert(ok, debug.traceback(thread, tostring(interval)))
	if coroutine.status(thread) ~= "dead" then
		assert(type(interval) == "number" and interval > 0, "unexpected scheduler yield")
		scheduled[thread] = time + interval
	end
end
local function advance(seconds)
	local ending = time + seconds
	while true do
		local nextThread, nextTime
		for thread, when in pairs(scheduled) do
			if when <= ending and (not nextTime or when < nextTime) then
				nextThread, nextTime = thread, when
			end
		end
		if not nextThread then break end
		time = nextTime
		scheduled[nextThread] = nil
		run(nextThread, true)
	end
	time = ending
end

local task = {
	spawn = function(fn, ...) run(coroutine.create(fn), ...) end,
	wait = function(seconds) return coroutine.yield(seconds) end,
}
local Players = {PlayerAdded = signal(), PlayerRemoving = signal(), list = {}}
function Players:GetPlayers() return table.clone(self.list) end
function Players:GetPlayerByUserId(id)
	for _, player in ipairs(self.list) do
		if player.UserId == id then return player end
	end
end

local action = {OnServerEvent = signal()}
local update = {}
function update:FireClient(player, kind, payload)
	table.insert(player.messages, {kind = kind, data = copy(payload)})
end
function update:FireAllClients(kind, payload)
	for _, player in ipairs(Players.list) do self:FireClient(player, kind, payload) end
end
local function last(player, kind)
	for index = #player.messages, 1, -1 do
		local message = player.messages[index]
		if message.kind == kind then return message.data end
	end
	return nil
end

local shared = {
	Config = load("src/Shared/Config.luau", {Color3 = roblox.Color3}),
	AuraCatalog = load("src/Shared/AuraCatalog.luau", {Color3 = roblox.Color3}),
}
function shared:WaitForChild(name)
	assert(name == "Remotes")
	return {WaitForChild = function(_, remoteName) return ({Action = action, Update = update})[remoteName] end}
end
local MarketplaceService = {PromptGamePassPurchaseFinished = signal()}
local services = {
	Players = Players,
	ReplicatedStorage = {WaitForChild = function(_, name) assert(name == "Banana") return shared end},
	MarketplaceService = MarketplaceService,
	RunService = {IsStudio = function() return true end},
	Workspace = {GetServerTimeNow = function() return time end},
}
local closing = {}
local game = {
	GetService = function(_, name) return assert(services[name], name) end,
	BindToClose = function(_, callback) table.insert(closing, callback) end,
	JobId = "simulation",
}

local factory
local normalize
local loaded, saved = {}, {}
local Profiles = {
	start = function(setFactory, setNormalize) factory, normalize = setFactory, setNormalize end,
	load = function(player)
		loaded[player] = saved[player.UserId] and normalize(copy(saved[player.UserId])) or factory()
		return loaded[player]
	end,
	get = function(player) return loaded[player] end,
	ready = function(player) return loaded[player] ~= nil and not player.loading end,
	isDurable = function() return false end,
	release = function(player) saved[player.UserId], loaded[player] = copy(loaded[player]), nil end,
	flush = function() end,
}
local World = {
	start = function(callback) assert(type(callback) == "function") end,
	zone = function(player) return player.zone end,
	travel = function(player, zone) player.zone = zone return true end,
	near = function(player, which)
		return if which == "boss" then player.nearBoss else player.nearEvent
	end,
	event = function(id) assert(not id or shared.Config.events[id]) end,
	boss = function(hp, maxHp) assert(hp >= 0 and hp <= maxHp) end,
}
local Trade = {start = function() end, recover = function() end, leave = function() end, action = function() return true end}
local Rankings = {
	start = function() end, record = function() end, flush = function() end,
	list = function(player, id, scope)
		assert(scope == "server" and id == "rolls")
		return {{name = player.DisplayName, value = loaded[player].rolls}}
	end,
}
local server = {
	Rng = load("src/Server/Rng.luau", {}),
	Progress = load("src/Server/Progress.luau", {game = game, require = function(module) return module end}),
	Profiles = Profiles,
	Rankings = Rankings,
	World = World,
	Trade = Trade,
}

load("src/Server/Main.server.luau", {
	game = game,
	task = task,
	script = {Parent = server},
	require = function(module) return assert(module) end,
	Enum = roblox.Enum,
	Random = {new = function() return {NextInteger = function(_, minimum) return minimum end} end},
})

local function enter(userId)
	local player = {
		UserId = userId,
		DisplayName = "Explorer " .. userId,
		messages = {},
		zone = "Grassland",
		Parent = Players,
		attributes = {},
		CharacterAdded = signal(),
		SetAttribute = function(self, key, value) self.attributes[key] = value end,
	}
	table.insert(Players.list, player)
	Players.PlayerAdded:Fire(player)
	return player
end

local function send(player, name, payload)
	action.OnServerEvent:Fire(player, name, payload)
end

local player = enter(184)
local data = loaded[player]
assert(last(player, "state").rolls == 0)
assert(last(player, "state").progress.collectionTotal == #shared.AuraCatalog.list)
local stranger = {Parent = Players}
send(stranger, "roll")
send(player, "setGold", {value = 100000})
assert(data.currencies.Gold == 240)
send(player, "roll", {id = "the_last_banana", luck = 1000, result = "the_last_banana"})
assert(data.rolls == 1 and data.inventory.banana.count == 1)
assert(last(player, "roll").id == "banana" and last(player, "roll").isNew)
assert(last(player, "patch").changedAura.inventory.count == 1)
assert(player.attributes.BananaAura == "banana")
send(player, "roll")
assert(data.rolls == 1, "server cooldown must reject immediate repeats")

send(player, "settings", {key = "stopAura", value = "banana"})
send(player, "settings", {key = "auto", value = true})
advance(2.5)
assert(data.rolls == 2 and data.inventory.banana.count == 2)
assert(not last(player, "patch").settings.auto and last(player, "roll").streak == 2)
advance(3)
assert(data.rolls == 2, "stop-aura must halt the scheduler")
send(player, "usePotion", {id = "luck_potion"})
assert(data.maxLuck == 1.35 and last(player, "state").progress.luck == 1.35)
send(player, "travel", {id = "Void"})
assert(player.zone == "Grassland" and last(player, "error"))
player.zone = "Void"
advance(1.3)
send(player, "snapshot")
assert(last(player, "state").zone == "Grassland" and not data.visited.Void, "restricted geometry must never grant its biome rewards")
send(player, "travel", {id = "Desert"})
assert(player.zone == "Desert" and data.visited.Desert)
assert(last(player, "state").progress.biomeLuck == 0.06)
send(player, "rank", {id = "rolls", scope = "server"})
assert(last(player, "ranking").entries[1].value == 2)

advance(23)
assert(last(player, "event").id == "BloodMoon")
send(player, "discovery")
assert(data.eventCount == 0)
player.nearEvent = true
send(player, "discovery")
send(player, "discovery")
assert(data.eventCount == 1, "same event reward must be idempotent")
assert(data.daily.events == 1)

local partner = enter(185)
advance(14)
assert(last(player, "boss").hp > 0)
local full = last(player, "boss").hp
send(player, "boss")
assert(last(player, "boss").hp == full, "server checks boss proximity")
player.nearBoss = true
partner.nearBoss = true
send(player, "boss")
local afterOne = last(player, "boss").hp
send(player, "boss")
assert(last(player, "boss").hp == afterOne and afterOne < full)
send(partner, "boss")
advance(1)
send(partner, "boss")
partner.loading = true
for _ = 1, 50 do
	if last(player, "boss").hp == 0 then break end
	advance(0.85)
	send(player, "boss")
end
assert(data.bossWins == 1 and loaded[partner].bossWins == 0, "busy contributor should wait for profile ownership")
partner.loading = false
advance(2)
assert(loaded[partner].bossWins == 1, "busy contributor receives the queued reward")

Players.PlayerRemoving:Fire(player)
player.Parent = nil
table.remove(Players.list, 1)
local rejoined = enter(player.UserId)
assert(last(rejoined, "state").rolls == 2)
assert(loaded[rejoined].inventory.banana.count == 2)
assert(loaded[rejoined].visited.Desert)
for _, callback in ipairs(closing) do callback() end

print("Main integration passed: roll, security guards, Auto settings, cooldown, travel, world event, boss, profile reconnect")

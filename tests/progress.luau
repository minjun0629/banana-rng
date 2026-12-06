-- Run with Lune from the project root.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local function loadModule(path, environment)
	local chunk, message = loadstring(fs.readFile(path), "@" .. path)
	assert(chunk, message)
	setfenv(chunk, setmetatable(environment, {__index = getfenv(0)}))
	return chunk()
end

local Config = loadModule("src/Shared/Config.luau", {Color3 = roblox.Color3})
local Catalog = loadModule("src/Shared/AuraCatalog.luau", {Color3 = roblox.Color3})
local services = {ReplicatedStorage = {
	WaitForChild = function(_, name)
		assert(name == "Banana")
		return {Config = Config, AuraCatalog = Catalog}
	end,
}}
local Progress = loadModule("src/Server/Progress.luau", {
	game = {GetService = function(_, name) return services[name] end},
	require = function(module) return module end,
})

local function profile()
	local data = Progress.default()
	data.discovered = {}
	data.inventory = {}
	data.favorites = {}
	data.rolls = 0
	return data
end

local function action(data, kind, id, count)
	return Progress.action(data, kind, {id = id, count = count})
end

local function goal(data, id)
	for _, entry in ipairs(Progress.view(data).goals) do
		if entry.id == id then return entry end
	end
	error("missing goal " .. id)
end

local data = profile()
assert(Progress.view(data).collectionTotal >= 100)
assert(Progress.view(data).collectionCount == 0)
assert(Progress.autoLimit(data) == 300)
assert(Progress.museumLimit(data) == 5)
assert(Progress.capacity(data) == 72)

assert(action(data, "usePotion", "luck_potion"))
local firstExpiry = data.activePotions.Fortune.endsAt
assert(action(data, "usePotion", "luck_potion"))
assert(data.activePotions.Fortune.endsAt == firstExpiry + Config.potions.luck_potion.duration)
assert(data.potions.luck_potion == nil)
assert(Progress.normalize(data).activePotions.Fortune.endsAt >= firstExpiry + Config.potions.luck_potion.duration - 1)
data.potions.luck_potion = 1
assert(not action(data, "usePotion", "luck_potion"))
assert(data.potions.luck_potion == 1)
assert(action(data, "usePotion", "speed_potion"))
local luck, speed, eventBonus = Progress.modifiers(data, "GoldenHour")
assert(math.abs(luck - 1.60) < 1e-10 and speed == 0.30 and eventBonus == 0)
assert(data.maxLuck == 1)
Progress.recordLuck(data, "GoldenHour")
assert(data.maxLuck == luck)
assert(math.abs(Progress.modifiers(data, "GoldenHour", "Void") - 1.78) < 1e-10)
assert(Progress.view(data, nil, "Void").biomeLuck == 0.18)
data.potions.divine_potion = 1
assert(action(data, "usePotion", "divine_potion"))
assert(not action(data, "usePotion", "luck_potion"))
assert(data.potions.luck_potion == 1)
assert(goal(data, "daily_potion").current == 1)
assert(action(data, "claim", "daily_potion"))
assert(not action(data, "claim", "daily_potion"))
assert(data.currencies.Gold == 360)

assert(Progress.grantAura(data, "banana", 12, false, 2))
assert(Progress.grantAura(data, "golden_banana", 3, false, 126))
assert(not Progress.grantAura(data, "banana", 2, true, 2))
assert(data.inventory.banana.count == 12 and data.discovered.banana.total == 14)
assert(data.discovered.golden_banana.odds == 126)
assert(action(data, "exhibit", "banana"))
assert(not action(data, "craft", "royal_graft"))
assert(data.inventory.banana.count == 12 and data.inventory.golden_banana.count == 3)

data.currencies.Essence = 18
data.favorites.golden_banana = true
assert(not action(data, "craft", "royal_graft"))
assert(data.currencies.Essence == 18)
data.favorites.golden_banana = nil
assert(action(data, "craft", "royal_graft"))
assert(data.currencies.Essence == 0)
assert(not data.inventory.banana and not data.inventory.golden_banana)
assert(data.discovered.banana and data.discovered.golden_banana)
assert(data.inventory.royal_graft.count == 1 and #data.museum == 0)

Progress.grantAura(data, "banana", 2)
local previousGold = data.currencies.Gold
data.equipped = "banana"
assert(not action(data, "sell", "banana", 2))
data.equipped = ""
assert(not action(data, "sell", "banana", 3))
assert(not action(data, "sell", "banana", 0 / 0))
assert(action(data, "sell", "banana", 1))
assert(data.currencies.Gold == previousGold + Progress.saleValue(Catalog.byId.banana))
assert(action(data, "salvage", "banana", 1))
assert(data.currencies.Essence == Progress.salvageValue(Catalog.byId.banana))
assert(not data.inventory.banana)
local rare = Catalog.byId.frozen_banana
Progress.grantAura(data, rare.id, 1, true, 70)
Progress.onRoll(data, rare, true)
assert(goal(data, "daily_rare").current == 1)
assert(goal(data, "daily_rolls").current == 1)
assert(not data.inventory[rare.id])
assert(goal(data, "daily_rare").claimed == false)

assert(not Progress.canTravel(data, "Celestial"))
assert(Progress.canTravel(data, "Celestial", "AncientPortal"))
assert(not Progress.canTravel(data, "Void", "AncientPortal"))
assert(Progress.canTravel(data, "Void", "VoidStorm"))
for _, id in ipairs(Config.biomeOrder) do Progress.visit(data, id) end
assert(goal(data, "pathfinder").current == 9)
assert(action(data, "claim", "pathfinder"))
assert(data.titles.Peelwalker and data.equippedTitle == "Peelwalker")
assert(action(data, "equipTitle", "Peelwalker"))
assert(data.equippedTitle == nil)
assert(action(data, "equipTitle", "Peelwalker"))
assert(data.equippedTitle == "Peelwalker")
Progress.onBoss(data)
assert(data.bossWins == 1 and data.eventCount == 1)
assert(goal(data, "daily_event").current == 1)
assert(goal(data, "boss").current == 1)

for index, aura in ipairs(Catalog.list) do
	if index <= 60 then Progress.grantAura(data, aura.id) end
end
assert(Progress.canTravel(data, "Void"))
assert(Progress.capacity(data) == 96)
assert(goal(data, "collection_50").current == 50)
assert(action(data, "claim", "collection_50"))
assert(action(data, "claim", "collection_half"))
assert(data.cosmetics.botanist_lantern)
assert(action(data, "equipCosmetic", "botanist_lantern"))
assert(data.equippedCosmetic == "botanist_lantern")

assert(Progress.applyPass(data, "archivist"))
assert(Progress.capacity(data) == 196 and Progress.museumLimit(data) == 8)
assert(Progress.applyPass(data, "automaton"))
assert(Progress.autoLimit(data) == 0 and data.cosmetics.founders_banner)
assert(Progress.grantProduct(data, "gold_bundle"))
assert(data.currencies.Patron == 12)
assert(action(data, "buy", "forest_signal"))
assert(data.currencies.Patron == 0 and data.cosmetics.forest_signal)
assert(not action(data, "buy", "forest_signal"))

data.daily.day -= 1
assert(goal(data, "daily_rare").current == 0 and not goal(data, "daily_potion").claimed)
assert(data.daily.day < Progress.dailyView(data).day)
Progress.onRoll(data, Catalog.byId.frozen_banana, true)
assert(goal(data, "daily_rare").current == 1 and data.daily.day == Progress.dailyView(data).day)
assert(goal(data, "pathfinder").claimed)
local legacy = Progress.normalize({inventory = {}, discovered = {}})
assert(legacy.currencies.Gold > 0 and legacy.potions.luck_potion == 2 and legacy.maxLuck == 1)

print("Progress tests passed: limits, effects, crafting, sales, historical records, quests, exploration, and guaranteed commerce")

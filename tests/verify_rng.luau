local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local function loadSource(path)
	return luau.load(fs.readFile(path), {
		debugName = path,
		environment = {Color3 = roblox.Color3},
	})()
end

local Catalog = loadSource("src/Shared/AuraCatalog.luau")
local Rng = loadSource("src/Server/Rng.luau")
local Config = loadSource("src/Shared/Config.luau")

assert(#Catalog.list == 115)
local seen = {}
for _, aura in ipairs(Catalog.list) do
	assert(not seen[aura.id] and Catalog.byId[aura.id] == aura)
	assert(aura.craftOnly == (Config.recipes[aura.id] ~= nil))
	assert(not aura.biome or Config.biomes[aura.biome])
	assert(not aura.event or Config.events[aura.event])
	seen[aura.id] = true
end

local function ratioFor(weights, total, rank)
	local sum = 0
	for id, weight in pairs(weights) do
		if Catalog.byId[id].rank >= rank then sum += weight end
	end
	return sum / total
end

local base, baseOdds, nominal = Rng.distribution(Catalog, "Grassland", nil, 1, 0, {})
assert(baseOdds.the_last_banana == 100_000_000)
assert(baseOdds.banana == Catalog.byId.banana.baseOdds)
assert(base.frozen_banana and base.salt_widow)
local boosted, _, boostedPool = Rng.distribution(Catalog, "Grassland", nil, 3.5, 0, {})
assert(ratioFor(boosted, boostedPool, 4) > ratioFor(base, nominal, 4))
assert(ratioFor(boosted, boostedPool, 2) <= 0.84)
local cold, coldOdds = Rng.distribution(Catalog, "Snowfield", "BloodMoon", 1, 0.5, {})
assert(cold.glacier_vault and cold.bloodseed and cold.redshift_dragon)
assert(not base.glacier_vault and not base.bloodseed)
assert(coldOdds.glacier_vault > 1 and not cold.royal_graft)

local combinations = 0
for _, biome in ipairs(Config.biomeOrder) do
	for order = 0, #Config.eventOrder do
		local event = Config.eventOrder[order]
		for _, luck in ipairs({1, 2, 4, 8}) do
			for _, pity in ipairs({{}, {Epic = 24, Legendary = 117}, {Epic = 31}, {Divine = 1499}}) do
				local weights, odds, total, guard = Rng.distribution(Catalog, biome, event, luck, 1, pity)
				local sum = 0
				for id, weight in pairs(weights) do
					local aura = Catalog.byId[id]
					assert(weight == math.floor(weight) and weight > 0)
					assert(odds[id] == total / weight and odds[id] >= 1)
					assert(not aura.biome or aura.biome == biome)
					assert(not aura.event or aura.event == event)
					assert(not aura.craftOnly)
					assert(guard == 0 or (aura.rank >= guard and not aura.pityExempt))
					sum += weight
				end
				assert(sum == total)
				local findFirst = {NextInteger = function() return 1 end}
				local findLast = {NextInteger = function(_, _, upper) return upper end}
				assert(weights[Rng.draw(Catalog, weights, total, findFirst).id])
				assert(weights[Rng.draw(Catalog, weights, total, findLast).id])
				combinations += 1
			end
		end
	end
end

local before = {Epic = 11, Legendary = 17, Divine = 20}
Rng.advance(before, Catalog.byId.the_last_banana)
assert(before.Epic == 12 and before.Legendary == 18 and before.Divine == 21)
Rng.advance(before, Catalog.byId.king_banana)
assert(before.Epic == 0 and before.Legendary == 0 and before.Divine == 22)

local state = 154835191
local sampled = {}
local seeded = {NextInteger = function(_, _, maximum)
	state = (state * 48271) % 2147483647
	return state % maximum + 1
end}
local trials = 100000
for _ = 1, trials do
	local aura = Rng.draw(Catalog, base, nominal, seeded)
	sampled[aura.rank] = (sampled[aura.rank] or 0) + 1
end
local commonObserved = (sampled[1] or 0) / trials
local commonExpected = 1 - ratioFor(base, nominal, 2)
assert(math.abs(commonObserved - commonExpected) < 0.011)

print(("Catalog 115, %d exact distributions, 100,000 sampled draws, pity and eligibility passed"):format(combinations))

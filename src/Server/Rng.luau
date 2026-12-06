--!strict
-- Integer ticket allocation. Rank-1 entries share the remaining tickets.
local Rng = {}

Rng.pity = {
	{ id = "Epic", rank = 4, cap = 32 },
	{ id = "Legendary", rank = 5, cap = 145 },
	{ id = "Mythical", rank = 6, cap = 520 },
	{ id = "Divine", rank = 7, cap = 1500 },
}

local affinities: {[string]: {[string]: boolean}} = {
	BloodMoon = {cursed = true, mask = true, ghost = true, dragon = true},
	MeteorShower = {cosmic = true, comet = true, forge = true, prism = true},
	SolarEclipse = {eclipse = true, ghost = true, seraph = true, monolith = true},
	VoidStorm = {rift = true, cursed = true, storm = true, archive = true},
	GoldenHour = {crown = true, clockwork = true, altar = true, orbit = true},
	AncientPortal = {relic = true, rift = true, archive = true, monolith = true},
}

local function eligible(aura, biome, event)
	return not aura.craftOnly and (aura.biome == nil or aura.biome == biome)
		and (aura.event == nil or aura.event == event)
end

function Rng.distribution(catalog, biome: string?, event: string?, luck: number, eventBonus: number, pity)
	local total = catalog.totalTickets
	local weights, odds = {}, {}
	local guard, rareSum, commonBase = 0, 0, 0
	luck = math.clamp(luck, 1, 8)
	eventBonus = math.clamp(eventBonus, 0, 1.5)
	for _, rule in ipairs(Rng.pity) do
		if (pity[rule.id] or 0) >= rule.cap - 1 then
			guard = rule.rank
		end
	end
	local modifiers = {}
	for rank = 2, 11 do
		local bonus = 1
		for _, rule in ipairs(Rng.pity) do
			if rank >= rule.rank then
				local progress = (pity[rule.id] or 0) / rule.cap
				bonus = math.max(bonus, 1 + 3 * math.clamp((progress - 0.55) / 0.45, 0, 1)^1.45)
			end
		end
		modifiers[rank] = {luck = luck^(0.48 + rank * 0.065), pity = bonus}
	end
	for _, aura in ipairs(catalog.list) do
		if not eligible(aura, biome, event) then continue end
		if guard > 0 and (aura.rank < guard or aura.pityExempt) then continue end
		if aura.rank == 1 then
			commonBase += aura.weight
		else
			local modifier = modifiers[aura.rank]
			local multiplier = modifier.luck * (if aura.pityExempt then 1 else modifier.pity)
			if event then
				if aura.event == event then
					multiplier *= 1 + eventBonus
				elseif affinities[event] and affinities[event][aura.style] then
					multiplier *= 1.28 + eventBonus * 0.4
				end
			end
			multiplier = math.min(multiplier, if aura.rank >= 9 then 7 else 22)
			local weight = math.max(1, math.floor(aura.weight * multiplier))
			weights[aura.id] = weight
			rareSum += weight
		end
	end

	if guard > 0 and rareSum == 0 then
		return Rng.distribution(catalog, biome, event, luck, eventBonus, {})
	end
	if guard == 0 then
		local ceiling = math.floor(total * 0.84)
		if rareSum > ceiling then
			local factor = ceiling / rareSum
			rareSum = 0
			for id, weight in pairs(weights) do
				local adjusted = math.max(1, math.floor(weight * factor))
				weights[id] = adjusted
				rareSum += adjusted
			end
		end
		local remaining, assigned, last = total - rareSum, 0, nil
		for _, aura in ipairs(catalog.list) do
			if aura.rank == 1 and eligible(aura, biome, event) then
				local weight = math.floor(remaining * aura.weight / commonBase)
				weights[aura.id] = weight
				assigned += weight
				last = aura.id
			end
		end
		if last then
			weights[last] += remaining - assigned
		else
			total = rareSum
		end
	else
		total = rareSum
	end

	for id, weight in pairs(weights) do
		if weight > 0 then odds[id] = total / weight end
	end
	return weights, odds, total, guard
end

function Rng.draw(catalog, weights, total: number, random)
	local ticket = random:NextInteger(1, total)
	for _, aura in ipairs(catalog.list) do
		ticket -= weights[aura.id] or 0
		if ticket <= 0 then return aura end
	end
	error("RNG ticket allocation is incomplete")
end

function Rng.advance(pity, aura)
	for _, rule in ipairs(Rng.pity) do
		if aura.rank >= rule.rank and not aura.pityExempt then
			pity[rule.id] = 0
		else
			pity[rule.id] = math.min((pity[rule.id] or 0) + 1, rule.cap - 1)
		end
	end
end

return Rng

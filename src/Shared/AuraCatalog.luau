--!strict
-- Curatorial order also supplies a stable art seed. Keep existing rows in place.
local tiers = {
	{ id = "Common", color = Color3.fromRGB(185, 205, 181), ticket = 6470000 },
	{ id = "Uncommon", color = Color3.fromRGB(120, 222, 146), ticket = 2010000 },
	{ id = "Rare", color = Color3.fromRGB(105, 189, 255), ticket = 660000 },
	{ id = "Epic", color = Color3.fromRGB(191, 139, 255), ticket = 175000 },
	{ id = "Legendary", color = Color3.fromRGB(255, 199, 97), ticket = 20000 },
	{ id = "Mythical", color = Color3.fromRGB(255, 119, 157), ticket = 2400 },
	{ id = "Divine", color = Color3.fromRGB(255, 239, 158), ticket = 360 },
	{ id = "Celestial", color = Color3.fromRGB(128, 237, 255), ticket = 75 },
	{ id = "Transcendent", color = Color3.fromRGB(242, 174, 251), ticket = 17 },
	{ id = "Secret", color = Color3.fromRGB(255, 130, 116), ticket = 5 },
	{ id = "Unknown", color = Color3.fromRGB(240, 232, 255), ticket = 2 },
}

-- Name, sculpture, finish, secondary finish, lore, with optional habitat and event.
local folios = {
	{
		{"Banana", "orbit", "F5CB58", "83A956", "A travelling seed. It follows the warmth of your footsteps."},
		{"Greenhorn", "blade", "A9C54D", "EAED99", "A sharp little bunch, picked long before it was ready."},
		{"Pocket Grove", "garden", "9FCC5E", "FFC478", "Three seedlings have made a garden in your shadow."},
		{"Peel Lantern", "relic", "F4A444", "F8E8A1", "An open peel holds the evening light for a few moments longer."},
		{"Speckled Bunch", "swarm", "E0A757", "785D43", "Each brown freckle marks a day ripening above the tide."},
		{"Sundried Curl", "relic", "CD8751", "F8CB7C", "A dried crescent rattles like a seed pod in the desert wind."},
		{"Raincoat Peel", "coral", "D4DA6C", "7EB7B9", "The leaf funnels island rain into a necklace of droplets."},
		{"Dewbell", "bloom", "EBDF8F", "83D7B0", "A blossom which rings softly before the tide turns."},
		{"Tide Peel", "coral", "F8CB84", "6EB5BD", "Once a little offering, now returned by the sea."},
		{"Papercut Crescent", "prism", "F0DEB4", "C98D62", "A paper peel folded from a page of the harbour ledger."},
	},
	{
		{"Candy Spiral", "orbit", "FFABAF", "FFF3AE", "A sweet ribbon that leaves a trail of spun sugar."},
		{"Ember Peel", "flame", "F28B48", "EDC86C", "The roast is long over. Its last little sparks still rise."},
		{"Reef Fingers", "coral", "60CBBB", "FF9D7F", "Small crescents grow where the reef first meets the sun."},
		{"Inkblot Bunch", "mask", "73789C", "DABD9B", "A scholar spilled ink across a specimen and gave it a face."},
		{"Marsh Whistle", "toxic", "8DB658", "D7F971", "The swamp has taught an empty peel to breathe."},
		{"Moth Grove", "chrysalis", "AEC591", "F5BA84", "Lantern moths have sewn a shelter from a broad banana leaf."},
		{"Banana Compass", "clockwork", "AF8056", "DCF3A6", "Its needle searches for the orchard buried beneath the isle."},
		{"Frostbite Bunch", "frost", "9DCEE7", "E4FBFF", "Ice marks every curve with little branching veins."},
		{"Ape's Hoard", "altar", "BF8647", "F7DB71", "A careful stack of prized fruit preserved in amber."},
		{"Sugarwake", "comet", "F2BA93", "B3EEF5", "A warm crescent hurtles forward through cold sea spray."},
	},
	{
		{"Frozen Banana", "frost", "9AD9FF", "E7F7FD", "A crown of frost grows from a fruit locked in clear ice."},
		{"Toxic Banana", "toxic", "91EC5E", "3F9D76", "Alchemists warn against following its luminous trail into the marsh."},
		{"Fire Banana", "flame", "FF8445", "FFE085", "Each split in the peel opens onto a bright coal."},
		{"Thunder Banana", "thunder", "D4ECFF", "CCA0FF", "Storm charge snaps between the fruit and its jagged husk."},
		{"Ghost Banana", "ghost", "B0DBED", "B5B6F2", "The fruit arrives first. The piece of orchard it remembers arrives after."},
		{"Sandclock Peel", "clockwork", "EDB36B", "98644E", "A pair of husks measures time in drifting grains.", "Desert"},
		{"Vinebreaker", "blade", "6BD381", "D6E464", "A living sickle tended by silver tendrils.", "Forest"},
		{"Perigee Pulp", "comet", "82B7FD", "D7C8FF", "Its long tail is a warning to ships in the lower sky."},
		{"Hollow Harbour", "choir", "78C8D5", "F5D89B", "An empty crescent sounds like waves under the pier.", "Ocean"},
		{"Saffron Shell", "chrysalis", "FFCA6B", "E98359", "A tiny animal stirs behind the resin panels."},
	},
	{
		{"Golden Banana", "orbit", "FFD76D", "FDF3A5", "Hammered gold follows the curve of the first island fruit."},
		{"Cursed Banana", "cursed", "AD69ED", "633A9E", "The roots of a buried orchard have split its stone skin."},
		{"Ampere Crown", "crown", "7ECFFC", "ECC8FF", "A diadem strung with arcs instead of jewels."},
		{"Basalt Brood", "forge", "F97545", "502840", "A volcanic bunch kept incandescent within a cage of dark glass.", "Volcanic"},
		{"Ivory Canticle", "choir", "F7E5C7", "8AC3C1", "The notes of a long harvest song have hardened into ivory."},
		{"Prismatic Grafter", "prism", "B5B8FF", "FFD2BA", "Glass panes refract a single peel into a choir of crescents."},
		{"Lantern Eel", "coral", "39DCC2", "5266A2", "A deep-sea hunter sends little lights ahead of its tail.", "Ocean"},
		{"Salt Widow", "mask", "E2E8EB", "9A8DAF", "A strand of salt cuts a grin into a mask of worn shell."},
		{"Moss Basilica", "garden", "7FBD78", "DCD095", "A half-buried greenhouse rests on a grove of tiny curved pillars.", "Forest"},
		{"Bloodseed", "bloom", "EE6072", "FFB478", "Under the red moon, a single open blossom sets crimson seed.", nil, "BloodMoon"},
	},
	{
		{"King Banana", "crown", "FFD15C", "F26A98", "The Orchard King's spiked crown circles a broken throne."},
		{"Cinder Regent", "altar", "FF9B60", "DC504F", "It rises from the caldera when the old furnace starts again.", "Volcanic"},
		{"Glacier Vault", "frost", "8DE0F9", "BDC4FD", "A vault of ice preserves a bunch from the first winter.", "Snowfield"},
		{"Banana Tempest", "storm", "70C6FB", "E2F4F8", "Wind turns six tattered leaves into the eye of a thunderhead."},
		{"Red Harvest", "blade", "F36272", "FFD1A2", "Three ceremonial sickles return to their wielder at dusk."},
		{"The Gilded Engine", "clockwork", "FFC471", "6FD3BF", "Its escapement strikes the minute when daylight turns to gold.", nil, "GoldenHour"},
		{"Pale Opera", "mask", "DAD5FE", "F692B5", "A court mask surrounded by swells of music from an empty stage."},
		{"The Living Reliquary", "relic", "DBB6EB", "93D3B3", "A gilded casket carries a seed that still responds to rain."},
		{"Glass Kraken", "coral", "57D8CD", "DD90D2", "The tips of its glass arms each shelter a crescent pearl.", "Ocean"},
		{"Sable Germination", "cursed", "C185E4", "81D77C", "The blight finally took root in the arched ruins.", "Corrupted"},
	},
	{
		{"Banana Dragon", "dragon", "F6BD61", "C73F66", "The first dragon of the Crown is all frilled scales, claws and folded gold."},
		{"Oroboros Orchard", "garden", "B8DF78", "DB975A", "A grove of interlocking stems grafts itself into a living ring."},
		{"The Peel Forge", "forge", "FFA643", "B978E2", "The fruit is carried through an ancient press and emerges bright as a blade."},
		{"Cathedral Moth", "chrysalis", "EAC0F3", "7DF0D3", "The wings look like stained glass from the ruined orchard chapel."},
		{"Rime Herald", "choir", "BCEAFF", "9D99FF", "Its sharpest note can crack the oldest glacier.", "Snowfield"},
		{"Mirage Coil", "storm", "FCD389", "F792B9", "The crescent stirs up a spiral of dry dust and hot air.", "Desert"},
		{"Omen Brood", "swarm", "E997CF", "523F8B", "Nestlings have taken flight from a cursed crown.", "Corrupted"},
		{"Ironfruit Leviathan", "dragon", "73C7D7", "E2BF7B", "It curves its armoured body around a current deep below the island."},
		{"Asterfall", "comet", "FFE6A0", "CF93FC", "A piece of orchard rock carried back to earth by a meteor.", nil, "MeteorShower"},
		{"Umbra Cantor", "eclipse", "E4B7FE", "F6A36F", "A blackened fruit appears against the sun's last ring.", nil, "SolarEclipse"},
	},
	{
		{"Banana God", "seraph", "FFE79C", "F9B0BF", "Six wings unfold around an ember so bright it casts its own horizon."},
		{"Golden Covenant", "altar", "FFD681", "BFEFB8", "The island's founders carved their vow around an untouched branch."},
		{"Temple of Rime", "monolith", "BAF0FF", "7E9EF9", "A floating vault of glacial glass carries the silence under the snow.", "Snowfield"},
		{"The Opaline Choir", "choir", "F4CCC6", "B6EDF7", "A hymn refracts through a procession of carved mother-of-pearl crescents."},
		{"Dawnseed Phoenix", "dragon", "FFB461", "FFEEAA", "A bird of folded peel with a new branch hidden in the ashes."},
		{"Nectar of Hours", "clockwork", "FFCC78", "87DDB5", "Golden nectar climbs between two bowls while the clock turns backward."},
		{"Verdant Apostle", "seraph", "A5EA99", "F6F9AA", "A pair of seed wings spreads above an orchard shrine.", "Forest"},
		{"Coronal Fragment", "eclipse", "FF97A7", "FFF5B9", "The sun's exposed ring was bright enough to split its peel.", nil, "SolarEclipse"},
		{"Gravity Well", "monolith", "B09CE9", "69E0EB", "Fallen crescents curve inward toward a seed with no visible surface.", "Void"},
		{"Ivory Horizon", "prism", "F5EBDF", "8CC7FF", "Where the sky once ended, a thousand pale blades stand guard.", "Celestial"},
	},
	{
		{"Cosmic Banana", "cosmic", "AF95FF", "76EAEF", "A galaxy wraps its arms around the cool centre of the fruit."},
		{"The Lunar Orchard", "universe", "ACCBFF", "D5B5F8", "Its moons carry trees that ripen once every hundred winters.", "Celestial"},
		{"Choir Above Tides", "seraph", "73E0E5", "FFC8AE", "A winged fruit hitching a ride on the tide pulled by the moon."},
		{"Aster Crown", "crown", "F7D4FF", "81CFFF", "Its halo holds seven stars that sailors once used to find home.", "Celestial"},
		{"Orchard of Echoes", "archive", "9FC8EF", "B9A7F8", "A cabinet of concentric fruits keeps a recording of every harvest."},
		{"Void Grafter", "rift", "C987F9", "75DCDD", "The graft joins a living orchard to a broken branch beyond reach.", "Void"},
		{"Occult Phases", "eclipse", "BF8BFA", "FFA3AE", "The fruit's shadow falls across multiple moons at once."},
		{"Meteor Basilica", "forge", "FDB17F", "869EFF", "Falling stone assembled into a chapel with a glowing fruit on its spire.", nil, "MeteorShower"},
		{"The Needle of Dawn", "blade", "F7E6AF", "88D3E8", "A bright crescent cut so finely its point divides daylight."},
		{"First Waygate", "rift", "85F7D9", "AD9AFE", "The oldest portal in the orchard takes the shape of the fruit that opened it.", nil, "AncientPortal"},
	},
	{
		{"Banana Universe", "universe", "C39BFF", "FFD383", "Tiny moons cross the ridges of a planet-sized banana."},
		{"Causality Grove", "garden", "9DF6D2", "DD94F5", "The fruit falls and its blossom opens several heartbeats later."},
		{"Horizon Dragon", "dragon", "AAA9FA", "FFD67E", "Its tail drags a torn strip of horizon behind it."},
		{"Vesper Singularity", "cosmic", "A782F2", "F98FAC", "Starlight cannot leave the bottom of this crescent.", "Void"},
		{"The Royal Orrery", "clockwork", "F8CE8D", "AABFFF", "A king's mechanism draws the movement of the worlds in solid gold."},
		{"Architect of Blossoms", "bloom", "F7A7CF", "F1FFB3", "In the space between its petals, the first flower is drawn into being."},
		{"Schism Above the Sea", "rift", "76DFFA", "DD92EF", "Cold light spills across the ocean from an old fold in the sky."},
		{"Oath of the Sixth Wing", "seraph", "F8CDAD", "E6ABF8", "The last guardian of the lantern orchard folds its wings in mourning."},
		{"Incandescent Tithe", "altar", "FFD480", "FD91A9", "Six offerings circle the one fruit that the sun refused to take.", nil, "GoldenHour"},
		{"The Inverted Regent", "crown", "C58AF8", "83EEED", "Beneath a storm of shattered rings, it wears its crown upside down.", nil, "VoidStorm"},
	},
	{
		{"Genesis Graft", "archive", "FEE4AB", "A5F9D7", "A cabinet carries the first pattern used to grow an orchard."},
		{"The Starving Mouth", "mask", "B989E1", "FD815D", "This smiling hollow is the shape a dimension leaves when it eats itself.", "Void"},
		{"Astral Decree", "monolith", "82CEF9", "EBACFA", "A deed to the night, carved through a slab of frozen light.", "Celestial"},
		{"Caldera of Suns", "forge", "FF966F", "FFE395", "A mould for suns lies open and molten beneath its peel."},
		{"The Fractured Eden", "chrysalis", "CDA2FF", "7EE6BA", "Its last orchard sleeps under the ribs of a broken shell."},
		{"Redshift Dragon", "dragon", "FD829A", "E5C6FF", "Its scales glow red as the creature flies past the edge of sight.", nil, "BloodMoon"},
		{"Suture of the Deep", "coral", "62F0D2", "9BB1FC", "Glass roots sew a hole in the lowest ocean trench."},
		{"A Hundred Astral Bells", "choir", "F0B8F4", "FCE6A4", "A peal marching through worlds with no air to carry sound."},
		{"Daybreak Revenant", "ghost", "F8BBAB", "DDC3F6", "The sun went out. Its reflection kept walking.", nil, "SolarEclipse"},
		{"The Harvest Below", "cursed", "DD8AF0", "F795BD", "One last orchard grows on the far side of the storm.", nil, "VoidStorm"},
	},
	{
		{"The Last Banana", "rift", "FFF0BE", "C9B2FF", "The horizon bends around a silent fruit, and every branch points home."},
		{"Chorus of the Unborn", "choir", "D1B9FF", "A8F4E6", "It sounds like a harvest in a world that hasn't been planted yet."},
		{"Quiet After Gravity", "universe", "B6CBFF", "F5B4E6", "Untethered moons remember their final orbit.", "Void"},
		{"Verdict of All Seeds", "blade", "F0DBAC", "FFFFD9", "All the island's sickles fall into place around a single kernel."},
		{"A Thing Beyond White", "prism", "FFEDFF", "B9F7FF", "Its facets turn and return a colour no one has seen before.", "Celestial"},
		{"Flesh of Perihelion", "comet", "FFB48F", "FFF1BD", "It has carried the heat of the young sun ever since their first meeting."},
		{"Unwaking Furnace", "monolith", "C5A6F3", "FA9C8D", "Beyond the basalt, the ash remembers a fire that has not started."},
		{"Gate Without Return", "rift", "C6F5FE", "F6BFFF", "One path through the impossible door leads back older than the orchard.", nil, "AncientPortal"},
		{"The Orchard Before Time", "archive", "ECD9B8", "B4F3BF", "Its brittle terraces were here before the first minute passed."},
		{"Crown of No Kingdom", "crown", "EFCCF0", "FCDE9B", "It circles the empty place where a sovereign once stood."},
	},
}

local crafts = {
	{5, "Royal Graft", "crown", "FCD27B", "E3A0D6", "Two orchards grow beneath the same gilded crown."},
	{6, "Basilica Bloom", "bloom", "FFBD94", "9DE7CF", "The first flower to open at a former king's altar."},
	{7, "Aurora Forge", "forge", "98EAF2", "F3A3E8", "An icy furnace in which great sheets of light are tempered."},
	{8, "Crown of Orbits", "cosmic", "F5CB8E", "A9CBFE", "Its celestial jewels move in an orbital pattern with no repeated night."},
	{9, "Relic of the First Peel", "relic", "FFF0BE", "95DBBF", "The oldest fruit on the island left behind a shell of amber."},
}

local icons = {
	orbit = "◉", bloom = "✿", frost = "❄", toxic = "◈", flame = "♨", thunder = "ϟ",
	ghost = "◌", cursed = "⛧", crown = "♛", dragon = "✦", cosmic = "✵", seraph = "✧",
	universe = "◎", rift = "◇", blade = "⟐", relic = "⧫", coral = "❋", storm = "≋",
	comet = "☄", monolith = "⬖", chrysalis = "⬡", prism = "△", clockwork = "⊙",
	choir = "♪", eclipse = "◐", garden = "❧", mask = "☾", swarm = "⁙", archive = "▤",
	forge = "✶", altar = "⟁",
}

local function rgb(hex: string): Color3
	return Color3.fromRGB(tonumber(hex:sub(1, 2), 16) or 0, tonumber(hex:sub(3, 4), 16) or 0, tonumber(hex:sub(5, 6), 16) or 0)
end

local function slug(name: string): string
	return (name:lower():gsub("'", ""):gsub("[^%w]+", "_"))
end

type Aura = {
	id: string, name: string, rank: number, tier: string, style: string, seed: number,
	color: Color3, accent: Color3, description: string, biome: string?, event: string?,
	craftOnly: boolean, pityExempt: boolean, weight: number, baseOdds: number, icon: string,
}

local total = 100000000
local variation = {1.31, 1.24, 1.16, 1.1, 1.03, 0.97, 0.86, 0.77, 0.66, 0.56}
local list: {Aura} = {}
local byId: {[string]: Aura} = {}

local function add(rank: number, name: string, style: string, finish: string, secondary: string, description: string, biome: string?, event: string?, index: number?)
	local tier = tiers[rank]
	local weight = if index then math.max(1, math.floor(tier.ticket * variation[index])) else 0
	if name == "The Last Banana" then weight = 1 end
	local aura: Aura = {
		id = slug(name), name = name, rank = rank, tier = tier.id, style = style, seed = 4387 + #list * 197,
		color = rgb(finish), accent = rgb(secondary), description = description,
		biome = biome, event = event, craftOnly = index == nil,
		pityExempt = rank >= 9 or event ~= nil, weight = weight, baseOdds = if weight > 0 then total / weight else 0,
		icon = icons[style] or "◆",
	}
	assert(byId[aura.id] == nil, aura.id)
	list[#list + 1] = aura
	byId[aura.id] = aura
end

for rank, group in ipairs(folios) do
	for index, row in ipairs(group) do
		add(rank, row[1], row[2], row[3], row[4], row[5], row[6], row[7], index)
	end
end

for _, row in ipairs(crafts) do
	add(row[1] :: number, row[2] :: string, row[3] :: string, row[4] :: string, row[5] :: string, row[6] :: string)
end

local commons, commonTotal, commonCount, baseRares = {}, 0, 0, 0
for _, aura in ipairs(list) do
	if aura.rank == 1 then
		commonCount += 1
		commons[commonCount] = aura
		commonTotal += aura.weight
	elseif not aura.craftOnly and (not aura.biome or aura.biome == "Grassland") and not aura.event then
		baseRares += aura.weight
	end
end
local commonRemaining = total - baseRares
local commonAssigned = 0
for index, aura in ipairs(commons) do
	local baseline = if index == commonCount then commonRemaining - commonAssigned
		else math.floor(commonRemaining * aura.weight / commonTotal)
	aura.baseOdds = total / baseline
	commonAssigned += baseline
end

return { list = list, byId = byId, tiers = tiers, totalTickets = total }

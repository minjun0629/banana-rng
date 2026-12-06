local Config = {}

Config.potions = {
	luck_potion = {id = "luck_potion", name = "Luck Potion", description = "햇살을 담은 시럽. 3분 동안 상위 오라 추첨에 힘을 보탭니다.", icon = "✦", price = 95, currency = "Gold", group = "Fortune", duration = 180, luck = 0.35},
	super_luck = {id = "super_luck", name = "Super Luck Potion", description = "정글에서 농축한 황금 꿀. 4분 동안 행운을 높입니다.", icon = "✶", price = 320, currency = "Gold", group = "Fortune", duration = 240, luck = 0.75},
	divine_potion = {id = "divine_potion", name = "Divine Potion", description = "태양 제단의 한 방울. 90초 동안 강한 행운을 발휘합니다.", icon = "☀", price = 3, currency = "Crystal", group = "Fortune", duration = 90, luck = 1.65},
	speed_potion = {id = "speed_potion", name = "Speed Potion", description = "서리 바람을 병에 담았습니다. 2분 동안 Roll 간격이 짧아집니다.", icon = "ϟ", price = 150, currency = "Gold", group = "Tempo", duration = 120, speed = 0.30},
	fortune_elixir = {id = "fortune_elixir", name = "Fortune Elixir", description = "껍질의 편린을 증류한 영약. 5분 동안 행운을 높입니다.", icon = "◈", price = 80, currency = "Essence", group = "Fortune", duration = 300, luck = 1.10},
	event_potion = {id = "event_potion", name = "Event Potion", description = "천문대에서 배합한 용액. 3분 동안 진행 중인 이벤트 오라 확률을 높입니다.", icon = "☾", price = 22, currency = "Essence", group = "Event", duration = 180, eventBonus = 0.60},
}
Config.potionOrder = {"luck_potion", "super_luck", "speed_potion", "event_potion", "fortune_elixir", "divine_potion"}

Config.gear = {
	fortune_ring = {id = "fortune_ring", name = "Fortune Ring", description = "정글 호박을 감싼 얇은 금세공 반지.", icon = "◌", price = 350, currency = "Gold", luck = 0.20, color = Color3.fromRGB(255, 202, 91), style = "ring"},
	celestial_crown = {id = "celestial_crown", name = "Celestial Crown", description = "밤하늘의 궤도를 엮은 청금빛 왕관.", icon = "♛", price = 180, currency = "Essence", luck = 0.55, eventBonus = 0.20, color = Color3.fromRGB(172, 194, 255), style = "crown"},
	void_pendant = {id = "void_pendant", name = "Void Pendant", description = "심연으로 열린 작은 틈을 유리 안에 가둔 펜던트.", icon = "◇", price = 7, currency = "Crystal", luck = 0.25, eventBonus = 0.40, color = Color3.fromRGB(186, 110, 253), style = "pendant"},
	ancient_hourglass = {id = "ancient_hourglass", name = "Ancient Hourglass", description = "모래 대신 작은 씨앗이 흐르는 고대 모래시계.", icon = "⌛", price = 1200, currency = "Gold", luck = 0.15, speed = 0.22, color = Color3.fromRGB(234, 162, 101), style = "hourglass"},
	divine_necklace = {id = "divine_necklace", name = "Divine Necklace", description = "제단의 빛을 고리마다 한 가닥씩 묶은 목걸이.", icon = "✧", price = 16, currency = "Crystal", luck = 0.85, speed = 0.07, color = Color3.fromRGB(255, 238, 168), style = "necklace"},
}
Config.gearOrder = {"fortune_ring", "ancient_hourglass", "celestial_crown", "void_pendant", "divine_necklace"}

Config.cosmetics = {
	amber_filament = {id = "amber_filament", name = "Amber Filament", description = "등 뒤에 호박색 빛의 궤적이 남습니다.", icon = "✦", price = 550, currency = "Gold", color = Color3.fromRGB(255, 183, 66), style = "trail"},
	dusk_halo = {id = "dusk_halo", name = "Dusk Halo", description = "해 질 녘의 보랏빛 고리가 어깨 위를 맴돕니다.", icon = "◉", price = 70, currency = "Essence", color = Color3.fromRGB(180, 122, 255), style = "halo"},
	orchard_banner = {id = "orchard_banner", name = "Orchard Banner", description = "기록 보관소의 황금 문장이 이름 위에 표시됩니다.", icon = "⚑", price = 5, currency = "Crystal", color = Color3.fromRGB(236, 209, 119), style = "banner"},
	botanist_lantern = {id = "botanist_lantern", name = "Botanist Lantern", description = "도감의 절반을 채운 조사원에게 지급되는 등불.", icon = "♧", color = Color3.fromRGB(105, 227, 174), style = "lantern"},
	zenith_halo = {id = "zenith_halo", name = "Zenith Halo", description = "도감 완성을 기념하는 백금색 후광.", icon = "✹", color = Color3.fromRGB(255, 241, 195), style = "halo"},
	founders_banner = {id = "founders_banner", name = "Founder's Banner", description = "탐험 후원자에게 지급되는 배너.", icon = "⚑", color = Color3.fromRGB(252, 149, 100), style = "banner"},
	aurora_trail = {id = "aurora_trail", name = "Aurora Trail", description = "이벤트 관측 패키지에 포함된 오로라 궤적.", icon = "✧", color = Color3.fromRGB(112, 224, 253), style = "trail"},
	nightglass_halo = {id = "nightglass_halo", name = "Nightglass Halo", description = "야광 유리로 빚은 장식 고리.", icon = "◉", color = Color3.fromRGB(162, 176, 255), style = "halo"},
}

Config.recipes = {
	royal_graft = {
		id = "royal_graft", name = "Royal Graft", description = "황금 가지를 왕국의 문장에 접붙여 새로운 계통을 만듭니다.", kind = "Craft",
		ingredients = {{id = "banana", count = 12}, {id = "golden_banana", count = 3}}, price = 18, currency = "Essence", output = "royal_graft",
	},
	basilica_bloom = {
		id = "basilica_bloom", name = "Basilica Bloom", description = "독무에 잠긴 씨앗을 서리 결정으로 안정시켜 괴이한 꽃을 피웁니다.", kind = "Craft",
		ingredients = {{id = "toxic_banana", count = 2}, {id = "frozen_banana", count = 2}}, price = 45, currency = "Essence", output = "basilica_bloom",
	},
	aurora_forge = {
		id = "aurora_forge", name = "Aurora Forge", description = "불꽃과 번개를 한 주형에 담아 오로라의 고리를 주조합니다.", kind = "Craft",
		ingredients = {{id = "fire_banana", count = 2}, {id = "thunder_banana", count = 1}}, price = 90, currency = "Essence", output = "aurora_forge",
	},
	crown_of_orbits = {
		id = "crown_of_orbits", name = "Crown of Orbits", description = "왕가의 접목 오라에 천구의 궤도를 새겨 진화시킵니다.", kind = "Evolve",
		ingredients = {{id = "royal_graft", count = 1}, {id = "cosmic_banana", count = 1}}, price = 6, currency = "Crystal", output = "crown_of_orbits",
	},
	relic_of_the_first_peel = {
		id = "relic_of_the_first_peel", name = "Relic of the First Peel", description = "대성당의 꽃과 처음 태어난 장막을 한 유물에 봉합합니다.", kind = "Evolve",
		ingredients = {{id = "basilica_bloom", count = 1}, {id = "aurora_forge", count = 1}, {id = "cursed_banana", count = 1}}, price = 8, currency = "Crystal", output = "relic_of_the_first_peel",
	},
}
Config.recipeOrder = {"royal_graft", "basilica_bloom", "aurora_forge", "crown_of_orbits", "relic_of_the_first_peel"}

-- Assign Creator Dashboard IDs before enabling commerce. Paid items are guaranteed.
Config.passes = {
	archivist = {id = "archivist", name = "Archivist Pass", description = "오라 보관 슬롯 100종 및 박물관 전시 슬롯 3칸 추가.", marketplaceId = 0, inventorySlots = 100, museumSlots = 3},
	automaton = {id = "automaton", name = "Automaton Pass", description = "Auto Roll 300회 제한을 해제하고 후원자 장식을 해금합니다.", marketplaceId = 0, cosmetic = "founders_banner", unlimitedAuto = true},
}
Config.products = {
	gold_bundle = {id = "gold_bundle", name = "Field Supply Credits", description = "장식 상점 전용 후원 크레딧 12개를 지급합니다.", marketplaceId = 0, reward = {Patron = 12}},
	event_bundle = {id = "event_bundle", name = "Aurora Observatory Pack", description = "오로라 궤적 장식과 후원 크레딧 5개를 지급합니다.", marketplaceId = 0, reward = {Patron = 5, cosmetic = "aurora_trail"}},
	nightglass = {id = "nightglass", name = "Nightglass Halo", description = "야광 유리 장식을 지급합니다.", marketplaceId = 0, reward = {cosmetic = "nightglass_halo"}},
}
Config.cosmetics.forest_signal = {id = "forest_signal", name = "Forest Signal", description = "후원 크레딧으로 구입할 수 있는 정글 신호등 장식.", icon = "✣", price = 12, currency = "Patron", color = Color3.fromRGB(108, 255, 173), style = "lantern"}
Config.autoRollBatch = 300
Config.inventorySlots = 72
Config.museumSlots = 5

Config.biomes = {
	Grassland = {id = "Grassland", name = "Banana Island", description = "황금 제단과 조사 기지가 자리한 첫 번째 섬.", icon = "✦", color = Color3.fromRGB(247, 195, 91), luck = 0},
	Desert = {id = "Desert", name = "Saffron Dunes", description = "오래된 제단이 모습을 드러낸 사프란빛 사구.", icon = "☀", color = Color3.fromRGB(255, 187, 105), luck = 0.06},
	Snowfield = {id = "Snowfield", name = "Frozen Banana Mountain", description = "껍질 모양 얼음 절벽이 솟은 산맥.", icon = "❄", color = Color3.fromRGB(147, 223, 255), luck = 0.08},
	Volcanic = {id = "Volcanic", name = "Banana Volcano", description = "녹은 설탕처럼 빛나는 용암이 분화구를 흐릅니다.", icon = "△", color = Color3.fromRGB(255, 114, 61), luck = 0.10},
	Ocean = {id = "Ocean", name = "Peelwater Quay", description = "바나나 잎을 닮은 산호와 파도에 깎인 유리빛 해안.", icon = "≈", color = Color3.fromRGB(71, 227, 214), luck = 0.05},
	Forest = {id = "Forest", name = "Golden Jungle", description = "황금 숲의 잎 아래에 오래된 수로가 이어집니다.", icon = "❋", color = Color3.fromRGB(169, 235, 113), luck = 0.07},
	Corrupted = {id = "Corrupted", name = "Toxic Banana Swamp", description = "부패한 뿌리와 녹색 안개로 뒤덮인 습지.", icon = "☠", color = Color3.fromRGB(230, 115, 217), luck = 0.12},
	Celestial = {id = "Celestial", name = "Banana Kingdom", description = "도감 20종을 달성하거나 고대 포털이 열리면 진입할 수 있습니다.", icon = "✧", color = Color3.fromRGB(214, 181, 255), luck = 0.15, requiredCollection = 20, accessEvent = "AncientPortal"},
	Void = {id = "Void", name = "Cosmic Banana Realm", description = "도감 35종을 달성하거나 심연 폭풍이 일어나면 진입할 수 있습니다.", icon = "◈", color = Color3.fromRGB(134, 114, 255), luck = 0.18, requiredCollection = 35, accessEvent = "VoidStorm"},
}
Config.biomeOrder = {"Grassland", "Desert", "Snowfield", "Volcanic", "Ocean", "Forest", "Corrupted", "Celestial", "Void"}

Config.events = {
	BloodMoon = {id = "BloodMoon", name = "Blood Moon", description = "붉은 달이 떠오르면 저주받은 바나나의 기운이 강해집니다.", icon = "☾", duration = 180, color = Color3.fromRGB(239, 83, 116)},
	MeteorShower = {id = "MeteorShower", name = "Meteor Shower", description = "낙하한 광석을 조사해 재료를 찾으세요.", icon = "✦", duration = 180, color = Color3.fromRGB(255, 157, 95)},
	SolarEclipse = {id = "SolarEclipse", name = "Solar Eclipse", description = "태양이 가려지는 동안에만 그림자의 오라가 나타납니다.", icon = "◐", duration = 160, color = Color3.fromRGB(255, 206, 122)},
	VoidStorm = {id = "VoidStorm", name = "Void Storm", description = "심연으로 이어지는 균열이 섬 위에 열립니다.", icon = "◇", duration = 180, color = Color3.fromRGB(186, 109, 255)},
	GoldenHour = {id = "GoldenHour", name = "Golden Hour", description = "황금빛 햇살이 머무는 동안 모든 플레이어의 행운이 증가합니다.", icon = "☀", duration = 170, luck = 0.25, color = Color3.fromRGB(255, 217, 116)},
	AncientPortal = {id = "AncientPortal", name = "Ancient Portal", description = "조사 기록에 관계없이 천상계로 갈 수 있는 문이 잠시 열립니다.", icon = "◉", duration = 200, color = Color3.fromRGB(145, 208, 255)},
}
Config.eventOrder = {"BloodMoon", "MeteorShower", "SolarEclipse", "VoidStorm", "GoldenHour", "AncientPortal"}

Config.rankings = {
	rolls = {id = "rolls", name = "Roll 횟수", description = "오라에 도전한 누적 횟수."},
	rarity = {id = "rarity", name = "최고 희귀도", description = "획득한 오라 중 가장 낮은 추첨 확률의 역수."},
	collection = {id = "collection", name = "수집 종수", description = "도감에 등록한 오라의 고유 종수."},
	luck = {id = "luck", name = "최고 Luck", description = "행운 배율의 최고 기록."},
	events = {id = "events", name = "이벤트 참여", description = "조사 또는 전투에 참여한 이벤트 횟수."},
}
Config.rankingOrder = {"rolls", "rarity", "collection", "luck", "events"}

return Config

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ids = require(script.Parent:WaitForChild("AudioIds"))
local Audio = {}

-- The ping is used in Roblox Creator Hub's Sound example. Wind, water and
-- landing are the current Roblox character sound assets.
local ping = "rbxasset://sounds/electronicpingshort.wav"
local switch = "rbxasset://sounds/switch.wav"
local wind = "rbxasset://sounds/action_falling.ogg"
local surf = "rbxasset://sounds/action_swim.mp3"
local impact = "rbxasset://sounds/action_jump_land.mp3"
local splash = "rbxasset://sounds/impact_water.mp3"

local scenes = {
	Grassland = {root = -3, notes = {0, 7, 12, 16, 7, 4, 9, 12}, beat = 0.77, ambience = wind, speed = 0.52},
	Desert = {root = -5, notes = {0, 1, 7, 8, 7, 5, 3, 1}, beat = 0.91, ambience = wind, speed = 0.73},
	Snowfield = {root = 2, notes = {0, 7, 14, 12, 7, 4, 16, 14}, beat = 1.02, ambience = wind, speed = 0.92},
	Volcanic = {root = -9, notes = {0, 0, 6, 7, 12, 10, 6, 1}, beat = 0.69, ambience = wind, speed = 0.40},
	Ocean = {root = -2, notes = {0, 7, 9, 14, 12, 9, 7, 4}, beat = 0.89, ambience = surf, speed = 0.51},
	Forest = {root = -1, notes = {0, 3, 7, 12, 10, 7, 5, 3}, beat = 0.81, ambience = wind, speed = 0.55},
	Corrupted = {root = -8, notes = {0, 1, 6, 10, 13, 10, 6, 1}, beat = 1.07, ambience = wind, speed = 0.60},
	Celestial = {root = 4, notes = {0, 7, 11, 12, 16, 19, 14, 11}, beat = 0.93, ambience = wind, speed = 0.66},
	Void = {root = -12, notes = {0, 6, 1, 10, 12, 6, 13, 1}, beat = 1.17, ambience = wind, speed = 0.36},
	BloodMoon = {root = -8, notes = {0, 3, 6, 7, 6, 12, 10, 3}, beat = 0.65, ambience = wind, speed = 0.67},
	MeteorShower = {root = 1, notes = {0, 7, 12, 19, 12, 9, 16, 7}, beat = 0.59, ambience = wind, speed = 0.88},
	SolarEclipse = {root = -4, notes = {0, 11, 10, 19, 16, 14, 7, 4}, beat = 1.00, ambience = wind, speed = 0.47},
	VoidStorm = {root = -12, notes = {0, 1, 6, 0, 13, 10, 6, 1}, beat = 0.63, ambience = wind, speed = 0.81},
	GoldenHour = {root = 2, notes = {0, 4, 7, 9, 12, 11, 7, 4}, beat = 0.74, ambience = wind, speed = 0.51},
	AncientPortal = {root = -5, notes = {0, 2, 7, 13, 14, 12, 9, 7}, beat = 0.81, ambience = wind, speed = 0.69},
}

local notesByStyle = {
	orbit = {0, 4, 7, 12, 16}, bloom = {0, 2, 7, 9, 14},
	frost = {0, 7, 12, 19, 14}, toxic = {0, 1, 6, 10, 13},
	flame = {0, 7, 10, 12, 17}, thunder = {0, 4, 6, 12, 18},
	ghost = {0, 3, 7, 14, 15}, cursed = {0, 6, 10, 13, 18},
	crown = {0, 4, 7, 11, 19}, dragon = {0, 1, 5, 7, 12},
	cosmic = {0, 7, 11, 14, 21}, seraph = {0, 4, 11, 14, 19},
	universe = {0, 9, 12, 16, 23}, rift = {0, 1, 8, 11, 18},
	blade = {0, 7, 12, 15, 22}, relic = {0, 2, 3, 7, 14},
	coral = {0, 5, 9, 12, 19}, storm = {0, 2, 6, 7, 17},
	comet = {0, 7, 14, 19, 24}, monolith = {0, 6, 7, 12, 13},
	chrysalis = {0, 2, 7, 11, 16}, prism = {0, 2, 9, 16, 21},
	clockwork = {0, 7, 5, 12, 17}, choir = {0, 4, 7, 12, 19},
	eclipse = {0, 3, 8, 11, 17}, garden = {0, 3, 5, 7, 14},
	mask = {0, 2, 5, 11, 14}, swarm = {0, 2, 4, 9, 11},
	archive = {0, 5, 7, 14, 17}, forge = {0, 3, 7, 10, 15},
	altar = {0, 3, 8, 12, 19},
}

local initialized = false
local musicGroup
local effectGroup
local voices = {}
local voiceIndex = 0
local cueIndex = 0
local voiceRevision = 0
local voiceRevisions = {}
local currentTrack
local currentScene
local sceneGeneration = 0
local duckGeneration = 0
local musicTween
local musicVolume = 0.78
local muted = false
local reducedFx = false
local lastClick = -math.huge

local function init()
	if initialized then
		return
	end
	initialized = true
	musicGroup = Instance.new("SoundGroup")
	musicGroup.Name = "BananaMusic"
	musicGroup.Volume = musicVolume
	musicGroup.Parent = SoundService
	effectGroup = Instance.new("SoundGroup")
	effectGroup.Name = "BananaEffects"
	effectGroup.Parent = SoundService
end

local function assetId(value)
	if type(value) == "number" and value > 0 then
		return "rbxassetid://" .. string.format("%.0f", value)
	end
	if type(value) == "string" then
		local digits = string.match(value, "^rbxassetid://(%d+)$") or string.match(value, "^(%d+)$")
		if digits and tonumber(digits) > 0 then
			return "rbxassetid://" .. digits
		end
	end
	return nil
end

local function makeSound(name, group)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundGroup = group
	sound.Parent = SoundService
	return sound
end

local function pitch(note)
	return 2 ^ (note / 12)
end

local function oneShot(id, volume, speed, group, fallback)
	if muted then
		return
	end
	init()
	local index
	if fallback then
		cueIndex = cueIndex % 3 + 1
		index = 12 + cueIndex
	else
		voiceIndex = voiceIndex % 12 + 1
		index = voiceIndex
	end
	local voice = voices[index]
	if not voice then
		voice = makeSound("BananaVoice" .. index, effectGroup)
		voices[index] = voice
	end
	voiceRevision += 1
	local revision = voiceRevision
	voiceRevisions[index] = revision
	voice:Stop()
	voice.TimePosition = 0
	voice.SoundGroup = group or effectGroup
	voice.SoundId = id
	voice.Volume = volume
	voice.PlaybackSpeed = speed
	voice:Play()
	if fallback then
		task.delay(0.85, function()
			if voiceRevisions[index] == revision and not voice.IsLoaded then
				voice:Stop()
				fallback()
			end
		end)
	end
end

local function tweenVolume(instance, volume, seconds)
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Volume = volume})
	tween:Play()
	return tween
end

local function updateMusicVolume(volume, seconds)
	if musicTween then
		musicTween:Cancel()
	end
	musicTween = tweenVolume(musicGroup, volume, seconds)
end

local function fadeTrack(track)
	local fade = tweenVolume(track, 0, 0.48)
	fade.Completed:Once(function()
		track:Destroy()
	end)
	task.delay(1.35, function()
		if track.Parent then
			track:Destroy()
		end
	end)
end

local function proceduralTheme(scene, generation)
	local step = 0
	while sceneGeneration == generation do
		step += 1
		if not muted then
			local note = scene.notes[(step - 1) % #scene.notes + 1]
			local softened = step % 4 == 0 and 0.047 or 0.031
			oneShot(ping, softened, pitch(scene.root + note - 9), musicGroup)
			if step % 4 == 1 then
				oneShot(ping, 0.018, pitch(scene.root - 21), musicGroup)
			end
		end
		task.wait(scene.beat * (step % 4 == 2 and 1.5 or 1))
	end
end

local function startScene(key, published, scene)
	init()
	sceneGeneration += 1
	local generation = sceneGeneration
	currentScene = key
	if currentTrack then
		fadeTrack(currentTrack)
	end
	local track = makeSound("BananaAmbience", musicGroup)
	currentTrack = track
	track.Looped = true
	track.Volume = 0

	local function fallback()
		track.SoundId = scene.ambience
		track.PlaybackSpeed = scene.speed
		track:Play()
		tweenVolume(track, 0.027, 0.68)
		task.spawn(proceduralTheme, scene, generation)
	end

	if not published then
		fallback()
		return
	end
	track.SoundId = published
	track:Play()
	tweenVolume(track, 0.34, 0.64)
	task.delay(5.5, function()
		if generation == sceneGeneration and not track.IsLoaded then
			track:Stop()
			track.Volume = 0
			fallback()
		end
	end)
end

function Audio.update(state)
	local settings = state.settings or {}
	muted = settings.mute == true
	reducedFx = settings.reducedFx == true
	init()
	local zone = type(state.zone) == "string" and state.zone or "Grassland"
	local event = type(state.eventId) == "string" and state.eventId or nil
	if not scenes[zone] then
		zone = "Grassland"
	end
	local sceneKey = event and scenes[event] and event or zone
	if sceneKey ~= currentScene then
		local id = if sceneKey == event then assetId(ids.events[event]) else assetId(ids.biomes[zone])
		startScene(sceneKey, id, scenes[sceneKey])
	end
	local newVolume = if muted then 0 else math.clamp(tonumber(settings.musicVolume) or 0.78, 0, 1)
	if newVolume ~= musicVolume then
		musicVolume = newVolume
		updateMusicVolume(musicVolume, 0.18)
	end
	effectGroup.Volume = if muted then 0 else math.clamp(tonumber(settings.soundVolume) or 0.82, 0, 1)
end

function Audio.click()
	local now = os.clock()
	if now - lastClick < 0.065 or muted then
		return
	end
	lastClick = now
	local custom = assetId(ids.ui.click)
	if custom then
		oneShot(custom, 0.27, 1, nil, function()
			oneShot(switch, 0.19, 1.36)
		end)
	else
		oneShot(switch, 0.19, 1.36)
	end
end

local function builtInWindup()
	oneShot(switch, 0.18, 1.16)
	task.delay(0.075, function()
		oneShot(ping, 0.066, 0.68)
	end)
end

function Audio.windup()
	if muted then
		return
	end
	local custom = assetId(ids.ui.windup)
	if custom then
		oneShot(custom, 0.42, 1, nil, builtInWindup)
	else
		builtInWindup()
	end
end

local function builtInReveal(aura, rank, seed)
	local notes = notesByStyle[aura.style] or notesByStyle.orbit
	local count = math.min(#notes, if reducedFx then 3 else 2 + math.floor(rank / 2))
	local key = seed % 12 - 8
	local gap = 0.053 + 0.009 * rank
	local direction = if seed % 7 == 0 then -1 else 1
	local amount = 0.085 + rank * 0.006
	if rank >= 4 then
		local body = if aura.style == "coral" or aura.style == "toxic" then splash else impact
		oneShot(body, 0.12 + 0.011 * rank, 0.83 - 0.025 * rank)
	end
	for i = 1, count do
		local noteIndex = if direction > 0 then i else count - i + 1
		local speed = pitch(notes[noteIndex] + key + (seed % 11 - 5) * 0.027)
		task.delay((i - 1) * gap, function()
			oneShot(ping, amount / math.sqrt(i), speed)
		end)
	end
	if rank >= 8 and not reducedFx then
		task.delay(gap * count + 0.08, function()
			oneShot(ping, amount * 0.83, pitch(key - 12))
			oneShot(ping, amount * 0.67, pitch(key + notes[#notes] - 5))
		end)
	end
end

function Audio.roll(aura)
	if muted or type(aura) ~= "table" then
		return
	end
	init()
	local rank = math.clamp(tonumber(aura.rank) or 1, 1, 11)
	local seed = math.floor(tonumber(aura.seed) or 0)
	local custom = assetId(ids.auras[aura.id])
	if rank >= 5 then
		duckGeneration += 1
		local generation = duckGeneration
		updateMusicVolume(musicVolume * 0.48, 0.14)
		task.delay(0.62 + rank * 0.065, function()
			if generation == duckGeneration then
				updateMusicVolume(musicVolume, 0.52)
			end
		end)
	end
	if custom then
		oneShot(custom, if rank >= 5 then 0.49 else 0.37, 1, nil, function()
			builtInReveal(aura, rank, seed)
		end)
	else
		builtInReveal(aura, rank, seed)
	end
end

local function builtInMilestone()
	for index, note in ipairs({-5, 2, 7, 11, 14}) do
		task.delay((index - 1) * 0.107, function()
			oneShot(ping, 0.16 - index * 0.017, pitch(note))
		end)
	end
end

function Audio.milestone()
	if muted then
		return
	end
	local custom = assetId(ids.ui.milestone)
	if custom then
		oneShot(custom, 0.50, 1, nil, builtInMilestone)
	else
		builtInMilestone()
	end
end

return Audio

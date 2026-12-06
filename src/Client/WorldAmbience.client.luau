local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local tint = Color3.fromRGB
local V = Vector3.new
local sparkle = "rbxasset://textures/particles/sparkles_main.dds"
local mist = "rbxasset://textures/particles/smoke_main.dds"

local profiles = {
	Grassland = {time = 16.18, brightness = 2.36, sky = tint(215, 210, 233), decay = tint(139, 115, 151), filter = tint(255, 245, 219), ambient = tint(116, 111, 139), density = .34, haze = 1.72, weather = tint(255, 222, 135), rate = 2, wind = V(1.2, .55, .9)},
	Desert = {time = 15.10, brightness = 2.63, sky = tint(255, 218, 172), decay = tint(190, 139, 111), filter = tint(255, 231, 194), ambient = tint(159, 128, 102), density = .33, haze = 2.21, weather = tint(225, 177, 120), rate = 12, wind = V(9, .15, 2.1), mist = true},
	Snowfield = {time = 12.82, brightness = 2.61, sky = tint(214, 238, 255), decay = tint(139, 171, 205), filter = tint(220, 243, 255), ambient = tint(143, 170, 192), density = .44, haze = 2.30, weather = tint(232, 248, 255), rate = 26, wind = V(2, -3.2, 1.8)},
	Volcanic = {time = 18.42, brightness = 2.08, sky = tint(255, 156, 124), decay = tint(152, 72, 93), filter = tint(255, 215, 193), ambient = tint(147, 95, 94), density = .42, haze = 2.80, weather = tint(255, 143, 56), rate = 13, wind = V(2.1, 1.65, .91)},
	Ocean = {time = 14.90, brightness = 2.68, sky = tint(198, 241, 240), decay = tint(115, 164, 177), filter = tint(215, 255, 248), ambient = tint(125, 162, 175), density = .32, haze = 1.45, weather = tint(197, 249, 239), rate = 8, wind = V(4, .75, 3), mist = true},
	Forest = {time = 14.25, brightness = 2.34, sky = tint(225, 237, 176), decay = tint(130, 136, 89), filter = tint(240, 255, 202), ambient = tint(120, 150, 115), density = .39, haze = 2.25, weather = tint(240, 235, 153), rate = 11, wind = V(.6, .9, .8)},
	Corrupted = {time = 19.05, brightness = 1.87, sky = tint(179, 141, 210), decay = tint(99, 75, 126), filter = tint(246, 217, 253), ambient = tint(126, 99, 148), density = .48, haze = 2.72, weather = tint(178, 118, 222), rate = 15, wind = V(.8, .95, .45), mist = true},
	Celestial = {time = 16.78, brightness = 2.53, sky = tint(236, 214, 255), decay = tint(153, 122, 201), filter = tint(250, 228, 255), ambient = tint(167, 145, 190), density = .30, haze = 1.66, weather = tint(235, 207, 255), rate = 15, wind = V(1.6, .45, 1.2)},
	Void = {time = 23.0, brightness = 1.39, sky = tint(126, 103, 211), decay = tint(66, 47, 116), filter = tint(220, 208, 255), ambient = tint(96, 81, 153), density = .33, haze = 2.09, weather = tint(177, 152, 255), rate = 17, wind = V(-1.8, .95, 1.7)},
}

local eventTones = {
	BloodMoon = {time = 22.5, tint = tint(255, 166, 183), sky = tint(213, 100, 151), weather = tint(255, 100, 134), rate = 7, haze = .44},
	MeteorShower = {time = 19.04, tint = tint(255, 212, 177), sky = tint(205, 151, 179), weather = tint(255, 178, 84), rate = 9, haze = .22},
	SolarEclipse = {time = 19.40, tint = tint(255, 227, 184), sky = tint(166, 128, 153), weather = tint(255, 224, 136), rate = 3, haze = .24},
	VoidStorm = {time = 21.48, tint = tint(218, 179, 255), sky = tint(137, 78, 209), weather = tint(168, 118, 255), rate = 16, haze = .67},
	GoldenHour = {time = 16.97, tint = tint(255, 231, 172), sky = tint(255, 210, 150), weather = tint(255, 219, 123), rate = 10, haze = .12},
	AncientPortal = {time = 17.85, tint = tint(213, 255, 240), sky = tint(142, 217, 229), weather = tint(114, 243, 200), rate = 6, haze = .31},
}

local atmosphere = Lighting:WaitForChild("BananaAtmosphere", 20)
local correction = Lighting:WaitForChild("BananaZoneColor", 20)
local bloom = Lighting:WaitForChild("BananaBloom", 20)
local rays = Lighting:WaitForChild("BananaRays", 20)
if not atmosphere or not correction or not bloom or not rays then
	return
end

local weatherAnchor = Instance.new("Part")
weatherAnchor.Name = "Local biome weather"
weatherAnchor.Transparency = 1
weatherAnchor.Anchored = true
weatherAnchor.CanCollide = false
weatherAnchor.CanTouch = false
weatherAnchor.CanQuery = false
weatherAnchor.CastShadow = false
weatherAnchor.Size = V(41, 12, 41)
weatherAnchor.Parent = workspace

local weather = Instance.new("ParticleEmitter")
weather.Name = "Biome weather"
weather.Enabled = false
weather.Shape = Enum.ParticleEmitterShape.Box
weather.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
weather.LightEmission = .42
weather.Speed = NumberRange.new(.15, .64)
weather.Lifetime = NumberRange.new(3.8, 5.35)
weather.RotSpeed = NumberRange.new(-22, 22)
weather.Rotation = NumberRange.new(0, 180)
weather.SpreadAngle = Vector2.new(180, 180)
weather.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.27, .24), NumberSequenceKeypoint.new(.70, .5), NumberSequenceKeypoint.new(1, 1)})
weather.Parent = weatherAnchor

local tweens = {}
local ambientEmitters = setmetatable({}, {__mode = "k"})

local function interpolate(target, properties)
	if tweens[target] then
		tweens[target]:Cancel()
	end
	local tween = TweenService:Create(target, TweenInfo.new(.66, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), properties)
	tweens[target] = tween
	tween:Play()
end

local function updateWorldEmitter(descendant)
	if descendant:IsA("ParticleEmitter") and descendant.Name == "Ambient particles" then
		if ambientEmitters[descendant] == nil then
			ambientEmitters[descendant] = descendant.Enabled
		end
		descendant.Enabled = ambientEmitters[descendant] and player:GetAttribute("BananaReducedFX") ~= true
	end
end

local function update()
	local region = profiles[player:GetAttribute("BananaBiome")] or profiles.Grassland
	local event = eventTones[workspace:GetAttribute("BananaWorldEvent")]
	local reduced = player:GetAttribute("BananaReducedFX") == true
	local activeTime = event and event.time or region.time
	local weatherTone = event and event.weather or region.weather
	local sceneTone = event and region.filter:Lerp(event.tint, .55) or region.filter
	local skyTone = event and region.sky:Lerp(event.sky, .56) or region.sky
	local isMist = region.mist and not event
	interpolate(Lighting, {ClockTime = activeTime, Brightness = region.brightness, OutdoorAmbient = region.ambient})
	interpolate(atmosphere, {Color = skyTone, Density = region.density, Decay = region.decay, Haze = region.haze + (event and event.haze or 0)})
	interpolate(correction, {TintColor = sceneTone, Saturation = reduced and .04 or .10, Contrast = activeTime > 18.8 and .14 or .09})
	interpolate(bloom, {Intensity = reduced and .07 or .28})
	interpolate(rays, {Intensity = (reduced or activeTime > 18.8) and 0 or .06})
	weather.Color = ColorSequence.new(weatherTone)
	weather.Rate = reduced and 0 or region.rate + (event and event.rate or 0)
	weather.Texture = isMist and mist or sparkle
	weather.Acceleration = region.wind
	weather.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, .11), NumberSequenceKeypoint.new(.52, isMist and 2.55 or .27), NumberSequenceKeypoint.new(1, isMist and 4.5 or .07)})
	weather.LightEmission = isMist and .17 or .65
	weather.ZOffset = isMist and -1 or 0
	weather.Enabled = not reduced
	for emitter in pairs(ambientEmitters) do
		updateWorldEmitter(emitter)
	end
end

local world = workspace:FindFirstChild("Banana Archipelago")
if world then
	for _, descendant in ipairs(world:GetDescendants()) do
		updateWorldEmitter(descendant)
	end
	world.DescendantAdded:Connect(updateWorldEmitter)
end

player:GetAttributeChangedSignal("BananaBiome"):Connect(update)
player:GetAttributeChangedSignal("BananaReducedFX"):Connect(update)
workspace:GetAttributeChangedSignal("BananaWorldEvent"):Connect(update)
update()

while weatherAnchor.Parent do
	local character = player.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if body and weather.Enabled then
		weatherAnchor.Position = body.Position + V(0, 9, 0)
	end
	task.wait(.27)
end

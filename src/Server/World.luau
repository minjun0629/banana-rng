local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Terrain = workspace.Terrain

local World = {}
local V = Vector3.new
local Color = Color3.fromRGB
local Material = Enum.Material
local TAU = 2 * math.pi
local random = Random.new(230817)

local stone = Color(27, 30, 41)
local slate = Color(43, 48, 65)
local obsidian = Color(16, 18, 26)
local bronze = Color(151, 114, 65)
local gold = Color(247, 195, 91)
local ivory = Color(255, 229, 168)
local jade = Color(112, 234, 180)
local teal = Color(32, 86, 82)

World.zones = {
	{id = "Grassland", name = "Banana Island", subtitle = "THE SUN COURT", position = V(0, 12, 0), radius = 128, color = gold, base = Material.Grass, cliff = Material.Slate},
	{id = "Desert", name = "Saffron Dunes", subtitle = "DESERT", position = V(0, 15, -322), radius = 74, color = Color(255, 187, 105), base = Material.Sand, cliff = Material.Sandstone},
	{id = "Snowfield", name = "Frozen Banana Mountain", subtitle = "SNOWFIELD", position = V(231, 21, -232), radius = 78, color = Color(147, 223, 255), base = Material.Snow, cliff = Material.Glacier},
	{id = "Volcanic", name = "Banana Volcano", subtitle = "VOLCANIC", position = V(322, 12, 0), radius = 76, color = Color(255, 114, 61), base = Material.Basalt, cliff = Material.Rock},
	{id = "Ocean", name = "Peelwater Quay", subtitle = "OCEAN", position = V(232, 11, 232), radius = 79, color = Color(71, 227, 214), base = Material.Sand, cliff = Material.Limestone},
	{id = "Forest", name = "Golden Jungle", subtitle = "FOREST", position = V(0, 16, 322), radius = 80, color = Color(169, 235, 113), base = Material.LeafyGrass, cliff = Material.Ground},
	{id = "Corrupted", name = "Toxic Banana Swamp", subtitle = "CORRUPTED LAND", position = V(-232, 12, 232), radius = 78, color = Color(230, 115, 217), base = Material.Mud, cliff = Material.Basalt},
	{id = "Celestial", name = "Banana Kingdom", subtitle = "CELESTIAL REALM", position = V(-322, 28, 0), radius = 81, color = Color(214, 181, 255), base = Material.Salt, cliff = Material.Marble},
	{id = "Void", name = "Cosmic Banana Realm", subtitle = "VOID REALM", position = V(-232, 22, -232), radius = 77, color = Color(134, 114, 255), base = Material.Basalt, cliff = Material.Slate},
}

local zonesById = {}
for _, zone in ipairs(World.zones) do
	zonesById[zone.id] = zone
end

local eventSpecs = {
	BloodMoon = {name = "Blood Moon", zone = "Grassland", color = Color(255, 75, 106)},
	MeteorShower = {name = "Meteor Shower", zone = "Grassland", color = Color(255, 191, 110)},
	SolarEclipse = {name = "Solar Eclipse", zone = "Grassland", color = Color(253, 219, 109)},
	VoidStorm = {name = "Void Storm", zone = "Grassland", color = Color(166, 103, 252)},
	GoldenHour = {name = "Golden Hour", zone = "Grassland", color = Color(255, 216, 123)},
	AncientPortal = {name = "Ancient Portal", zone = "Grassland", color = Color(124, 232, 217)},
}

local root
local eventFolder
local eventCorrection
local atmosphere
local bossHealth
local bossFill
local bossModel
local bossAnchor
local activeEvent
local actionHandler
local interactionLocations = {}
local biomeModels = {}
local bossArena
local bossPoint
local bossEpoch = 0
local bossActive = false
local eventPoint

local function model(parent, name)
	local object = Instance.new("Model")
	object.Name = name
	object.Parent = parent
	return object
end

local function part(parent, name, frame, size, tint, material, solid, shape)
	local object = Instance.new("Part")
	object.Name = name
	object.Size = size
	object.CFrame = typeof(frame) == "CFrame" and frame or CFrame.new(frame)
	object.Color = tint
	object.Material = material or Material.Slate
	object.Anchored = true
	object.CanCollide = solid == true
	object.CanTouch = false
	object.CanQuery = solid == true
	object.CastShadow = object.Material ~= Material.Neon and (solid == true or (math.min(size.X, size.Y, size.Z) >= .32 and size.Magnitude >= 1.7))
	object.TopSurface = Enum.SurfaceType.Smooth
	object.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		object.Shape = shape
	end
	object.Parent = parent
	return object
end

local function cylinder(parent, name, point, height, diameter, tint, material, solid)
	return part(parent, name, CFrame.new(point) * CFrame.Angles(0, 0, math.pi / 2), V(height, diameter, diameter), tint, material, solid, Enum.PartType.Cylinder)
end

local function ball(parent, name, point, size, tint, material)
	return part(parent, name, point, size, tint, material, false, Enum.PartType.Ball)
end

local function orientation(a, b)
	local axis = (b - a).Unit
	local guide = math.abs(axis.Y) > .94 and V(0, 0, 1) or V(0, 1, 0)
	local side = guide:Cross(axis).Unit
	return CFrame.fromMatrix((a + b) * .5, axis, side, axis:Cross(side))
end

local function beam(parent, name, a, b, depth, width, tint, material, solid, round)
	return part(parent, name, orientation(a, b), V((b - a).Magnitude + .03, depth, width), tint, material, solid, round and Enum.PartType.Cylinder or nil)
end

local function radial(center, radius, theta, y)
	return center + V(math.cos(theta) * radius, y or 0, math.sin(theta) * radius)
end

local function band(parent, name, center, radius, depth, width, tint, material, count, rate, heightFn)
	local segments = count or 28
	local angle = rate or TAU
	for i = 0, segments - 1 do
		local a, b = angle * i / segments, angle * (i + 1) / segments
		beam(parent, name, radial(center, radius, a, heightFn and heightFn(a)), radial(center, radius, b, heightFn and heightFn(b)), depth, width, tint, material)
	end
end

local function pointLight(parent, tint, power, range)
	local light = Instance.new("PointLight")
	light.Color = tint
	light.Brightness = power
	light.Range = range
	light.Parent = parent
end

local function particles(parent, tint, count, scale, texture)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Ambient particles"
	emitter.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Rate = count
	emitter.Color = ColorSequence.new(tint)
	emitter.LightEmission = .8
	emitter.Speed = NumberRange.new(.4, 2.2)
	emitter.Lifetime = NumberRange.new(1.4, 3.2)
	emitter.SpreadAngle = Vector2.new(26, 26)
	emitter.Rotation = NumberRange.new(0, 180)
	emitter.RotSpeed = NumberRange.new(-20, 20)
	emitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, scale * .12), NumberSequenceKeypoint.new(.25, scale), NumberSequenceKeypoint.new(1, 0)})
	emitter.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, .25), NumberSequenceKeypoint.new(.7, .4), NumberSequenceKeypoint.new(1, 1)})
	emitter.Parent = parent
	return emitter
end

local function placard(adorn, title, subtitle, tint, offset, width, distance)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Place marker"
	gui.Adornee = adorn
	gui.Size = UDim2.fromOffset(width or 190, 40)
	gui.StudsOffsetWorldSpace = offset or V(0, 0, 0)
	gui.MaxDistance = distance or 63
	gui.LightInfluence = 0
	gui.Parent = adorn

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color(16, 20, 27)
	bg.BackgroundTransparency = .18
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local corners = Instance.new("UICorner")
	corners.CornerRadius = UDim.new(0, 6)
	corners.Parent = bg
	local border = Instance.new("UIStroke")
	border.Color = tint
	border.Transparency = .44
	border.Thickness = 1
	border.Parent = bg

	local small = Instance.new("TextLabel")
	small.Name = "Context"
	small.Position = UDim2.fromOffset(5, 3)
	small.Size = UDim2.new(1, -10, 0, 10)
	small.BackgroundTransparency = 1
	small.Font = Enum.Font.GothamBold
	small.TextSize = 8
	small.TextColor3 = tint
	small.Text = subtitle
	small.Parent = bg
	local big = Instance.new("TextLabel")
	big.Name = "Location"
	big.Position = UDim2.fromOffset(5, 14)
	big.Size = UDim2.new(1, -10, 0, 21)
	big.BackgroundTransparency = 1
	big.Font = Enum.Font.GothamBold
	big.TextSize = 13
	big.TextColor3 = Color(247, 247, 243)
	big.Text = title
	big.TextTruncate = Enum.TextTruncate.AtEnd
	big.Parent = bg
	return bg
end

local function interactionKey(action, arg)
	local id = type(arg) == "table" and arg.id or arg
	if type(action) ~= "string" or (id ~= nil and type(id) ~= "string") then
		return nil
	end
	return action .. "|" .. (id or "")
end

local function playerRoot(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

function World.near(player, action, arg)
	local avatarRoot = playerRoot(player)
	local key = interactionKey(action, arg)
	local locations = key and interactionLocations[key]
	if not avatarRoot or not locations then
		return false
	end
	for _, location in ipairs(locations) do
		if location.anchor:IsDescendantOf(workspace) and (avatarRoot.Position - location.anchor.Position).Magnitude <= location.distance + 4 then
			return true
		end
	end
	return false
end

local function prompt(anchor, action, arg, verb, title, distance, hold)
	local key = interactionKey(action, arg)
	interactionLocations[key] = interactionLocations[key] or {}
	table.insert(interactionLocations[key], {anchor = anchor, distance = distance})
	local object = Instance.new("ProximityPrompt")
	object.Name = action
	object.ActionText = verb
	object.ObjectText = title
	object.MaxActivationDistance = distance
	object.HoldDuration = hold or 0
	object.RequiresLineOfSight = false
	object.KeyboardKeyCode = Enum.KeyCode.E
	object.GamepadKeyCode = Enum.KeyCode.ButtonX
	object.Style = Enum.ProximityPromptStyle.Default
	object.Parent = anchor
	object.Triggered:Connect(function(player)
		local avatarRoot = playerRoot(player)
		if not avatarRoot or (avatarRoot.Position - anchor.Position).Magnitude > distance + 4 then
			return
		end
		actionHandler(player, action, arg)
	end)
	return object
end

local function diamond(parent, name, point, scale, tint, material, rotation)
	local rotationFrame = CFrame.new(point) * CFrame.Angles(math.rad(35), rotation or 0, math.rad(45))
	return part(parent, name, rotationFrame, V(scale, scale, scale), tint, material)
end

local function lantern(parent, point, height, tint)
	cylinder(parent, "Lantern foot", point + V(0, .23, 0), .46, 1.27, slate, Material.Slate)
	cylinder(parent, "Lantern stem", point + V(0, height * .5, 0), height, .28, bronze, Material.Metal)
	cylinder(parent, "Lantern casing", point + V(0, height, 0), .44, 1.07, obsidian, Material.Metal)
	local gem = diamond(parent, "Resonance crystal", point + V(0, height + .45, 0), .62, tint, Material.Neon)
	pointLight(gem, tint, .55, 13)
	cylinder(parent, "Lantern crown", point + V(0, height + 1, 0), .24, .95, bronze, Material.Metal)
end

local function columns(parent, center, radius, count, height, tint)
	for i = 0, count - 1 do
		local pos = radial(center, radius, i / count * TAU)
		cylinder(parent, "Column footing", pos + V(0, .4, 0), .8, 2.25, stone, Material.Slate)
		cylinder(parent, "Fluted pillar", pos + V(0, height * .5, 0), height, 1.4, tint, Material.Marble, true)
		cylinder(parent, "Capital trim", pos + V(0, height - .24, 0), .35, 1.78, bronze, Material.Metal)
		cylinder(parent, "Capital", pos + V(0, height, 0), .32, 2.02, stone, Material.Slate)
	end
end

local function path(parent, a, b, width, theme)
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local side = flat.Unit:Cross(V(0, 1, 0))
	local distance = flat.Magnitude
	local segments = math.ceil(distance / 8)
	for i = 1, segments do
		local mid = a:Lerp(b, (i - .5) / segments)
		local tone = theme:Lerp(slate, .49 + (i % 3) * .08)
		part(parent, "Walkway tile", CFrame.lookAt(mid, mid + flat), V(width, .33, distance / segments - .13), tone, Material.Slate, true)
		if i % 2 == 0 then
			for _, direction in ipairs({-1, 1}) do
				local marker = mid + side * direction * (width * .5 - .27) + V(0, .17, 0)
				part(parent, "Walkway inlay", CFrame.lookAt(marker, marker + flat), V(.14, .06, distance / segments * .65), theme, Material.Neon)
			end
		end
	end
end

local function island(parent, zone)
	local p, r = zone.position, zone.radius
	Terrain:FillCylinder(CFrame.new(p - V(0, 16, 0)), 24, r * .92, zone.cliff)
	Terrain:FillCylinder(CFrame.new(p - V(0, 4.85, 0)), 8.5, r * .87, zone.base)
	Terrain:FillCylinder(CFrame.new(p - V(0, 31, 0)), 17, r * .66, zone.cliff)
	Terrain:FillCylinder(CFrame.new(p - V(0, 44, 0)), 13, r * .38, zone.cliff)
	for i = 0, 14 do
		local angle = i / 15 * TAU + random:NextNumber(-.11, .11)
		local size = random:NextNumber(r * .13, r * .23)
		local rock = radial(p, r * random:NextNumber(.75, .92), angle, -size - .8)
		Terrain:FillBall(rock, size, zone.cliff)
		if i % 3 == 0 then
			local rim = radial(p, r * .79, angle, -.33)
			lantern(parent, rim, 3.6, zone.color)
		end
	end
end

local function fruitPoint(angle, radius, squash)
	return V(math.sin(angle) * radius, -math.cos(angle) * radius * squash, 0)
end

-- A single curved fruit has a tapered cross section, longitudinal ribs and a separate stem.
local function fruit(parent, frame, radius, tint, trim, thickness)
	local pivot = frame.Position
	local segments = 15
	local function pos(index)
		return frame:PointToWorldSpace(fruitPoint(-1.23 + 2.46 * index / segments, radius, .71))
	end
	for index = 1, segments do
		local u = (index - .5) / segments
		local diameter = radius * thickness * (.32 + .68 * math.sin(math.pi * u) ^ .57)
		local a, b = pos(index - 1), pos(index)
		local shift = (pivot - (a + b) * .5).Unit * diameter * .32
		beam(parent, "Curved fruit skin", a, b, diameter, diameter * .93, tint:Lerp(trim, .13 * (index % 3)), Material.SmoothPlastic, false, true)
		ball(parent, "Fruit cross section", b, V(diameter * .91, diameter * .91, diameter * .91), tint, Material.SmoothPlastic)
		beam(parent, "Longitudinal seam", a + shift, b + shift, diameter * .23, diameter * .23, trim, Material.SmoothPlastic, false, true)
	end
	local endPoint = pos(segments)
	local turn = (endPoint - pos(segments - 1)).Unit
	beam(parent, "Banana stem", endPoint, endPoint + turn * (radius * .22), radius * .10, radius * .10, bronze, Material.Wood, false, true)
	ball(parent, "Blossom end", pos(0), V(1, 1, 1) * (radius * .13), bronze, Material.Wood)
end

local function palm(parent, point, height, leaves, fruitCount)
	local tree = model(parent, "Banana palm")
	local bend = V(random:NextNumber(-2, 2), 0, random:NextNumber(-2, 2))
	local top = point + V(0, height, 0) + bend
	local last = point
	for i = 1, 5 do
		local t = i / 5
		local link = point + V(0, height * t, 0) + bend * t ^ 2
		local width = (1.10 - .62 * t) * (height / 9)
		beam(tree, "Palm trunk", last, link, width, width, Color(115, 85, 62):Lerp(Color(155, 127, 77), t), Material.Wood, false, true)
		cylinder(tree, "Growth ridge", link, .12, width * 1.12, Color(55, 52, 48), Material.Wood)
		last = link
	end
	local twist = random:NextNumber(0, TAU)
	for i = 0, 6 do
		local a = i / 7 * TAU + twist
		local dir = V(math.cos(a), 0, math.sin(a))
		local mid = top + dir * height * .28 + V(0, height * .105, 0)
		local tip = top + dir * height * .64 + V(0, -height * .13, 0)
		beam(tree, "Palm frond spine", top, mid, height * .055, height * .13, leaves, Material.Grass)
		beam(tree, "Palm frond blade", mid, tip, height * .037, height * .115, leaves:Lerp(gold, .16), Material.Grass)
		local aSide = dir:Cross(V(0, 1, 0))
		for j = 1, 3 do
			local at = mid:Lerp(tip, j / 4)
			local vein = height * (.15 - .02 * j)
			beam(tree, "Palm leaflet", at - dir * .28, at + aSide * vein - V(0, .28, 0), .10, height * .076, leaves:Lerp(teal, .24), Material.Grass)
			beam(tree, "Palm leaflet", at - dir * .28, at - aSide * vein - V(0, .28, 0), .10, height * .076, leaves:Lerp(gold, .13), Material.Grass)
		end
	end
	for i = 1, fruitCount or 3 do
		local a = i / 4 * TAU
		local hang = top + V(math.cos(a) * .72, -1.1, math.sin(a) * .72)
		beam(tree, "Banana cluster", hang, hang + V(math.cos(a) * .40, -.9, math.sin(a) * .40), height * .045, height * .045, gold, Material.SmoothPlastic, false, true)
	end
end

local function obelisk(parent, point, height, tint, geology, radius)
	local width = radius or height * .14
	local frame = CFrame.new(point) * CFrame.Angles(0, random:NextNumber(0, TAU), random:NextNumber(-.24, .24))
	part(parent, "Monolith foundation", frame * CFrame.new(0, height * .12, 0), V(width * 1.44, height * .24, width * 1.44), geology, Material.Slate)
	part(parent, "Faceted monolith", frame * CFrame.new(0, height * .50, 0), V(width, height * .79, width), geology:Lerp(tint, .22), Material.Rock)
	part(parent, "Vein light", frame * CFrame.new(width * .30, height * .59, -width * .507), V(width * .10, height * .52, .09), tint, Material.Neon)
	diamond(parent, "Floating mineral", frame:PointToWorldSpace(V(0, height, 0)), width * .56, tint, Material.Neon, random:NextNumber(0, TAU))
end

local function portal(parent, at, look, label, category, tint, action, arg, width)
	local gate = model(parent, label .. " gate")
	local cf = CFrame.lookAt(at, look)
	local radius = width or 5
	local middle = V(0, radius + 1, 0)
	local deck = cf.Position + V(0, .27, 0)
	cylinder(gate, "Portal plinth", deck, .52, radius * 2.58, obsidian, Material.Slate, true)
	cylinder(gate, "Portal inlaid seal", deck + V(0, .27, 0), .09, radius * 2.06, slate, Material.Marble)
	for _, x in ipairs({-radius, radius}) do
		part(gate, "Portal buttress", cf * CFrame.new(x, (radius + 1) * .5, 0), V(1.62, radius + 1, 1.55), stone, Material.Slate, true)
		part(gate, "Portal buttress cap", cf * CFrame.new(x, radius + 1, 0), V(1.94, .50, 1.92), bronze, Material.Metal)
		part(gate, "Portal grounding strips", cf * CFrame.new(x, (radius + 1) * .5, -.83), V(.17, radius * .70, .11), tint, Material.Neon)
	end
	local pieces = 13
	local function arc(t, r, z)
		return cf:PointToWorldSpace(middle + V(math.cos(t) * r, math.sin(t) * r, z))
	end
	for i = 0, pieces - 1 do
		local a, b = i / pieces * math.pi, (i + 1) / pieces * math.pi
		beam(gate, "Portal voussoir", arc(a, radius, 0), arc(b, radius, 0), 1.12, 1.43, stone:Lerp(slate, i % 2 * .44), Material.Slate)
		beam(gate, "Portal arch gilding", arc(a, radius + .37, -.69), arc(b, radius + .37, -.69), .17, .17, bronze, Material.Metal)
		beam(gate, "Portal threshold filament", arc(a, radius - .37, -.72), arc(b, radius - .37, -.72), .11, .11, tint, Material.Neon)
	end
	local keystone = diamond(gate, "Sigil", arc(math.pi / 2, radius, -.85), 1.04, tint, Material.Neon)
	pointLight(keystone, tint, .9, 14)
	local screen = part(gate, "Resonance aperture", cf * CFrame.new(0, radius * .79, .12), V(radius * 1.39, radius * 1.28, .12), tint, Material.ForceField)
	screen.Transparency = .78
	local anchor = part(gate, "Door focus", cf * CFrame.new(0, 1.55, -.73), V(.2, .2, .2), tint, Material.SmoothPlastic)
	anchor.Transparency = 1
	prompt(anchor, action, arg, action == "travel" and "Travel" or "Attune", label, 11, .23)
	placard(anchor, label, category, tint, V(0, radius + 1.5, 0), 177)
	return gate
end

local function kiosk(parent, center, focalPoint, info)
	local booth = model(parent, info.title)
	local cf = CFrame.lookAt(center, focalPoint)
	local tint = info.tint
	cylinder(booth, "Stone dais", center + V(0, .16, 0), .47, 14.4, slate, Material.Slate, true)
	cylinder(booth, "Inlaid brass dais", center + V(0, .43, 0), .10, 13.5, bronze, Material.Metal)
	cylinder(booth, "Dais floor", center + V(0, .49, 0), .10, 12.9, stone, Material.Marble)
	for _, x in ipairs({-4.8, 4.8}) do
		for _, z in ipairs({-2.8, 3.2}) do
			local base = cf:PointToWorldSpace(V(x, .53, z))
			cylinder(booth, "Granite footing", base + V(0, .45, 0), .9, 1.34, stone, Material.Slate)
			cylinder(booth, "Portico column", base + V(0, 3.7, 0), 6.8, .73, slate, Material.Marble, true)
			cylinder(booth, "Cast capital", base + V(0, 7, 0), .35, 1.27, bronze, Material.Metal)
		end
		for step = 1, 3 do
			local height = 6.8 + step * .24
			local a = cf:PointToWorldSpace(V(x * (1.07 - .07 * step), height, -3.6 + step * .24))
			local b = cf:PointToWorldSpace(V(x * (1.07 - .07 * step), height, 4.2 - step * .20))
			beam(booth, "Stepped canopy edge", a, b, .38, .45, tint:Lerp(stone, .58), Material.Slate)
		end
	end
	for section = -4, 4 do
		local y = 8.05 - math.abs(section) * .19
		part(booth, "Folded canopy panel", cf * CFrame.new(section * 1.24, y, .24) * CFrame.Angles(0, 0, math.rad(-14 * math.sign(section))), V(1.43, .30, 7.6), tint:Lerp(obsidian, .27 + (section % 2) * .13), Material.Slate)
	end
	part(booth, "Workbench plinth", cf * CFrame.new(0, 1.38, .54), V(6.3, 1.75, 2.65), obsidian, Material.Slate, true)
	part(booth, "Workbench brass line", cf * CFrame.new(0, 2.23, .54), V(6.7, .12, 2.8), bronze, Material.Metal)
	part(booth, "Workbench counter", cf * CFrame.new(0, 2.42, .54), V(6.9, .27, 3.03), slate, Material.Marble, true)
	for left = -2, 2 do
		local display = cf:PointToWorldSpace(V(left * .83, 2.68, .35 + math.abs(left) * .12))
		local size = .25 + .14 * (2 - math.abs(left))
		cylinder(booth, "Probe mount", display, .23, size * 1.9, bronze, Material.Metal)
		diamond(booth, info.art, display + V(0, size, 0), size, tint, left == 0 and Material.Neon or Material.Glass, left * .9)
	end
	for _, x in ipairs({-5.9, 5.9}) do
		lantern(booth, cf:PointToWorldSpace(V(x, 0, -3.2)), 2.36, tint)
	end
	local marker = part(booth, "Service interaction", cf * CFrame.new(0, 1.10, -2.15), V(.2, .2, .2), tint, Material.SmoothPlastic)
	marker.Transparency = 1
	placard(marker, info.title, info.category, tint, V(0, 7.15, 0), 152)
	prompt(marker, "open", info.tab, "Open", info.title, 10)
	if info.tab == "Museum" then
		local gallery = model(booth, "Private exhibition courtyard")
		local back = cf:PointToWorldSpace(V(0, 0, 11.6))
		cylinder(gallery, "Exhibition terrace", back + V(0, .20, 0), .4, 14.3, obsidian, Material.Slate, true)
		band(gallery, "Exhibition rail", back + V(0, .45, 0), 6.77, .08, .22, bronze, Material.Metal, 24)
		for i = 1, 8 do
			local at = radial(back, 5.15, (i - 1) / 8 * TAU)
			cylinder(gallery, "Specimen plinth", at + V(0, .78, 0), .78, 1.65, slate, Material.Marble)
			cylinder(gallery, "Specimen trim", at + V(0, 1.19, 0), .12, 1.57, gold, Material.Neon)
			local exhibit = part(gallery, "MuseumDisplay" .. i, at + V(0, 1.66, 0), V(.2, .2, .2), gold, Material.SmoothPlastic)
			exhibit.Transparency = 1
			exhibit:SetAttribute("Slot", i)
			CollectionService:AddTag(exhibit, "BananaMuseumDisplay")
		end
	end
end

local function cache(parent, at, tint)
	local chest = model(parent, "Buried cache")
	local frame = CFrame.new(at) * CFrame.Angles(0, random:NextNumber(0, TAU), .08)
	local trunk = part(chest, "Cache body", frame * CFrame.new(0, .58, 0), V(2.8, 1.1, 1.7), Color(83, 61, 46), Material.WoodPlanks, true)
	for i = -2, 2 do
		local y = 1.22 - math.abs(i) * .10
		part(chest, "Curved cache lid", frame * CFrame.new(0, y, i * .32), V(2.93, .30, .37), Color(118, 86, 53), Material.WoodPlanks)
	end
	for _, x in ipairs({-1.12, 1.12}) do
		part(chest, "Cache iron strap", frame * CFrame.new(x, .62, -.87), V(.19, 1.17, .15), bronze, Material.Metal)
	end
	local key = part(chest, "Cache keyhole", frame * CFrame.new(0, .91, -.89), V(.32, .34, .15), tint, Material.Neon)
	pointLight(key, tint, .5, 9)
	prompt(trunk, "interact", "Cache", "Unseal", "Buried cache", 7, .8)
end

local function returnGate(parent, zone)
	local home = zone.position + V(0, 0, 30)
	portal(parent, home, zone.position, "Banana Island", "RETURN GATE", gold, "travel", "Grassland", 4.25)
	path(parent, home + V(0, .16, -3), zone.position + V(0, .16, -11), 6.4, zone.color)
	local marker = part(parent, "Arrival marker", zone.position + V(0, 2, 16), V(.2, .2, .2), zone.color, Material.SmoothPlastic)
	marker.Transparency = 1
	placard(marker, zone.name, zone.subtitle, zone.color, V(0, 3, 0), 218, 58)
	for _, x in ipairs({-5.3, 5.3}) do
		lantern(parent, zone.position + V(x, 0, 19.5), 3, zone.color)
	end
end

local kioskSpecs = {
	{title = "Aura Laboratory", category = "INVENTORY & STUDY", tab = "Inventory", tint = Color(122, 218, 236), art = "Quartz prism"},
	{title = "Banana Archive", category = "COLLECTION BOOK", tab = "Collection", tint = gold, art = "Archive chip"},
	{title = "Wayfarer Board", category = "QUESTS & ACHIEVEMENTS", tab = "Quests", tint = jade, art = "Guild seal"},
	{title = "Peel & Phial", category = "POTION SHOP", tab = "Shop", tint = Color(225, 141, 181), art = "Potion bottle"},
	{title = "Gilded Foundry", category = "GEAR & ACCESSORIES", tab = "Gear", tint = Color(252, 174, 106), art = "Forged gear"},
	{title = "Saffron Exchange", category = "PLAYER TRADING", tab = "Trade", tint = Color(171, 196, 251), art = "Exchange token"},
	{title = "Hall of Records", category = "SERVER & GLOBAL RANKINGS", tab = "Rankings", tint = Color(183, 179, 245), art = "Ranking prism"},
	{title = "Banana Museum", category = "PERSONAL EXHIBITS", tab = "Museum", tint = ivory, art = "Display specimen"},
}

local function hub(parent, zone)
	local center = zone.position
	local architecture = model(parent, "The Sun Court")
	cylinder(architecture, "Sun Court paving", center + V(0, -.15, 0), .87, 109.5, stone, Material.Slate, true)
	cylinder(architecture, "Inner court marble", center + V(0, .30, 0), .16, 106.5, slate, Material.Marble)
	for _, radius in ipairs({23, 27.5, 50, 53.5}) do
		band(architecture, "Brass court inlay", center + V(0, .43, 0), radius, .11, .17, bronze, Material.Metal, 40)
	end
	for i = 0, 15 do
		local theta = i / 16 * TAU
		local a, b = radial(center, 27.7, theta, .44), radial(center, 49.85, theta, .44)
		beam(architecture, "Paving spine", a, b, .065, .19, bronze:Lerp(slate, .5), Material.Metal)
		diamond(architecture, "Court compass mark", a + (b - a) * .17, .48, gold, Material.Neon, theta)
	end
	for stair = 0, 4 do
		cylinder(architecture, "Observatory stairs", center + V(0, .44 + stair * .45, 0), .44, 34 - 2.2 * stair, stair % 2 == 0 and stone or slate, Material.Slate, true)
	end
	cylinder(architecture, "Observatory floor", center + V(0, 2.45, 0), .22, 24.8, slate, Material.Marble, true)
	cylinder(architecture, "Orrery footing", center + V(0, 2.78, 0), .55, 10.65, obsidian, Material.Slate, true)
	cylinder(architecture, "Orrery bronze collar", center + V(0, 3.12, 0), .15, 10.32, bronze, Material.Metal)
	cylinder(architecture, "Orrery pedestal", center + V(0, 4.13, 0), 2.0, 8.4, stone, Material.Marble, true)
	cylinder(architecture, "Orrery resonator", center + V(0, 5.24, 0), .31, 9.9, gold, Material.Neon)
	local statueFrame = CFrame.new(center + V(0, 18.45, 0)) * CFrame.Angles(.12, -.23, -.23)
	fruit(architecture, statueFrame, 13.0, gold, ivory, .37)
	local haloCenter = center + V(0, 11.5, 0)
	for ring = 1, 3 do
		band(architecture, "Armillary rail", haloCenter, 11.15 + ring * 1.27, .20, .34, ring == 2 and gold or bronze, ring == 2 and Material.Neon or Material.Metal, 33, TAU, function(theta)
			return math.sin(theta + ring * 1.92) * (2.5 - .34 * ring)
		end)
	end
	local glow = part(architecture, "Orrery light", haloCenter + V(0, .4, 0), V(.3, .3, .3), gold, Material.Neon)
	glow.Transparency = 1
	pointLight(glow, gold, 1.7, 27)
	particles(glow, gold, 8, .33)
	for i = 0, 7 do
		local theta = i / 8 * TAU
		local p = radial(center, 19.1, theta, .35)
		lantern(architecture, p, 4.63, gold)
	end

	local arrival = center + V(0, 1, 70)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Banana Island arrival"
	spawn.Size = V(10, .5, 10)
	spawn.CFrame = CFrame.lookAt(arrival, V(center.X, arrival.Y, center.Z))
	spawn.Transparency = 1
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanTouch = false
	spawn.CanQuery = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = parent
	path(parent, arrival - V(0, .82, 4), center + V(0, .18, 54), 9, gold)
	local sign = part(architecture, "Arrival sign", center + V(0, 4.6, 61), V(.2, .2, .2), gold, Material.SmoothPlastic)
	sign.Transparency = 1
	placard(sign, "Banana Island", "THE SUN COURT", gold, V(0, 2.4, 0), 228, 63)
	for i = 1, 8 do
		local theta = (i - .5) / 8 * TAU
		local point = radial(center, 37, theta, .40)
		kiosk(architecture, point, center + V(0, .4, 0), kioskSpecs[i])
	end
	local gateRing = model(parent, "The Passage Ring")
	for i = 2, #World.zones do
		local target = World.zones[i]
		local delta = (target.position - center)
		local direction = V(delta.X, 0, delta.Z).Unit
		local point = center + direction * 90
		portal(gateRing, point, center, target.name, target.subtitle, target.color, "travel", {id = target.id, source = "Gate"}, 5.0)
		path(gateRing, center + direction * 55 + V(0, .18, 0), center + direction * 85 + V(0, .18, 0), 6.2, target.color)
		local tangent = direction:Cross(V(0, 1, 0))
		for _, offset in ipairs({-1, 1}) do
			lantern(gateRing, point + tangent * (offset * 8) - direction * 3.7, 3.5, target.color)
		end
	end
	for i = 0, 11 do
		local a = i / 12 * TAU + .15
		local p = radial(center, 63 + (i % 3) * 5, a, 0)
		palm(parent, p, random:NextNumber(10, 14), Color(100, 154, 86), 3)
		for side = 1, 3 do
			local pos = p + V(random:NextNumber(-4.4, 4.4), .07, random:NextNumber(-4.4, 4.4))
			ball(parent, "Ground foliage", pos, V(3.8, .8, 3.4), Color(56, 102, 77), Material.Grass)
		end
	end

	local altarCenter = center + V(-29, 0, -64)
	local altar = model(parent, "Banana Altar")
	cylinder(altar, "Altar circle", altarCenter + V(0, .24, 0), .6, 18.2, obsidian, Material.Slate, true)
	band(altar, "Altar sigil rim", altarCenter + V(0, .57, 0), 7.8, .09, .17, gold, Material.Neon, 25)
	columns(altar, altarCenter, 7.2, 6, 3.4, stone)
	local podium = cylinder(altar, "Crafting altar", altarCenter + V(0, 1.3, 0), 2.61, 3.6, bronze, Material.Metal, true)
	local essence = diamond(altar, "Altar prism", altarCenter + V(0, 3.35, 0), 1.35, ivory, Material.Neon)
	pointLight(essence, gold, 1.1, 13)
	placard(podium, "Banana Altar", "CRAFT & EVOLVE", gold, V(0, 4.7, 0), 168)
	prompt(podium, "open", "Altar", "Open", "Banana Altar", 10)
	cache(parent, center + V(60, 0, 57), gold)
end

local function desert(parent, zone)
	local p, tint = zone.position, zone.color
	for i = 0, 12 do
		local a = .26 + i / 12 * 5.4
		local arc = radial(p, 45 + random:NextNumber(-10, 7), a, -4.8)
		Terrain:FillBall(arc, random:NextNumber(8.5, 14), Material.Sand)
	end
	local ruins = model(parent, "Saffron aqueduct")
	local archCenter = p + V(0, 0, -20)
	local archFrame = CFrame.new(archCenter)
	for idx = -2, 2 do
		local xx = idx * 9.8
		local h = 8.2 + math.abs(idx) * .5
		for wing = -1, 1, 2 do
			local base = archFrame:PointToWorldSpace(V(xx + wing * 3.65, 0, 0))
			for level = 0, 5 do
				local dim = 2.2 - .13 * level
				part(ruins, "Eroded sandstone pier", CFrame.new(base + V(0, (level + .5) * h / 6, .08 * math.sin(level))) * CFrame.Angles(0, .04 * level, 0), V(dim, h / 6 - .06, dim), tint:Lerp(Color(132, 92, 65), .36 + level * .044), Material.Sandstone, true)
			end
		end
		local function key(angle)
			return archCenter + V(xx + math.cos(angle) * 3.65, h + math.sin(angle) * 3.72, 0)
		end
		for j = 0, 10 do
			beam(ruins, "Sandstone arch block", key(j / 11 * math.pi), key((j + 1) / 11 * math.pi), 1.4, 1.7, tint:Lerp(bronze, .26 + .05 * (j % 3)), Material.Sandstone)
		end
		diamond(ruins, "Saffron lens", key(math.pi / 2) + V(0, 2.2, 0), .91, ivory, Material.Neon)
	end
	fruit(ruins, CFrame.new(p + V(-17, 4.5, -39)) * CFrame.Angles(0, -.33, .81), 5.5, tint, bronze, .41)
	for _ = 1, 7 do
		local at = p + V(random:NextNumber(-40, 40), 0, random:NextNumber(-47, -26))
		obelisk(parent, at, random:NextNumber(2.4, 6), tint, Color(128, 89, 58))
	end
	cache(parent, p + V(-27, 0, -25), tint)
end

local function snow(parent, zone)
	local p, tint = zone.position, zone.color
	for _, mound in ipairs({{0, -37, 26, 12}, {-23, -29, 15, 2}, {26, -36, 17, 4}, {4, -43, 16, 28}}) do
		Terrain:FillBall(p + V(mound[1], mound[4], mound[2]), mound[3], Material.Glacier)
		Terrain:FillBall(p + V(mound[1], mound[4] + mound[3] * .52, mound[2]), mound[3] * .62, Material.Snow)
	end
	local crystal = model(parent, "Frozen banana cascade")
	for i = 1, 19 do
		local x = (i - 10) * 1.36
		local foot = p + V(x, .1, -17 - math.abs(x) * .17)
		local tip = p + V(x * .46, 13.6 + (1 - math.abs(x) / 15) * 13, -28)
		beam(crystal, "Icefall shaft", foot, tip, .62 + i % 3 * .27, 1.2, tint:Lerp(Color(227, 247, 255), .24 + i % 5 * .10), Material.Ice)
	end
	fruit(crystal, CFrame.new(p + V(0, 22, -30)) * CFrame.Angles(.11, .1, -.4), 10.75, Color(176, 234, 250), Color(225, 251, 255), .4)
	for i = 0, 10 do
		local at = radial(p, 36 + i % 3 * 7, i / 11 * TAU)
		obelisk(crystal, at, 4 + i % 5 * 2.0, tint, Color(145, 193, 220))
	end
	local flurry = part(parent, "Blowing snow", p + V(0, 7, -5), V(13, .2, 10), tint, Material.SmoothPlastic)
	flurry.Transparency = 1
	local flakes = particles(flurry, Color(223, 246, 255), 20, .43)
	flakes.Shape = Enum.ParticleEmitterShape.Box
	flakes.Acceleration = V(-1.6, -1.6, 2.8)
	cache(parent, p + V(29, 0, -12), tint)
end

local function volcanic(parent, zone)
	local p, tint = zone.position, zone.color
	local belly = p + V(0, 0, -40)
	for i = 0, 7 do
		local height = i * 4.6
		local radius = 28 - i * 2.77
		Terrain:FillCylinder(CFrame.new(belly + V(0, height, 0)), 8, radius, i % 3 == 0 and Material.Basalt or Material.Rock)
	end
	Terrain:FillCylinder(CFrame.new(belly + V(0, 32.5, 0)), 6, 7, Material.Air)
	Terrain:FillCylinder(CFrame.new(belly + V(0, 30.9, 0)), 1.8, 6.2, Material.CrackedLava)
	local glows = model(parent, "Magma channels")
	local rim = cylinder(glows, "Caldera glow", belly + V(0, 32.04, 0), .21, 9.4, tint, Material.Neon)
	pointLight(rim, tint, 2, 30)
	local sparks = particles(rim, tint, 22, .6)
	sparks.Speed = NumberRange.new(5, 13)
	sparks.Acceleration = V(1.4, -4.7, 2.8)
	for stream = -1, 1 do
		local previous = belly + V(stream * 4.4, 33.12, 4)
		for i = 1, 12 do
			local t = i / 12
			local point = belly + V(stream * (4.3 + 13.1 * t) + math.sin(i * .84) * 1.5, 31.5 * (1 - t) ^ 1.18 + 1.47, 4 + 22.6 * t)
			beam(glows, "Lava ribbon", previous, point, .24, 1.9 + t, tint:Lerp(Color(246, 57, 18), t * .68), Material.Neon)
			previous = point
		end
	end
	for i = 1, 10 do
		local at = radial(p, 41 + i % 3 * 6.5, i / 10 * TAU)
		obelisk(parent, at, 4.5 + i % 4 * 2.7, tint, Color(41, 35, 41), 2.4)
	end
	fruit(parent, CFrame.new(p + V(0, 40, -39)) * CFrame.Angles(-.13, .36, -.52), 8, tint, gold, .40)
	cache(parent, p + V(-33, 0, -15), tint)
end

local function ocean(parent, zone)
	local p, tint = zone.position, zone.color
	local harbor = p + V(0, 0, -24)
	Terrain:FillCylinder(CFrame.new(harbor - V(0, 1.65, 0)), 6.3, 30.5, Material.Water)
	local pier = model(parent, "Peelwater timber quay")
	for i = 0, 20 do
		local at = harbor + V(0, .49, 35 - i * 2.65)
		local tone = Color(113, 86, 66):Lerp(Color(75, 65, 60), (i % 5) * .10)
		part(pier, "Weathered board", CFrame.new(at), V(9.5, .39, 2.53), tone, Material.WoodPlanks, true)
		if i % 3 == 0 then
			for _, x in ipairs({-4.36, 4.36}) do
				local side = at + V(x, 0, 0)
				beam(pier, "Pier pile", side - V(0, 5, 0), side + V(0, .89, 0), .82, .82, Color(63, 54, 51), Material.Wood, true, true)
				cylinder(pier, "Pier pile socket", side + V(0, .87, 0), .3, 1.12, bronze, Material.Metal)
				if i % 6 == 0 then
					lantern(pier, side + V(0, 1.01, 0), 2.6, tint)
				end
			end
		end
	end
	local lighthouse = model(parent, "Peelwater lighthouse")
	local tower = p + V(-43, 0, -26)
	for i = 0, 14 do
		local level = tower + V(0, i * 1.35 + .7, 0)
		local diameter = 9.6 - i * .29
		local tone = i % 4 < 2 and Color(213, 220, 196) or Color(49, 92, 97)
		cylinder(lighthouse, "Masonry course", level, 1.39, diameter, tone, Material.Limestone, true)
	end
	cylinder(lighthouse, "Lamp gallery", tower + V(0, 20.40, 0), .71, 7.2, stone, Material.Slate)
	band(lighthouse, "Lamp gallery rail", tower + V(0, 21.50, 0), 3.39, .14, .14, bronze, Material.Metal, 21)
	columns(lighthouse, tower + V(0, 20.70, 0), 2.45, 7, 3.2, Color(110, 143, 143))
	local beacon = ball(lighthouse, "Peelwater beacon", tower + V(0, 22.21, 0), V(3.3, 3.3, 3.3), tint, Material.Neon)
	pointLight(beacon, tint, 2.3, 40)
	for i = 1, 7 do
		cylinder(lighthouse, "Conical cap course", tower + V(0, 23.73 + i * .23, 0), .31, 6.5 - i * .82, slate, Material.Metal)
	end
	local fleet = model(parent, "Banana gondolas")
	for i, x in ipairs({-15, 14, 22}) do
		local frame = CFrame.new(harbor + V(x, 2.75, -i * 4 + 3)) * CFrame.Angles(.10, .38 * i, 0)
		fruit(fleet, frame, i == 3 and 3.29 or 5.15, tint:Lerp(gold, .56 + i * .08), bronze, .32)
		beam(fleet, "Gondola mast", frame.Position - V(0, 1.6, 0), frame.Position + V(0, 4.8, 0), .16, .16, bronze, Material.Wood, false, true)
		part(fleet, "Gondola sail", frame * CFrame.new(1.08, 2.52, 0) * CFrame.Angles(0, .25, -.12), V(2.0, 3.28, .10), Color(215, 233, 203), Material.Fabric)
	end
	for i = 0, 5 do
		local at = radial(p, 49.4, i / 6 * TAU + .37)
		palm(parent, at, 9 + i % 3 * 1.5, Color(104, 166, 119), 3)
	end
	cache(parent, p + V(35, 0, 14), tint)
end

local function jungle(parent, zone)
	local p, tint = zone.position, zone.color
	local canopy = model(parent, "Golden jungle canopy")
	for i = 0, 15 do
		local a = i / 16 * TAU + .15
		local point = radial(p, random:NextNumber(24, 56), a, 0)
		palm(canopy, point, random:NextNumber(13, 22), tint:Lerp(Color(47, 110, 80), random:NextNumber(.22, .67)), 4)
	end
	local falls = p + V(0, 0, -39)
	for i = -2, 2 do
		Terrain:FillBall(falls + V(i * 7, 5.4, 0), 13.5, Material.Rock)
		Terrain:FillBall(falls + V(i * 7, 14, -1.6), 9.1, Material.LeafyGrass)
	end
	local pool = falls + V(0, 0, 19)
	Terrain:FillCylinder(CFrame.new(pool - V(0, 1.25, 0)), 4, 12, Material.Water)
	for i = -5, 5 do
		local offset = i * 1.24
		local a = falls + V(offset, 16.3, 12.0)
		local b = pool + V(offset * 1.16, .55, -1.9)
		local flow = beam(canopy, "Jungle water ribbon", a, b, .13, 1.31, tint:Lerp(Color(70, 211, 202), .45 + .06 * (i % 3)), Material.Glass)
		flow.Transparency = .39 + .09 * (i % 3)
	end
	local splash = cylinder(canopy, "Waterfall mist bed", pool + V(0, .68, -1.85), .12, 8.6, Color(168, 229, 206), Material.Neon)
	splash.Transparency = .72
	particles(splash, Color(165, 249, 218), 12, 1.1, "rbxasset://textures/particles/smoke_main.dds").Transparency = NumberSequence.new(.75, 1)
	local shrine = p + V(33, 0, -7)
	for tier = 0, 4 do
		part(canopy, "Jungle temple stair", shrine + V(0, .5 + tier * .8, 0), V(14 - 2.1 * tier, .97, 14 - 2.1 * tier), Color(67, 78, 65):Lerp(tint, tier * .055), Material.Slate, true)
	end
	fruit(canopy, CFrame.new(shrine + V(0, 8.7, 0)) * CFrame.Angles(0, .50, -.31), 4.25, gold, ivory, .39)
	local templeMarker = part(canopy, "Temple canopy light", shrine + V(0, 5.4, .93), V(.2, .2, .2), gold, Material.Neon)
	pointLight(templeMarker, gold, 1.4, 15)
	cache(parent, p + V(-32, 0, -20), tint)
end

local function corruption(parent, zone)
	local p, tint = zone.position, zone.color
	local toxin = p + V(0, 0, -24)
	local bog = model(parent, "Toxic peel bog")
	for pond = 1, 7 do
		local at = radial(toxin, pond < 4 and 15 or 26, pond / 7 * TAU)
		local radius = 5.8 + 2.2 * (pond % 3)
		Terrain:FillCylinder(CFrame.new(at - V(0, 1.4, 0)), 3.8, radius, Material.Mud)
		local film = cylinder(bog, "Toxic surface film", at + V(0, .21, 0), .12, radius * 1.79, Color(97, 194, 111):Lerp(tint, (pond % 3) * .18), Material.Neon)
		film.Transparency = .34
		if pond % 2 == 0 then
			particles(film, tint, 5, 1.25, "rbxasset://textures/particles/smoke_main.dds").Transparency = NumberSequence.new(.62, 1)
		end
	end
	for col = -2, 2 do
		for row = 0, 9 do
			if row > 3 or col % 2 == 0 then
				local at = p + V(col * 7.4 + math.sin(row * 1.6) * .55, .35, 3.75 - row * 4.55)
				part(bog, "Raised cypress boardwalk", CFrame.new(at) * CFrame.Angles(0, .16 * math.sin(col + row), 0), V(6.9, .45, 3.6), Color(70, 54, 63):Lerp(slate, (col + row) % 3 * .18), Material.WoodPlanks, true)
			end
		end
	end
	for i = 0, 9 do
		local at = radial(p, 43 + i % 2 * 8, i / 10 * TAU)
		obelisk(bog, at, 6.5 + i % 4 * 1.7, tint, Color(65, 46, 72))
	end
	for index = 0, 5 do
		local a = index / 6 * TAU
		local foot = radial(toxin, 7, a, 0)
		local upper = radial(toxin, 9.1, a + .36, 7.2 + index % 2 * 2)
		beam(bog, "Blighted root", foot, upper, 1.38, 1.1, Color(68, 37, 77), Material.Wood, false, true)
		ball(bog, "Spore bulb", upper, V(2.8, 2.3, 2.8), tint:Lerp(Color(85, 174, 102), .25 + index % 2 * .25), Material.Glass)
	end
	fruit(bog, CFrame.new(toxin + V(0, 12.8, 0)) * CFrame.Angles(.29, .16, -.46), 8.1, Color(116, 185, 97), tint, .41)
	cache(parent, p + V(33, 0, -13), tint)
end

local function celestial(parent, zone)
	local p, tint = zone.position, zone.color
	local palace = model(parent, "Skyward Banana Kingdom")
	local hall = p + V(0, 0, -26)
	for tier = 0, 5 do
		cylinder(palace, "Palace apron", hall + V(0, .29 + tier * .52, 0), .53, 47.1 - tier * 3.40, Color(199, 201, 225):Lerp(tint, tier * .052), Material.Marble, true)
	end
	local y = 3.06
	columns(palace, hall + V(0, y, 0), 14.03, 12, 12.68, Color(221, 221, 239))
	cylinder(palace, "Palace entablature", hall + V(0, 15.94, 0), .71, 31.6, Color(160, 146, 202), Material.Marble)
	band(palace, "Palace ornament", hall + V(0, 16.3, 0), 15.63, .15, .24, gold, Material.Neon, 36)
	for tier = 0, 11 do
		local radius = math.cos((tier / 12) * math.pi / 2) * 15.3
		local elevation = 16.55 + tier * .74
		cylinder(palace, "Stone vault row", hall + V(0, elevation, 0), .77, radius * 2, tint:Lerp(Color(102, 94, 174), .35 + tier % 3 * .08), Material.Marble)
	end
	local crownY = 26.15
	for point = 0, 6 do
		local theta = point / 7 * TAU
		local base = radial(hall, 3.4, theta, crownY)
		local tip = radial(hall, 3.92, theta, crownY + 3.73 + point % 2)
		beam(palace, "Crown prong", base, tip, .51, .46, gold, Material.Metal)
		diamond(palace, "Royal crown gem", tip, .78, point % 2 == 0 and gold or tint, Material.Neon)
	end
	band(palace, "Crown band", hall + V(0, crownY, 0), 3.58, .45, .43, bronze, Material.Metal, 21)
	fruit(palace, CFrame.new(hall + V(0, 13.2, 0)) * CFrame.Angles(0, .25, -.22), 8.65, gold, ivory, .37)
	for i = 0, 6 do
		local a = i / 7 * TAU
		local at = radial(p, 67 + i % 2 * 5, a, 7.5 + i % 3 * 6.3)
		cylinder(palace, "Floating alabaster dais", at, 3.65, 7.5, Color(160, 167, 201), Material.Marble, true)
		cylinder(palace, "Floating dais halo", at + V(0, 1.94, 0), .19, 7.4, tint, Material.Neon)
		diamond(palace, "Floating beacon", at + V(0, 4.22, 0), 1.54, ivory, Material.Neon)
	end
	cache(parent, p + V(32, 0, -22), tint)
end

local function cosmic(parent, zone)
	local p, tint = zone.position, zone.color
	local observatory = model(parent, "Cosmic resonance observatory")
	local focus = p + V(0, 1.2, -17)
	cylinder(observatory, "Obsidian observation mound", focus, 2.3, 29.5, obsidian, Material.Basalt, true)
	cylinder(observatory, "Observation platform", focus + V(0, 1.24, 0), .42, 26.45, Color(67, 52, 115), Material.Slate, true)
	for i = 1, 3 do
		local radius = 12.3 + i * 2.05
		band(observatory, "Cosmic resonance orbit", focus + V(0, 13.5 + i * 1.22, 0), radius, .18, .34, tint:Lerp(Color(183, 128, 247), i * .18), Material.Neon, 42, TAU, function(a)
			return math.sin(a + i * 1.43) * (2.4 + i * 2.68)
		end)
	end
	fruit(observatory, CFrame.new(focus + V(0, 22.3, 0)) * CFrame.Angles(-.17, .39, -.42), 12.0, Color(111, 91, 190), Color(218, 164, 255), .45)
	local glow = ball(observatory, "Singularity", focus + V(0, 14, 0), V(3.6, 3.6, 3.6), tint, Material.Neon)
	pointLight(glow, tint, 2.35, 35)
	particles(glow, tint, 20, .48)
	for i = 0, 14 do
		local angle = i / 15 * TAU
		local at = radial(focus, 28 + random:NextNumber(-5, 16), angle, 3 + i % 5 * 4.7)
		diamond(observatory, "Suspended gravity shard", at, 1.43 + i % 4 * 1.17, tint:Lerp(Color(30, 19, 60), i % 5 * .14), i % 3 == 0 and Material.Neon or Material.Slate, angle)
	end
	for i = 0, 9 do
		local at = radial(p, 49 + i % 3 * 4, i / 10 * TAU, 0)
		obelisk(observatory, at, 5 + i % 4 * 2.0, tint, Color(63, 56, 90))
	end
	cache(parent, p + V(-32, 0, -28), tint)
end

local biomeBuilders = {Grassland = hub, Desert = desert, Snowfield = snow, Volcanic = volcanic, Ocean = ocean, Forest = jungle, Corrupted = corruption, Celestial = celestial, Void = cosmic}

local function bossArt(parent, p)
	bossPoint = p
	bossArena = model(parent, "The Crown Arena")
	for tier = 0, 2 do
		cylinder(bossArena, "Arena stone rings", p + V(0, .14 + tier * .23, 0), .24, 38 - tier * 2.4, tier % 2 == 0 and stone or slate, Material.Slate, true)
	end
	band(bossArena, "Sealed arena ring", p + V(0, .77, 0), 16.14, .08, .20, bronze, Material.Metal, 32)
	for i = 1, 7 do
		local theta = i / 8 * TAU
		lantern(bossArena, radial(p, 18.6, theta), 3.3, Color(232, 132, 76))
	end
	local slab = part(bossArena, "Crown monument", p + V(0, 1.3, -15.9), V(4.2, 2.1, 1.4), slate, Material.Marble, true)
	placard(slab, "The Crown Arena", "SERVER BOSS", gold, V(0, 2.6, 0), 183)

	bossModel = model(bossArena, "The Gilded Regent")
	local coreFrame = CFrame.new(p + V(0, 15.35, -1.5)) * CFrame.Angles(.12, .06, math.pi / 2.7)
	fruit(bossModel, coreFrame, 10.15, Color(232, 167, 71), Color(137, 74, 48), .51)
	local crownCenter = p + V(0, 20.2, -1.6)
	band(bossModel, "Regent crown rim", crownCenter, 4.2, .42, .52, gold, Material.Metal, 24)
	for i = 0, 6 do
		local theta = i / 7 * TAU
		local foot = radial(crownCenter, 4.25, theta)
		local tip = radial(crownCenter, 4.95, theta, 3.23 + i % 2 * .73)
		beam(bossModel, "Regent crown prong", foot, tip, .58, .73, bronze, Material.Metal)
		diamond(bossModel, "Crown fire jewel", tip, .88, i % 2 == 1 and gold or Color(255, 128, 70), Material.Neon)
	end
	local bodyCenter = p + V(0, 12.7, .55)
	local mask = part(bossModel, "Armored mask", CFrame.new(bodyCenter) * CFrame.Angles(-.15, 0, -.17), V(4.32, 2.57, .8), obsidian, Material.Metal)
	for _, side in ipairs({-1, 1}) do
		local eye = part(bossModel, "Threat eye", mask.CFrame * CFrame.new(side * 1.07, .05, .46) * CFrame.Angles(0, 0, .25 * side), V(1.24, .22, .15), Color(255, 98, 49), Material.Neon)
		pointLight(eye, Color(255, 107, 55), .35, 11)
		local shoulder = p + V(side * 4.35, 10.18, -1.92)
		local elbow = p + V(side * 8.8, 8.4, .36)
		local palmPoint = p + V(side * 9.75, 4.25, 2.6)
		beam(bossModel, "Regent upper arm", shoulder, elbow, 2.55, 2.55, bronze, Material.Metal, false, true)
		beam(bossModel, "Regent lower arm", elbow, palmPoint, 1.94, 2.32, Color(107, 68, 55), Material.Metal, false, true)
		ball(bossModel, "Regent joint", elbow, V(3.1, 3.1, 3.1), gold, Material.Metal)
		for claw = 0, 3 do
			local rootAt = palmPoint + V(0, 0, (claw - 1.5) * .6)
			local knuckle = rootAt + V(side * .63, -1.25, .13)
			local tip = knuckle + V(-side * .64, -.67, .14)
			beam(bossModel, "Regent claw joint", rootAt, knuckle, .46, .49, slate, Material.Metal)
			beam(bossModel, "Regent claw blade", knuckle, tip, .29, .39, gold, Material.Metal)
		end
		for i = 1, 4 do
			local a = shoulder + V(side * .4, i * .48, -1.23)
			local b = shoulder + V(side * (3.4 + i), 1.9 + i * .8, -2.5)
			beam(bossModel, "Regent peel spines", a, b, .22, .57, gold:Lerp(bronze, i * .12), Material.Metal)
		end
	end
	local cloudCenter = p + V(0, 2.2, -.8)
	band(bossModel, "Regent shackles", cloudCenter, 8.8, .24, .57, Color(255, 108, 52), Material.Neon, 31, TAU, function(a)
		return math.sin(a * 3) * .56
	end)
	local glow = ball(bossModel, "Regent aura", cloudCenter, V(.4, .4, .4), gold, Material.Neon)
	glow.Transparency = 1
	pointLight(glow, Color(255, 118, 60), 2.45, 43)
	particles(glow, Color(255, 161, 74), 21, .51)
	bossAnchor = part(bossModel, "Strike position", p + V(0, 2.35, 9.80), V(.2, .2, .2), gold, Material.SmoothPlastic)
	bossAnchor.Transparency = 1
	prompt(bossAnchor, "boss", nil, "Strike", "The Gilded Regent", 13.5, .22)
	local panel = placard(bossAnchor, "The Gilded Regent", "RAID BOSS", Color(255, 125, 69), V(0, 20.2, 0), 218, 85)
	bossHealth = panel:FindFirstChild("Location")
	local frame = Instance.new("Frame")
	frame.Name = "Health track"
	frame.AnchorPoint = Vector2.new(.5, 1)
	frame.Position = UDim2.new(.5, 0, 1, -2)
	frame.Size = UDim2.new(.88, 0, 0, 3)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color(69, 53, 54)
	frame.Parent = panel
	bossFill = Instance.new("Frame")
	bossFill.Size = UDim2.fromScale(1, 1)
	bossFill.BackgroundColor3 = Color(255, 125, 69)
	bossFill.BorderSizePixel = 0
	bossFill.Parent = frame
	bossModel.Parent = nil
end

local function bossCounter(epoch)
	local targetRadius = 7.8
	while bossActive and bossEpoch == epoch do
		task.wait(5.7)
		if not bossActive or bossEpoch ~= epoch then
			break
		end
		local candidates = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local avatarRoot = playerRoot(player)
			if avatarRoot and (avatarRoot.Position - bossPoint).Magnitude < 26 then
				table.insert(candidates, avatarRoot.Position)
			end
		end
		if #candidates > 0 then
			local target = candidates[random:NextInteger(1, #candidates)]
			local location = V(target.X, bossPoint.Y + .80, target.Z)
			local hazard = cylinder(bossArena, "Regent strike telegraph", location, .12, targetRadius * 2, Color(255, 80, 48), Material.Neon)
			hazard.Transparency = .70
			TweenService:Create(hazard, TweenInfo.new(1.15), {Transparency = .26}):Play()
			task.wait(1.17)
			if bossActive and bossEpoch == epoch then
				local burst = particles(hazard, Color(255, 135, 64), 0, 1.12)
				burst.Speed = NumberRange.new(8, 17)
				burst:Emit(24)
				for _, player in ipairs(Players:GetPlayers()) do
					local avatarRoot = playerRoot(player)
					local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
					if avatarRoot and humanoid then
						local diff = avatarRoot.Position - location
						if math.abs(diff.Y) < 7 and V(diff.X, 0, diff.Z).Magnitude < targetRadius then
							humanoid:TakeDamage(19)
						end
					end
				end
			end
			hazard.Transparency = 1
			task.delay(3, function()
				hazard:Destroy()
			end)
		end
	end
end

function World.boss(hp, maxHp)
	if not bossModel then
		return
	end
	local activate = hp > 0 and maxHp > 0
	if activate ~= bossActive then
		bossActive = activate
		bossEpoch += 1
		bossModel.Parent = activate and bossArena or nil
		if activate then
			task.spawn(bossCounter, bossEpoch)
		end
	end
	if activate then
		bossHealth.Text = string.format("The Gilded Regent  ·  %d/%d", hp, maxHp)
		bossFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
	end
end

local function worldEventStage(parent, position)
	local site = model(parent, "Convergence Terrace")
	cylinder(site, "Convergence paved stage", position + V(0, .24, 0), .60, 27.4, slate, Material.Slate, true)
	cylinder(site, "Convergence slate seal", position + V(0, .56, 0), .09, 23.55, obsidian, Material.Marble)
	for _, radius in ipairs({8.7, 11.20}) do
		band(site, "Convergence etched ring", position + V(0, .62, 0), radius, .11, .18, bronze, Material.Metal, 22)
	end
	for i = 0, 4 do
		local at = radial(position, 12.24, i / 5 * TAU + .19)
		lantern(site, at, 3.05, gold)
	end
	local marker = part(site, "Convergence sign", position + V(0, 1.12, 13.2), V(.21, .21, .21), gold, Material.SmoothPlastic)
	marker.Transparency = 1
	placard(marker, "Convergence Terrace", "WORLD EVENTS", gold, V(0, 3.1, 0), 181)
end

local function eventOrb(folder, eventId, info)
	local pedestal = cylinder(folder, "Event altar", eventPoint + V(0, 1.0, 0), .91, 6.35, obsidian, Material.Slate, true)
	cylinder(folder, "Event seal", eventPoint + V(0, 1.5, 0), .19, 5.95, info.color, Material.Neon)
	local focus = diamond(folder, "Event focus", eventPoint + V(0, 3.51, 0), 1.48, info.color, Material.Neon)
	pointLight(focus, info.color, 2.3, 24)
	particles(focus, info.color, 11, .68)
	prompt(pedestal, "interact", eventId, "Attune", info.name, 11.5, .65)
	placard(pedestal, info.name, "ACTIVE EVENT", info.color, V(0, 5.4, 0), 155)
	return focus
end

local eventBuilders = {}

function eventBuilders.MeteorShower(folder, info)
	for index = 0, 4 do
		local target = radial(eventPoint, index == 0 and 0 or 8.2, index / 4 * TAU, 1.04)
		local shard = part(folder, "Fallen meteor", CFrame.new(target + V(21, 74, -18)) * CFrame.Angles(.37, index, -.52), V(1.75, 2.0, 1.87), Color(95, 60, 56), Material.Basalt)
		local flame = particles(shard, info.color, 19, .65)
		pointLight(shard, info.color, 1.1, 13)
		local action = prompt(shard, "interact", "MeteorShower", "Collect", "Meteor fragment", 9.7, .36)
		action.Enabled = false
		task.delay(index * .21, function()
			if not shard.Parent then
				return
			end
			local descend = TweenService:Create(shard, TweenInfo.new(.64, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {CFrame = CFrame.new(target) * CFrame.Angles(.37, index, -.52)})
			descend:Play()
			descend.Completed:Wait()
			if shard.Parent then
				flame:Emit(24)
				flame.Rate = 4
				action.Enabled = true
			end
		end)
	end
end

function eventBuilders.VoidStorm(folder, info)
	local anchor = eventOrb(folder, "VoidStorm", info)
	portal(folder, eventPoint + V(0, .62, -8.25), eventPoint + V(0, .62, 5.8), "Void Rift", "TEMPORARY PASSAGE", info.color, "travel", {id = "Void", source = "VoidStorm"}, 4.7)
	for bandIndex = 1, 3 do
		local radius = 4.8 + bandIndex * 1.82
		band(folder, "Gravity shear", anchor.Position + V(0, 1.7, 0), radius, .12, .38, info.color:Lerp(Color(76, 44, 145), bandIndex * .19), Material.Neon, 21, TAU, function(a)
			return math.sin(a * 2 + bandIndex) * (2 + bandIndex)
		end)
	end
end

function eventBuilders.BloodMoon(folder, info)
	local anchor = eventOrb(folder, "BloodMoon", info)
	local moon = ball(folder, "Sanguine moon", anchor.Position + V(18, 31, -53), V(15, 15, 15), info.color, Material.Neon)
	pointLight(moon, info.color, 1.62, 40)
	for i = 0, 5 do
		local a = i / 6 * TAU
		local mark = radial(moon.Position + V(0, 0, 6.4), 2.5, a)
		ball(folder, "Moon maria", mark, V(1.74 + i % 2 * .7, 1.45, .42), Color(199, 52, 91), Material.SmoothPlastic)
	end
end

function eventBuilders.SolarEclipse(folder, info)
	local anchor = eventOrb(folder, "SolarEclipse", info)
	local sunPos = anchor.Position + V(-12, 31, -50)
	ball(folder, "Sun occlusion light", sunPos, V(16.7, 16.7, 16.7), info.color, Material.Neon)
	ball(folder, "Eclipse umbra", sunPos + V(0, .15, 2.7), V(15.9, 15.9, 15.9), Color(34, 24, 39), Material.SmoothPlastic)
end

function eventBuilders.GoldenHour(folder, info)
	local anchor = eventOrb(folder, "GoldenHour", info)
	for i = 0, 8 do
		local a = i / 9 * TAU
		local at = radial(anchor.Position, 8.8, a, 2.5 + i % 3)
		diamond(folder, "Amber chronolith", at, .84 + i % 3 * .24, info.color, Material.Neon, a)
	end
	band(folder, "Hour ring", anchor.Position + V(0, 6, 0), 8.87, .17, .30, info.color, Material.Neon, 24)
end

function eventBuilders.AncientPortal(folder, info)
	portal(folder, eventPoint + V(0, .62, -2.2), eventPoint + V(0, .62, 7.8), "Ancient Portal", "TEMPORARY PASSAGE", info.color, "travel", {id = "Celestial", source = "AncientPortal"}, 6.6)
	local plinth = cylinder(folder, "Passage seal", eventPoint + V(-7.4, .93, 4.0), .72, 3.2, obsidian, Material.Slate, true)
	local sigil = diamond(folder, "Passage attunement", plinth.Position + V(0, 1.16, 0), .85, info.color, Material.Neon)
	particles(sigil, info.color, 8, .48)
	prompt(plinth, "interact", "AncientPortal", "Attune", info.name, 8.5, .45)
end

function World.event(eventId)
	if not root or activeEvent == eventId then
		return
	end
	activeEvent = eventId
	if eventFolder then
		eventFolder:Destroy()
		eventFolder = nil
	end
	for key, locations in pairs(interactionLocations) do
		for i = #locations, 1, -1 do
			local location = locations[i]
			if not location.anchor:IsDescendantOf(workspace) and not (bossModel and location.anchor:IsDescendantOf(bossModel)) then
				table.remove(locations, i)
			end
		end
		if #locations == 0 then
			interactionLocations[key] = nil
		end
	end
	local active = eventId and eventSpecs[eventId]
	workspace:SetAttribute("BananaWorldEvent", active and eventId or nil)
	if active then
		eventFolder = model(root, active.name)
		eventBuilders[eventId](eventFolder, active)
	end
end

local function createAtmosphere()
	Lighting.ClockTime = 16.18
	Lighting.Brightness = 2.36
	Lighting.ExposureCompensation = .03
	Lighting.Ambient = Color(86, 87, 114)
	Lighting.OutdoorAmbient = Color(116, 111, 139)
	Lighting.EnvironmentDiffuseScale = .45
	Lighting.EnvironmentSpecularScale = .81
	Lighting.GlobalShadows = true
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "BananaAtmosphere"
	atmosphere.Density = .34
	atmosphere.Offset = .11
	atmosphere.Color = Color(215, 210, 233)
	atmosphere.Decay = Color(139, 115, 151)
	atmosphere.Glare = .19
	atmosphere.Haze = 1.72
	atmosphere.Parent = Lighting
	eventCorrection = Instance.new("ColorCorrectionEffect")
	eventCorrection.Name = "BananaZoneColor"
	eventCorrection.Brightness = .035
	eventCorrection.Contrast = .09
	eventCorrection.Saturation = .10
	eventCorrection.TintColor = Color(255, 245, 219)
	eventCorrection.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "BananaBloom"
	bloom.Intensity = .27
	bloom.Size = 21
	bloom.Threshold = 1.38
	bloom.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Name = "BananaRays"
	rays.Intensity = .053
	rays.Spread = .85
	rays.Parent = Lighting
	local clouds = Instance.new("Clouds")
	clouds.Name = "Floating archipelago clouds"
	clouds.Cover = .41
	clouds.Density = .41
	clouds.Color = Color(224, 217, 241)
	clouds.Parent = Terrain
	Terrain.WaterColor = Color(34, 112, 122)
	Terrain.WaterTransparency = .32
	Terrain.WaterWaveSize = .105
	Terrain.WaterWaveSpeed = 9.7
	Terrain.WaterReflectance = .23
	Terrain:SetMaterialColor(Material.Grass, Color(81, 117, 81))
	Terrain:SetMaterialColor(Material.LeafyGrass, Color(98, 127, 72))
	Terrain:SetMaterialColor(Material.Slate, Color(68, 68, 86))
	Terrain:SetMaterialColor(Material.Rock, Color(75, 72, 89))
	Terrain:SetMaterialColor(Material.Sand, Color(205, 164, 113))
	Terrain:SetMaterialColor(Material.Mud, Color(61, 54, 66))
end

local function build(zone)
	local parent = model(root, zone.name)
	parent:SetAttribute("Biome", zone.id)
	island(parent, zone)
	biomeBuilders[zone.id](parent, zone)
	if zone.id ~= "Grassland" then
		returnGate(parent, zone)
	end
	biomeModels[zone.id] = parent
end

function World.zone(player)
	local main = playerRoot(player)
	if main then
		local position = main.Position
		for _, zone in ipairs(World.zones) do
			local diff = position - zone.position
			if math.abs(diff.Y) < 73 and (diff.X * diff.X + diff.Z * diff.Z) <= (zone.radius * 1.14) ^ 2 then
				return zone.id
			end
		end
	end
	return player:GetAttribute("BananaBiome") or "Grassland"
end

function World.travel(player, zoneId)
	local zone = zonesById[zoneId]
	if not zone then
		return false, "알 수 없는 지역입니다."
	end
	if not biomeModels[zoneId] then
		return false, "포털이 열리는 중입니다. 잠시 후 다시 시도하세요."
	end
	local main = playerRoot(player)
	if not main then
		return false, "캐릭터가 생성되는 중입니다."
	end
	local arrival = zone.position + V(0, 3.7, zoneId == "Grassland" and 71 or 14.5)
	if workspace.StreamingEnabled then
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(arrival, 1.6)
			end)
		end)
	end
	player.Character:PivotTo(CFrame.lookAt(arrival, V(zone.position.X, arrival.Y, zone.position.Z)))
	main.AssemblyLinearVelocity = V(0, 0, 0)
	main.AssemblyAngularVelocity = V(0, 0, 0)
	player:SetAttribute("BananaBiome", zoneId)
	return true
end

local function onPlayer(player)
	if not player:GetAttribute("BananaBiome") then
		player:SetAttribute("BananaBiome", "Grassland")
	end
	player.CharacterAdded:Connect(function()
		player:SetAttribute("BananaBiome", "Grassland")
	end)
end

function World.start(onAction)
	if root then
		return
	end
	actionHandler = onAction
	root = model(workspace, "Banana Archipelago")
	workspace.FallenPartsDestroyHeight = -155
	createAtmosphere()
	build(World.zones[1])
	local center = zonesById.Grassland.position
	eventPoint = center + V(35, 0, 66)
	worldEventStage(root, eventPoint)
	bossArt(root, center + V(26, 0, -69))
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayer(player)
	end
	task.defer(function()
		for i = 2, #World.zones do
			build(World.zones[i])
			task.wait()
		end
	end)
end

return World

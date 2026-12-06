local fs = require('@lune/fs')
local process = require('@lune/process')
local roblox = require('@lune/roblox')
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local V = Vector3.new
local objects, terrainCalls, tags = {}, {}, {}
local Signal = {}
function Signal:Connect(fn) self.callback = fn end
function Signal:Wait() return end
local function signal() return setmetatable({}, {__index = Signal}) end
local partClasses = {Part = true, SpawnLocation = true}
local methods = {}
function methods:FindFirstChild(name)
	for _, child in self._children do
		if child.Name == name then return child end
	end
end
function methods:FindFirstChildOfClass(class)
	for _, child in self._children do
		if child.ClassName == class then return child end
	end
end
function methods:SetAttribute(key, value) self._attributes[key] = value end
function methods:GetAttribute(key) return self._attributes[key] end
function methods:IsDescendantOf(object)
	local parent = self.Parent
	while parent do
		if parent == object then return true end
		parent = parent.Parent
	end
	return false
end
function methods:Destroy()
	for _, child in table.clone(self._children) do child:Destroy() end
	self.Parent = nil
end
function methods:Emit(count) assert(count >= 0) end
function methods:PivotTo(frame) self:FindFirstChild('HumanoidRootPart').CFrame = frame end
local prototype = {}
function prototype.__index(self, key)
	if key == 'Position' and partClasses[self.ClassName] then return self._data.CFrame.Position end
	return methods[key] or self._data[key]
end
function prototype.__newindex(self, key, value)
	if key == 'Parent' then
		local old = self._data.Parent
		if old then
			local index = table.find(old._children, self)
			if index then table.remove(old._children, index) end
		end
		if value then table.insert(value._children, self) end
		if self._real then self._real.Parent = value and value._real or nil end
	elseif self._real and key ~= 'Triggered' and key ~= 'CharacterAdded' then
		local rawValue = type(value) == 'table' and value._real or value
		local ok, err = pcall(function() self._real[key] = rawValue end)
		assert(ok, ('%s.%s: %s'):format(self.ClassName, key, tostring(err)))
	end
	self._data[key] = value
end
local function create(class, backed)
	local real = nil
	if backed ~= false then
		local ok, result = pcall(roblox.Instance.new, class)
		assert(ok, tostring(result))
		real = result
	end
	local self = setmetatable({_children = {}, _attributes = {}, _real = real, _data = {Name = class, ClassName = class}}, prototype)
	if class == 'ProximityPrompt' then self.Triggered = signal() end
	if partClasses[class] then self.CFrame = CFrame.identity end
	table.insert(objects, self)
	return self
end
local workspace = create('Workspace', false)
local terrain = create('Terrain', false)
terrain.Parent = workspace
workspace._data.Terrain = terrain
local lighting = create('Lighting')
local function logTerrain(method, point, height, radius, material)
	local center = typeof(point) == 'CFrame' and point.Position or point
	assert(typeof(center) == 'Vector3' and height > 0 and radius > 0)
	table.insert(terrainCalls, {method = method, point = center, radius = radius, height = height, material = material})
end
terrain._data.FillCylinder = function(_, cf, height, radius, mat) logTerrain('cylinder', cf, height, radius, mat) end
terrain._data.FillBall = function(_, point, radius, mat) logTerrain('ball', point, radius * 2, radius, mat) end
terrain._data.SetMaterialColor = function() end
local player = create('Player', false)
local character = create('Model')
player.Character = character
player.CharacterAdded = signal()
local hrp = create('Part')
hrp.Name = 'HumanoidRootPart'
hrp.Parent = character
local services = {
	Lighting = lighting,
	Players = {PlayerAdded = signal(), GetPlayers = function() return {player} end},
	CollectionService = {AddTag = function(_, item, name) tags[item] = name end},
	TweenService = {Create = function(_, item, _, properties)
		return {Completed = signal(), Play = function() for key, value in properties do item[key] = value end end}
	end},
}
local rand = {}
local state = 230817
function rand:NextNumber(a, b)
	state = (state * 16807) % 2147483647
	return a + (b - a) * state / 2147483647
end
function rand:NextInteger(a, b) return math.floor(self:NextNumber(a, b + 1)) end
local base = getfenv(0)
local env = setmetatable({
	game = {GetService = function(_, name) return assert(services[name], name) end},
	workspace = workspace,
	Instance = {new = create},
	Random = {new = function() return rand end},
	task = {defer = function(fn) fn() end, wait = function() end, spawn = function() end, delay = function(_, fn) fn() end},
	TweenInfo = {new = function() return {} end},
}, {__index = base})
for k, v in roblox do if env[k] == nil then env[k] = v end end
local source = fs.readFile('src/Server/World.luau')
local module = assert(loadstring(source))
setfenv(module, env)
local World = module()
local actions = {}
World.start(function(who, action, arg) table.insert(actions, {who, action, arg}) end)
assert(#World.zones == 9)
assert(player:GetAttribute('BananaBiome') == 'Grassland')
assert(workspace.FallenPartsDestroyHeight == -155)
local root = assert(workspace:FindFirstChild('Banana Archipelago'))
local stats = {}
for _, zone in World.zones do
	local zoneModel = assert(root:FindFirstChild(zone.name), zone.name)
	assert(zoneModel:GetAttribute('Biome') == zone.id)
	assert(World.travel(player, zone.id))
	assert(World.zone(player) == zone.id)
	local radius = zone.id == 'Grassland' and 71 or 14.5
	assert(math.abs((hrp.Position - zone.position).Z - radius) < 0.01)
	local parts, prompts = 0, 0
	for _, object in objects do
		if object:IsDescendantOf(zoneModel) then
			if partClasses[object.ClassName] then parts += 1 end
			if object.ClassName == 'ProximityPrompt' then prompts += 1 end
		end
	end
	assert(parts > 100, zone.name .. ' parts')
	assert(prompts >= 2, zone.name .. ' prompts')
	stats[zone.id] = ('%d parts / %d prompts'):format(parts, prompts)
end
assert(World.travel(player, 'Grassland'))
local spawn = root:FindFirstChild('Banana Island'):FindFirstChild('Banana Island arrival')
assert(spawn.ClassName == 'SpawnLocation' and spawn.Neutral and spawn.Transparency == 1)
assert(spawn.Position.Y > World.zones[1].position.Y)
assert(#terrainCalls >= 170)
for i, zone in World.zones do
	for j, other in World.zones do
		if j > i then assert((zone.position - other.position).Magnitude > zone.radius + other.radius + 20) end
	end
end
local slots = {}
for item, tag in tags do
	assert(tag == 'BananaMuseumDisplay')
	local slot = item:GetAttribute('Slot')
	assert(type(slot) == 'number' and not slots[slot])
	slots[slot] = true
end
assert(#slots == 8)
assert(not World.near(player, 'boss'))
World.boss(200, 200)
local boss = assert(root:FindFirstChild('The Crown Arena'):FindFirstChild('The Gilded Regent'))
hrp.CFrame = boss:FindFirstChild('Strike position').CFrame
assert(World.near(player, 'boss'))
World.boss(60, 200)
World.boss(0, 200)
assert(not World.near(player, 'boss'))
local events = {'BloodMoon','MeteorShower','SolarEclipse','VoidStorm','GoldenHour','AncientPortal'}
for _, id in events do
	World.event(id)
	assert(workspace:GetAttribute('BananaWorldEvent') == id)
	local prompt
	for _, object in objects do
		if object.ClassName == 'ProximityPrompt' and object.Name == 'interact' and object:IsDescendantOf(root) and object.ObjectText ~= 'Buried cache' then
			prompt = object
			break
		end
	end
	assert(prompt, id)
	hrp.CFrame = prompt.Parent.CFrame
	assert(World.near(player, 'interact', id), id)
	prompt.Triggered.callback(player)
	assert(actions[#actions][2] == 'interact' and actions[#actions][3] == id)
	local temporaryZone = if id == 'AncientPortal' then 'Celestial' elseif id == 'VoidStorm' then 'Void' else nil
	if temporaryZone then
		local gateName = if id == 'AncientPortal' then 'Ancient Portal gate' else 'Void Rift gate'
		local gate
		for _, object in objects do
			if object.Name == gateName and object:IsDescendantOf(root) then gate = object break end
		end
		local threshold = assert(gate):FindFirstChild('Door focus')
		hrp.CFrame = threshold.CFrame
		assert(World.near(player, 'travel', temporaryZone))
		threshold:FindFirstChild('travel').Triggered.callback(player)
		assert(actions[#actions][3].id == temporaryZone and actions[#actions][3].source == id)
	end
	World.event(nil)
	assert(not World.near(player, 'interact', id))
end
for zone, details in stats do print(zone, details) end
print('Terrain operations', #terrainCalls)
print('World smoke checks passed')
if process.args[1] then
	fs.writeFile(process.args[1], roblox.serializeModel({root._real}, true))
end

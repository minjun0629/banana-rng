local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")

r.implementMethod("Model", "GetPivot", function(self)
	return self.PrimaryPart.CFrame
end)
r.implementMethod("Model", "PivotTo", function(self, frame)
	local current = self.PrimaryPart.CFrame
	for _, part in ipairs(self:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CFrame = frame * current:ToObjectSpace(part.CFrame)
		end
	end
end)


local tickRender
local clients = {}
local environment = {
	game = {
		GetService = function(_, name)
			if name == "RunService" then
				return {RenderStepped = {Connect = function(_, callback) tickRender = callback return {} end}}
			elseif name == "Players" then
				return {GetPlayers = function() return clients end}
			elseif name == "AssetService" then
				return {CreateEditableMesh = function() return nil end}
			end
			error(name)
		end,
	},
	task = {spawn = function(callback) callback() end},
}
for _, name in ipairs({"Color3", "Vector3", "Vector2", "CFrame", "Enum", "Instance", "UDim2",
	"NumberRange", "ColorSequence", "NumberSequence", "NumberSequenceKeypoint"}) do
	environment[name] = r[name]
end
local place = r.Instance.new("DataModel")
local workspace = r.Instance.new("Workspace")
workspace.Parent = place
environment.workspace = workspace
local camera = r.Instance.new("Camera")
camera.CFrame = r.CFrame.new(0, 2, 15)
camera.Parent = workspace
workspace.CurrentCamera = camera
local catalog = luau.load(fs.readFile("src/Shared/AuraCatalog.luau"), {environment = environment})()
local art = luau.load(fs.readFile("src/Shared/AuraArt.luau"), {environment = environment})()
local display = r.Instance.new("WorldModel")
display.Parent = workspace
local maxParts = 0
for _, aura in ipairs(catalog.list) do
	local reveal = art.reveal(aura, r.CFrame.identity, display)
	assert(reveal.Parent == display)
	tickRender(1 / 25)
	local count = 0
	for _, inst in ipairs(reveal:GetDescendants()) do
		if inst:IsA("BasePart") then
			assert(inst.Size.X > 0 and inst.Size.Y > 0 and inst.Size.Z > 0, aura.name)
			assert(inst.CFrame.Position.Magnitude == inst.CFrame.Position.Magnitude, aura.name)
			count += 1
		end
	end
	assert(count > 10)
	maxParts = math.max(maxParts, count)
	reveal:Destroy()
	local specimen = art.display(aura, r.CFrame.new(1, 2, 3), workspace)
	assert(specimen.PrimaryPart.CFrame.Position == r.Vector3.new(1, 2, 3))
	assert(#specimen:GetDescendants() <= 42)
	specimen:Destroy()
end

local character = r.Instance.new("Model")
character.Parent = workspace
local function body(name, size)
	local part = r.Instance.new("Part")
	part.Name = name
	part.CFrame = r.CFrame.identity
	part.Size = size
	part.Parent = character
	return part
end
body("HumanoidRootPart", r.Vector3.new(2, 2, 1))
body("UpperTorso", r.Vector3.new(2, 2, 1))
body("Head", r.Vector3.new(2, 1, 1))
body("RightHand", r.Vector3.new(.6, .7, .5))
character:SetAttribute("BananaAura", "the_last_banana")
character:SetAttribute("BananaGear", "celestial_crown")
character:SetAttribute("BananaCosmetic", "aurora_trail")
character:SetAttribute("BananaTitle", "Zenith Curator")
clients[1] = {Character = character, GetAttribute = function() return nil end}
art.start(catalog, function() return {effectsQuality = "High"} end)
tickRender(1 / 25)
assert(workspace["Local Peelforms"]:FindFirstChild("The Last Banana"))
assert(character:FindFirstChild("Equipped crown"))
assert(character:FindFirstChild("Equipped trail"))
assert(character:FindFirstChild("Earned Banana Title"))
print(string.format("Verified %d aura models, viewport poses, display bounds and equipped cosmetics. Peak viewport geometry %d parts.", #catalog.list, maxParts))

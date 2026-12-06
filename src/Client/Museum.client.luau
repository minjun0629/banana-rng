local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Banana")
local Catalog = require(shared:WaitForChild("AuraCatalog"))
local AuraArt = require(shared:WaitForChild("AuraArt"))
local remotes = shared:WaitForChild("Remotes")

local displayRoot = Instance.new("Folder")
displayRoot.Name = "Private Museum Exhibits"
displayRoot.Parent = workspace

local exhibitIds = {}
local displayed = {}
local effectSettings = {}

local function caption(marker, aura)
	local badge = Instance.new("BillboardGui")
	badge.Name = "Curatorial Inscription"
	badge.Adornee = marker
	badge.Size = UDim2.fromOffset(180, 38)
	badge.StudsOffsetWorldSpace = Vector3.new(0, 1.9, 0)
	badge.MaxDistance = 29
	badge.LightInfluence = 0
	badge.AlwaysOnTop = false
	badge.Parent = marker

	local face = Instance.new("TextLabel")
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.new(1, -12, 0, 22)
	face.BackgroundTransparency = 1
	face.Font = Enum.Font.GothamMedium
	face.Text = aura.icon .. "   " .. aura.name
	face.TextColor3 = aura.color
	face.TextStrokeColor3 = Color3.fromRGB(22, 17, 26)
	face.TextStrokeTransparency = 0.42
	face.TextSize = 13
	face.TextTruncate = Enum.TextTruncate.AtEnd
	face.Parent = badge

	local rule = Instance.new("Frame")
	rule.Name = "Inscription rule"
	rule.AnchorPoint = Vector2.new(0.5, 0)
	rule.Position = UDim2.new(0.5, 0, 0.5, 11)
	rule.Size = UDim2.fromOffset(35, 1)
	rule.BackgroundColor3 = aura.color
	rule.BorderSizePixel = 0
	rule.BackgroundTransparency = 0.32
	rule.Parent = badge
	return badge
end

local function clearDisplay(marker)
	local entry = displayed[marker]
	if entry then
		entry.model:Destroy()
		entry.label:Destroy()
		displayed[marker] = nil
	end
end

local function refreshMuseum(cameraPosition)
	local active = {}
	for _, marker in ipairs(CollectionService:GetTagged("BananaMuseumDisplay")) do
		if marker:IsA("BasePart") and marker:IsDescendantOf(workspace) then
			local slot = marker:GetAttribute("Slot")
			local id = slot and exhibitIds[slot]
			local aura = id and Catalog.byId[id]
			local entry = displayed[marker]
			local radius = effectSettings.reducedFx and 34 or 56
			if aura and (marker.Position - cameraPosition).Magnitude <= radius + (entry and 6 or 0) then
				active[marker] = true
				if not entry or entry.id ~= id then
					clearDisplay(marker)
					displayed[marker] = {
						id = id,
						model = AuraArt.display(aura, marker.CFrame, displayRoot),
						label = caption(marker, aura),
					}
				end
			end
		end
	end
	for marker in pairs(displayed) do
		if not active[marker] then
			clearDisplay(marker)
		end
	end
end

local receivedState = false
remotes:WaitForChild("Update").OnClientEvent:Connect(function(kind, payload)
	if (kind == "state" or kind == "patch") and type(payload) == "table" then
		receivedState = true
		exhibitIds = payload.museum or exhibitIds
		effectSettings = payload.settings or effectSettings
	end
end)

task.delay(2, function()
	if not receivedState then
		remotes:WaitForChild("Action"):FireServer("snapshot")
	end
end)

while true do
	local camera = workspace.CurrentCamera
	if camera then
		refreshMuseum(camera.CFrame.Position)
	end
	task.wait(0.45)
end

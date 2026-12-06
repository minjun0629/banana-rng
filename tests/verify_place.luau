local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local path = assert(process.args[1], "Provide the built .rbxlx path")
local place = roblox.deserializePlace(fs.readFile(path))
local replicated = assert(place:FindFirstChildOfClass("ReplicatedStorage"))
local scripts = assert(place:FindFirstChildOfClass("ServerScriptService"))
local starter = assert(place:FindFirstChildOfClass("StarterPlayer"))
local world = assert(place:FindFirstChildOfClass("Workspace"))
local banana = assert(replicated:FindFirstChild("Banana"))
local server = assert(scripts:FindFirstChild("BananaServer"))
local client = assert(starter:FindFirstChild("StarterPlayerScripts"))
assert(world:FindFirstChildOfClass("Terrain"), "Missing terrain")
assert(world.StreamingEnabled, "Missing streaming")
assert(banana.Remotes.Action:IsA("RemoteEvent") and banana.Remotes.Update:IsA("RemoteEvent"))
assert(server.Main:IsA("Script") and server.Rng:IsA("ModuleScript"))
assert(client.Main:IsA("LocalScript") and client.WorldAmbience:IsA("LocalScript") and client.Museum:IsA("LocalScript"))
assert(not banana:FindFirstChild("Rng"), "The RNG implementation must reside in ServerScriptService")

local codeCount = 0
for _, layer in ipairs({
	{name = "Shared", target = banana}, {name = "Server", target = server}, {name = "Client", target = client},
}) do
	for _, filename in ipairs(fs.readDir("src/" .. layer.name)) do
		if filename:sub(-5) ~= ".luau" then continue end
		local name = filename:sub(1, -6):gsub("%.server$", ""):gsub("%.client$", "")
		local entry = assert(layer.target:FindFirstChild(name), ("Missing %s.%s"):format(layer.name, name))
		local original = fs.readFile(("src/%s/%s"):format(layer.name, filename))
		assert(entry.Source == original, ("%s.%s differs from source"):format(layer.name, name))
		codeCount += 1
	end
end

local roundTrip = roblox.deserializePlace(roblox.serializePlace(place))
assert(roundTrip:FindFirstChildOfClass("Workspace"):FindFirstChildOfClass("Terrain"))
print(("Roblox place deserialization and binary round trip passed (%d scripts)"):format(codeCount))

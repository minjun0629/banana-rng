import json
from pathlib import Path
import re
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
spec = json.loads(Path(sys.argv[1]).read_text())
classes = {}
for cls in spec["Classes"]:
    classes[cls["Name"]] = [
        cls["Superclass"],
        {member["Name"] for member in cls["Members"] if member["MemberType"] in ("Property", "Event")},
    ]
enums = {enum["Name"]: {item["Name"] for item in enum["Items"]} for enum in spec["Enums"]}

def members(name):
    own = set()
    while name in classes:
        name, found = classes[name]
        own.update(found)
    return own

client_files = [root / "src" / "Client" / name for name in ("Skin.luau", "Panels.luau", "Main.client.luau")]
for file in client_files:
    for group, member in re.findall(r"Enum\.(\w+)\.(\w+)", file.read_text()):
        assert member in enums.get(group, ()), f"{file.name} unknown {group}.{member}"

preamble = r'''
local roblox = require("@lune/roblox")
local Color3 = roblox.Color3
local ColorSequence = roblox.ColorSequence
local CFrame = roblox.CFrame
local UDim = roblox.UDim
local UDim2 = roblox.UDim2
local Vector2 = roblox.Vector2
local Vector3 = roblox.Vector3
local Enum = roblox.Enum
local TweenInfo = {new = function(...) return {...} end}
local canvas = Vector2.new(1280, 720)
local now = 1770000000
local focused
local calls = {}
local renders = {}
local function signal()
	local s = {handlers = {}}
	function s:Connect(handler)
		table.insert(self.handlers, handler)
		return {Disconnect = function() end}
	end
	function s:fire(...)
		for _, handler in ipairs(table.clone(self.handlers)) do
			handler(...)
		end
	end
	return s
end
local signalNames = {Activated = true, FocusLost = true, MouseEnter = true, MouseLeave = true}
local props = PROPERTY_SCHEMA
local function node(class)
	assert(props[class] or class == "Player", class)
	local val = {
		_class = class, _children = {}, _signals = {},
		Visible = true, Active = true, Text = "", Name = class,
		LayoutOrder = 0, CanvasPosition = Vector2.zero, Size = UDim2.fromScale(1, 1)
	}
	function val:GetPropertyChangedSignal(name)
		self._signals[name] = self._signals[name] or signal()
		return self._signals[name]
	end
	function val:Destroy()
		self.Parent = nil
		for _, item in ipairs(table.clone(self._children)) do
			item:Destroy()
		end
	end
	function val:GetChildren()
		return table.clone(self._children)
	end
	function val:IsA(name)
		return class == name or (name == "GuiObject" and props[class] and props[class].Position == true)
	end
	function val:WaitForChild(name)
		for _, child in ipairs(self._children) do
			if child.Name == name then
				return child
			end
		end
		error("No child " .. name .. " under " .. self.Name)
	end
	return setmetatable({}, {
		__index = function(_, key)
			if key == "AbsoluteSize" then
				local boundary = val.Parent and val.Parent.AbsoluteSize or canvas
				return Vector2.new(boundary.X * val.Size.X.Scale + val.Size.X.Offset, boundary.Y * val.Size.Y.Scale + val.Size.Y.Offset)
			end
			if signalNames[key] then
				return val:GetPropertyChangedSignal(key)
			end
			return val[key]
		end,
		__newindex = function(self, key, content)
			assert(not props[class] or props[class][key], class .. " has no public property " .. key)
			if key == "Parent" then
				if val.Parent then
					local list = val.Parent._children
					table.remove(list, table.find(list, self))
				end
				if content then
					table.insert(content._children, self)
				end
			end
			val[key] = content
			if val._signals[key] then
				val._signals[key]:fire()
			end
		end,
	})
end
local tasks = {}
local task = {}
function task.defer(fn) table.insert(tasks, {0, fn}) end
function task.delay(duration, fn) table.insert(tasks, {duration, fn}) end
local function flushImmediate()
	for _ = 1, 10 do
		local waiting = tasks
		tasks = {}
		local processed = false
		for _, item in ipairs(waiting) do
			if item[1] <= 0.2 then
				item[2]()
				processed = true
			else
				table.insert(tasks, item)
			end
		end
		if not processed then break end
	end
end
local Instance = {new = node}
local audio = {count = 0}
for _, key in ipairs({"click", "windup", "update", "roll", "milestone"}) do
	audio[key] = function() audio[key .. "Calls"] = (audio[key .. "Calls"] or 0) + 1 end
end
local playerGui = node("PlayerGui")
local actor = node("Player")
playerGui.Parent = actor
actor.Name = "Astronomer"
actor.DisplayName = "Astronomer"
actor.UserId = 1
local visitor = node("Player")
visitor.Name = "Crewmate"
visitor.DisplayName = "Crewmate"
visitor.UserId = 11
local update = {OnClientEvent = signal()}
local action = {
	FireServer = function(_, key, payload)
		table.insert(calls, {key = key, payload = payload})
	end,
}
local remotes = {
	WaitForChild = function(_, name)
		if name == "Action" then return action end
		assert(name == "Update")
		return update
	end,
}
local shared = {WaitForChild = function(_, name) return if name == "Remotes" then remotes else name end}
local services = {
	ReplicatedStorage = {WaitForChild = function(_, name) assert(name == "Banana") return shared end},
	Players = {
		LocalPlayer = actor,
		GetPlayers = function() return {actor, visitor} end,
		PlayerAdded = signal(),
		PlayerRemoving = signal(),
	},
	TweenService = {Create = function(_, target, _, values)
		return {Play = function() for key, value in pairs(values) do target[key] = value end end}
	end},
	UserInputService = {
		InputBegan = signal(),
		GetFocusedTextBox = function() return focused end,
		KeyboardEnabled = true,
		TouchEnabled = false,
	},
	RunService = {Heartbeat = signal()},
}
local game = {GetService = function(_, name) return assert(services[name], name) end}
local workspace = {GetServerTimeNow = function() return now end}
local modules = {
	Audio = audio,
	AuraArt = {
		start = function(catalog, options)
			assert(#catalog.list >= 100)
			assert(type(options()) == "table")
		end,
		reveal = function(aura, _, parent)
			assert(parent:IsA("WorldModel"))
			table.insert(renders, aura.name)
			local model = node("Model")
			model.Parent = parent
			return model
		end,
	},
}
local function require(name) return assert(modules[name], name) end
local script = {Parent = {Skin = "Skin", Panels = "Panels"}}
'''

tests = r'''
local root = playerGui:WaitForChild("BananaRNG"):WaitForChild("OrchardInterface")
local function descend(parent, predicate)
	for _, child in ipairs(parent:GetChildren()) do
		if child.Visible then
			if predicate(child) then return child end
			local item = descend(child, predicate)
			if item then return item end
		end
	end
end
local function text(value, loose)
	return descend(root, function(node)
		return type(node.Text) == "string" and if loose then string.find(node.Text, value, 1, true) else node.Text == value
	end)
end
local function button(value)
	return descend(root, function(node) return node:IsA("TextButton") and node.Text == value and (value == "Locked" or node.Active) end)
end
local function click(value, expected)
	local target = assert(button(value), "Missing button: " .. value)
	local before = #calls
	target.Activated:fire()
	flushImmediate()
	if expected then
		assert(#calls > before and calls[#calls].key == expected, value .. " did not send " .. expected)
	end
end
local function merchant(tab)
	update.OnClientEvent:fire("open", tab)
	flushImmediate()
end
assert(calls[1].key == "snapshot")
local catalog = modules.AuraCatalog
local state = {
	rolls = 10, equipped = "banana", bestAura = "banana", bestOdds = 2.15, streak = 2, bestStreak = 2,
	inventory = {banana = {count = 5, first = now, last = now, total = 5}, frozen_banana = {count = 2, first = now, total = 2}},
	discovered = {banana = {first = now, last = now, total = 5}, frozen_banana = {first = now, total = 2}},
	favorites = {},
	pity = {Epic = 13, Legendary = 61, Mythical = 102, Divine = 258},
	currencies = {Gold = 1500, Crystal = 10, Essence = 50, Patron = 12},
	potions = {luck_potion = 2}, equippedGear = "fortune_ring", gear = {fortune_ring = true},
	settings = {protectRank = 4}, zone = "Grassland", cooldown = 2, nextRollAt = 0,
	history = {{id = "banana", time = now, odds = 2.15, sold = false}},
	museum = {"banana"},
	progress = {
		luck = 1.5, collectionTotal = #catalog.list, collectionCount = 2, museumLimit = 8,
		collectionByRank = {[1] = {collected = 1, total = 10}, [3] = {collected = 1, total = 10}},
		goals = {
			{id = "g1", name = "Daily Quest", current = 10, target = 10, kind = "Daily", reward = {Gold = 10}},
			{id = "g2", name = "Achievement", current = 1, target = 1, kind = "Achievement", reward = {Crystal = 1}},
		},
	},
	liveOdds = {banana = 2.15},
	boss = {hp = 75, maxHp = 100}
}
update.OnClientEvent:fire("state", state)
flushImmediate()
assert(text("1.50×") and text("1500") == nil and text("1,500"))
services.UserInputService.InputBegan:fire({KeyCode = Enum.KeyCode.R}, false)
assert(calls[#calls].key == "roll")
update.OnClientEvent:fire("roll", {id = "banana", odds = 2.15})
assert(renders[#renders] == "Banana" and audio.rollCalls == 1)
merchant("Collection")
assert(text("Common 1/10", true) and text("2 / " .. #catalog.list .. " discovered"))
merchant("Inventory")
assert(text("2 / 120 storage slots used"))
local auraButton = assert(descend(root, function(child)
	return child:IsA("TextButton") and child.Text == "" and descend(child, function(label) return label.Text == "Frozen Banana" end)
end))
auraButton.Activated:fire()
click("Equip aura", "equip")
click("Favorite", "favorite")
click("Sell one", "sell")
click("Salvage one", "salvage")
merchant("Quests")
click("Claim reward", "claim")
state.progress.goals[1].claimed = true
update.OnClientEvent:fire("state", state)
flushImmediate()
assert(audio.milestoneCalls == 1)
merchant("Shop")
click("Use potion", "usePotion")
click("Buy · 95 Gold", "buy")
merchant("Gear")
click("Remove equipment", "equipGear")
merchant("Trade")
click("Send trade request", "tradeRequest")
update.OnClientEvent:fire("trade", {status = "request", incoming = true, partner = {name = "Crewmate", userId = 11}})
click("Accept", "tradeRespond")
update.OnClientEvent:fire("trade", {status = "active", partner = {name = "Crewmate", userId = 11}, revision = 2, mine = {frozen_banana = 1}, theirs = {ghost_banana = 1}})
click("Update offer", "tradeOffer")
assert(calls[#calls].payload.revision == 2)
click("Ready to trade", "tradeReady")
update.OnClientEvent:fire("trade", {status = "active", canConfirm = true, ready = true, partnerReady = true, partner = {name = "Crewmate", userId = 11}, revision = 2, mine = {frozen_banana = 1}, theirs = {ghost_banana = 1}})
click("Confirm transfer", "tradeConfirm")
update.OnClientEvent:fire("trade", {status = "active", processing = true, partner = {name = "Crewmate", userId = 11}, revision = 2, mine = {frozen_banana = 1}, theirs = {ghost_banana = 1}})
assert(text("Both players confirmed", true) and not button("Cancel"))
merchant("Rankings")
click("Global", "rank")
assert(calls[#calls].payload.scope == "global")
update.OnClientEvent:fire("ranking", {id = "rolls", scope = "global", entries = {{name = "Crewmate", userId = 11, value = 123}}})
flushImmediate()
assert(text("Crewmate", true) and text("123"))
merchant("Pity")
assert(text("13 / 32 qualifying misses"))
merchant("Museum")
assert(text("1 / 8 exhibits"))
merchant("Events")
click("Strike Banana Colossus  ·  75 / 100 HP", "boss")
merchant("Atlas")
assert(button("Locked"))
merchant("Settings")
click("Auto Sell off", "settings")
assert(calls[#calls].payload.key == "sellBelow" and calls[#calls].payload.value == 2)
merchant("History")
assert(text("Roll record"))
merchant("Altar")
assert(text("Royal Graft"))

-- Verify mobile layout does not exceed safe bounds after rotation or resizing.
for _, size in ipairs({Vector2.new(320, 540), Vector2.new(680, 325), Vector2.new(800, 950), Vector2.new(1440, 900)}) do
	canvas = size
	root:GetPropertyChangedSignal("AbsoluteSize"):fire()
	merchant("Collection")
	local overlay = root:WaitForChild("NavigationOverlay")
	local panel = overlay:WaitForChild("FieldPanel")
	assert(panel.AbsoluteSize.X <= canvas.X and panel.AbsoluteSize.Y <= canvas.Y)
	assert(panel:WaitForChild("Page").AbsoluteSize.Y > 0)
end
update.OnClientEvent:fire("patch", {rolls = 11, changedAura = {id = "banana", inventory = {count = 6, total = 6}, discovered = {total = 6}}, nextRollAt = now + 1})
flushImmediate()
assert(text("11"))
services.RunService.Heartbeat:fire(0.1)
assert(text("NEXT ROLL", true))
print("UI mock passed all panels, inventory, roll, trade revisions, rank updates, server cooldown and 4 viewport sizes")
'''

used_classes = re.findall(r'(?:create\(|Instance\.new\()"(\w+)"', "\n".join(file.read_text() for file in client_files))
used_classes += ["PlayerGui", "Model", "Frame", "TextLabel", "GuiObject"]
schema = "{" + ",".join(
    f'["{cls}"]={{' + ','.join(f'["{prop}"]=true' for prop in sorted(members(cls))) + "}"
    for cls in sorted(set(used_classes))
) + "}"
fixture = preamble.replace("PROPERTY_SCHEMA", schema)
for name, file in [
    ("Config", root / "src" / "Shared" / "Config.luau"),
    ("AuraCatalog", root / "src" / "Shared" / "AuraCatalog.luau"),
    ("Skin", client_files[0]),
    ("Panels", client_files[1]),
]:
    fixture += f'\nmodules.{name} = (function()\n' + file.read_text() + "\nend)()\n"
fixture += "\nlocal function launch()\n" + client_files[-1].read_text() + "\nend\nlaunch()\n" + tests
fixture_path = root / "tests" / "ui_fixture.generated.luau"
try:
    fixture_path.write_text(fixture)
    subprocess.run([sys.argv[2], "run", str(fixture_path)], check=True)
finally:
    fixture_path.unlink(missing_ok=True)

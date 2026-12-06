-- Original procedural sculpture and animation for BANANA RNG.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local AuraArt = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local tau = pi * 2
local warm = Color3.fromRGB(255, 232, 172)
local night = Color3.fromRGB(24, 18, 30)
local bronze = Color3.fromRGB(113, 64, 31)
local sparks = "rbxasset://textures/particles/sparkles_main.dds"
local assets = {}
local meshUnavailable = false

local function clean(part, name)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	return part
end

local function piece(parent, cf, size, color, material, shape, transparency)
	local part = clean(Instance.new("Part"), "Sculpture")
	part.Shape = shape or Enum.PartType.Block
	part.Material = material or Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = size
	part.CFrame = cf
	part.Transparency = transparency or 0
	part.Parent = parent
	return part
end

local function group(parent, cf, name)
	local model = Instance.new("Model")
	model.Name = name or "Sculpture"
	model.PrimaryPart = piece(model, cf, V(.05, .05, .05), night, nil, nil, 1)
	model.PrimaryPart.Name = "Pivot"
	model.Parent = parent
	return model
end

local function ball(parent, cf, size, color, material, transparency)
	return piece(parent, cf, size, color, material, Enum.PartType.Ball, transparency)
end

local function tube(parent, a, b, ry, rz, color, material, transparency)
	local delta = b - a
	local x = delta.Unit
	local reference = math.abs(x.Y) > .96 and V(0, 0, 1) or V(0, 1, 0)
	local z = x:Cross(reference).Unit
	local y = z:Cross(x)
	return piece(parent, CFrame.fromMatrix((a + b) * .5, x, y, z),
		V(delta.Magnitude, ry * 2, rz * 2), color, material, Enum.PartType.Cylinder, transparency)
end

local function line(parent, cf, points, thickness, color, material, transparency, close)
	local count = close and #points or #points - 1
	for i = 1, count do
		local a = cf:PointToWorldSpace(points[i])
		local b = cf:PointToWorldSpace(points[i % #points + 1])
		tube(parent, a, b, thickness, thickness, color, material, transparency)
	end
end

local function diamond(parent, cf, x, y, z, color, transparency, material)
	local materialType = material or Enum.Material.Neon
	local top = piece(parent, cf * A(0, 0, pi / 4), V(x, y, z), color, materialType, nil, transparency)
	top.Name = "Facet"
	return top
end

local function bloomFlow(t, form)
	local q = t * 2 - 1
	return V(q * .49, (.18 + form * .024) * q * q - .09 + .075 * q, .055 * sin(q * pi) * ((form % 3) - 1))
end

local function bananaSection(t, form)
	local center = bloomFlow(t, form)
	local axis = (bloomFlow(t + .001, form) - bloomFlow(t - .001, form)).Unit
	local forward = axis:Cross(V(0, 1, 0)).Unit
	local up = forward:Cross(axis).Unit
	local radius = .014 + .106 * sin(pi * t) ^ .66
	return center, up, forward, radius
end

local function buildMesh(form)
	local editable = AssetService:CreateEditableMesh()
	if not editable then
		return nil
	end
	-- Vary the three longitudinal ridges with radial angle, and follow the curved stalk.
	local vertices, normals, colors = {}, {}, {}
	local palette = {}
	for i = 0, 7 do
		local brightness = .58 + i * .053
		palette[i] = editable:AddColor(Color3.new(brightness, brightness, brightness * .95), 1)
	end
	local rings, sides = 17, 12
	for i = 0, rings do
		local t = i / rings
		local p, up, forward, radius = bananaSection(t, form)
		vertices[i], normals[i], colors[i] = {}, {}, {}
		for j = 0, sides - 1 do
			local angle = j / sides * tau + .15 * t * form
			local radial = up * cos(angle) + forward * sin(angle)
			local profile = 1 + .075 * cos(angle * 5)
			local point = p + (up * cos(angle) + forward * (.79 * sin(angle))) * (radius * profile)
			vertices[i][j] = editable:AddVertex(point)
			normals[i][j] = editable:AddNormal(radial.Unit)
			colors[i][j] = palette[math.clamp(math.floor(4.6 + 2.7 * cos(angle - .6) + .6 * sin(t * pi)), 0, 7)]
		end
	end
	local function face(i, j, k, l, m, n)
		local id = editable:AddTriangle(vertices[i][j], vertices[k][l], vertices[m][n])
		editable:SetFaceNormals(id, {normals[i][j], normals[k][l], normals[m][n]})
		editable:SetFaceColors(id, {colors[i][j], colors[k][l], colors[m][n]})
	end
	for i = 0, rings - 1 do
		for j = 0, sides - 1 do
			local nextJ = (j + 1) % sides
			face(i, j, i, nextJ, i + 1, nextJ)
			face(i, j, i + 1, nextJ, i + 1, j)
		end
	end
	for j = 1, sides - 2 do
		editable:AddTriangle(vertices[0][0], vertices[0][j + 1], vertices[0][j])
		editable:AddTriangle(vertices[rings][0], vertices[rings][j], vertices[rings][j + 1])
	end
	local result = AssetService:CreateMeshPartAsync(Content.fromObject(editable), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Automatic,
	})
	return {part = result, mesh = editable, size = result.Size}
end

local function meshFor(form, callback)
	if meshUnavailable then
		return
	end
	local asset = assets[form]
	if asset then
		if asset.part then
			callback(asset)
		else
			table.insert(asset, callback)
		end
		return
	end
	local callbacks = {callback}
	assets[form] = callbacks
	task.spawn(function()
		local ok, result = pcall(buildMesh, form)
		if not ok or not result then
			meshUnavailable = true
			assets[form] = nil
			return
		end
		assets[form] = result
		for _, ready in ipairs(callbacks) do
			ready(result)
		end
	end)
end

local function banana(parent, cf, size, color, accent, form, rich, ghost)
	local model = group(parent, cf, "Curved fruit")
	local skin = ghost and Enum.Material.Glass or Enum.Material.SmoothPlastic
	local opacity = ghost and .28 or 0
	local shadow = color:Lerp(night, .32)
	local light = color:Lerp(warm, .29)
	local body = Instance.new("Folder")
	body.Name = "Faceted peel"
	body.Parent = model
	-- Elliptical cross-sections overlap along the curved spine and carry their own peel ridges.
	local sections = size < 1.32 and 5 or 8
	for i = 1, sections do
		local t = (i - .5) / sections
		local p, up, _, radius = bananaSection(t, form)
		local prev = bloomFlow(math.max(0, (i - 1) / sections - .027), form)
		local nextP = bloomFlow(math.min(1, i / sections + .027), form)
		local a = cf:PointToWorldSpace(prev * size)
		local b = cf:PointToWorldSpace(nextP * size)
		local r = radius * size
		tube(body, a, b, r, .78 * r, color:Lerp(shadow, .065 * (i % 4)), skin, opacity)
		if i > 1 and i < sections and (sections > 5 or i == 3) then
			local at = cf:PointToWorldSpace((p + up * radius * .73) * size)
			tube(body, a:Lerp(at, .34), b:Lerp(at, .34), r * .72, r * .55, light, skin, opacity)
		end
	end
	local tipA = bloomFlow(.01, form)
	local tipB = bloomFlow(.995, form)
	local stem = tipB + V(.053, .07 + .01 * form, .018)
	tube(model, cf:PointToWorldSpace(tipA * size),
		cf:PointToWorldSpace((tipA + V(-.026, .008, .004)) * size), size * .028, size * .023,
		shadow:Lerp(bronze, .54), skin, opacity)
	tube(model, cf:PointToWorldSpace(tipB * size),
		cf:PointToWorldSpace(stem * size), size * .026, size * .022, accent:Lerp(bronze, .4), skin, opacity)
	if rich then
		meshFor(form, function(asset)
			if not model.Parent then
				return
			end
			local mesh = clean(asset.part:Clone(), "Swept banana peel")
			mesh.Size = asset.size * size
			mesh.CFrame = model:GetPivot()
			mesh.Color = color
			mesh.Material = skin
			mesh.Transparency = opacity
			mesh.DoubleSided = true
			mesh.Parent = model
			body:Destroy()
		end)
	end
	return model
end

local function ring(parent, cf, r, width, color, sides, stretch, material)
	local path = {}
	for i = 0, sides - 1 do
		local a = i / sides * tau
		path[i + 1] = V(r * cos(a), 0, r * sin(a) * (stretch or 1))
	end
	line(parent, cf, path, width, color, material or Enum.Material.Neon, .14, true)
end

local function capsule(parent, cf, size, color)
	ball(parent, cf, V(size, size * 1.8, size), color, Enum.Material.Glass, .39)
	ball(parent, cf, V(size * .38, size * .86, size * .38), color:Lerp(warm, .36), Enum.Material.Neon, .24)
end

local effectMotion = {
	flame = {rise = 5.1, spread = 42, speed = 1.25, life = .71},
	frost = {rise = -1.6, spread = 115, speed = .71, life = 1.17},
	toxic = {rise = 1.7, spread = 76, speed = .44, life = 1.43},
	thunder = {rise = 0, spread = 166, speed = 2.56, life = .37},
	ghost = {rise = 2.1, spread = 64, speed = .59, life = 1.31},
	dragon = {rise = 2.3, spread = 91, speed = 1.66, life = 1.09},
	cosmic = {rise = .27, spread = 180, speed = .78, life = 1.86},
	universe = {rise = .31, spread = 180, speed = 1.24, life = 1.92},
	rift = {rise = -.67, spread = 165, speed = 1.75, life = 1.41},
	storm = {rise = 2.2, spread = 156, speed = 1.77, life = .95},
	choir = {rise = .78, spread = 38, speed = .88, life = 1.29},
	comet = {rise = .26, spread = 75, speed = 2.35, life = .71},
	chrysalis = {rise = 1.55, spread = 44, speed = .51, life = 1.47},
}

local function emitter(parent, color, accent, rank, style, variant)
	local mount = Instance.new("Attachment")
	mount.Name = "Atmosphere"
	mount.Position = V(0, .7 + rank * .12, 0)
	mount.Parent = parent
	local motion = effectMotion[style] or {rise = .62, spread = 87, speed = 1.14, life = 1.0}
	local breath = .88 + .052 * (variant % 5)
	local dust = Instance.new("ParticleEmitter")
	dust.Name = style .. " motes"
	dust.Texture = sparks
	dust.Color = ColorSequence.new(color, accent)
	dust.LightEmission = .8
	dust.LightInfluence = .1
	dust.Rate = math.min(14, (1.35 + rank * 1.04) * breath)
	dust.Lifetime = NumberRange.new(.43 * motion.life, motion.life * breath)
	dust.Speed = NumberRange.new(.27 * motion.speed, (.6 + rank * .18) * motion.speed)
	dust.RotSpeed = NumberRange.new(-40 - (variant % 7) * 7, 46 + (variant % 4) * 13)
	dust.Rotation = NumberRange.new(0, 360)
	dust.SpreadAngle = Vector2.new(motion.spread, motion.spread)
	dust.Drag = 1.08 + (variant % 5) * .085
	dust.Acceleration = V(0, motion.rise, 0)
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, .03),
		NumberSequenceKeypoint.new(.21, .13 + rank * .012),
		NumberSequenceKeypoint.new(1, 0),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, .95),
		NumberSequenceKeypoint.new(.25, .14),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Parent = mount
end

local styles = {}
local function satellite(ctx, pos, size, speed, bank, color, ghost)
	local variation = sin(ctx.phase + #ctx.movers * 1.61)
	local cf = C(pos) * A(.17 * variation, ctx.phase, (bank or .4) + .24 * variation)
	local scale = (.91 + .033 * (ctx.variant % 7)) * size
	local node = banana(ctx.model, cf, scale, color or ctx.color, ctx.accent, ctx.form, ctx.rich, ghost)
	ctx.movers[#ctx.movers + 1] = {
		model = node, anchor = cf, speed = speed or 0, phase = ctx.phase + #ctx.movers * 1.4,
		sway = .19 + (ctx.variant % 3) * .075, tilt = .18,
	}
	return node
end

local function flourish(ctx, pos, size, color, spin)
	local cf = C(pos) * A(.2, ctx.phase * .3, .2)
	local node = group(ctx.model, cf, "Peel sculpture")
	local col = color or ctx.color
	for i = 1, 3 do
		local a = i * tau / 3 + ctx.phase
		local root = cf * A(0, a, 0) * C(0, -.16 * size, 0)
		banana(node, root * C(.38 * size, 0, 0) * A(0, 0, -.71), size * .75, col, ctx.accent, ctx.form, ctx.rich)
	end
	ball(node, cf, V(size * .27, size * .56, size * .27), ctx.accent, Enum.Material.Neon, .12)
	ctx.movers[#ctx.movers + 1] = {
		model = node, anchor = cf, speed = spin or 0, phase = ctx.phase, sway = .1, tilt = .12,
	}
	return node
end

function styles.orbit(ctx)
	local n = 1 + ctx.variant % 3
	for i = 1, n do
		local a = i / n * tau + ctx.phase
		satellite(ctx, V(cos(a) * (1.24 + ctx.rank * .17), .35 + .42 * sin(a * 2), sin(a) * 1.58),
			1.05 + ctx.rank * .12, .58, .32 + sin(a) * .44)
	end
	if ctx.variant % 3 == 0 then
		ball(ctx.model, C(0, .69, 0), V(.22, .3, .22), ctx.accent, Enum.Material.Neon, .42)
	end
end

function styles.bloom(ctx)
	flourish(ctx, V(0, .95, -1.17), 1.9, ctx.color, .1)
	for i = -1, 1, 2 do
		satellite(ctx, V(i * 1.65, -.03, .44), .86, -.16 * i, i * .94, ctx.accent)
	end
end

function styles.frost(ctx)
	for j = 1, 4 + ctx.variant % 2 do
		local a = j * tau / (4 + ctx.variant % 2)
		local cf = C(cos(a) * 1.36, -.53 + .14 * j, sin(a) * 1.35) * A(0, -a, (j % 2 == 0 and -.2 or .25))
		diamond(ctx.model, cf, .16, .62 + .12 * j, .16, ctx.accent, .22, Enum.Material.Glass)
		ball(ctx.model, cf * C(0, .28, 0), V(.09, .29, .09), warm, Enum.Material.Neon, .39)
	end
	satellite(ctx, V(0, 1.26, -1.05), 2.04, -.26, -.5, nil, true)
end

function styles.toxic(ctx)
	local count = 3 + ctx.variant % 3
	for i = 1, count do
		local a = i * tau / count
		capsule(ctx.model, C(cos(a) * 1.55, -.6 + .17 * i, sin(a) * 1.52) * A(0, 0, i * .35), .31 + i * .045, ctx.accent)
	end
	flourish(ctx, V(0, .95, -1.4), 1.66, ctx.color:Lerp(night, .3), -.27)
	ring(ctx.model, C(0, -1.1, 0), 1.76, .026, ctx.accent, 10, .97)
end

function styles.flame(ctx)
	for i = -1, 1 do
		local p = V(i * 1.32, .46 + (1 - math.abs(i)) * .58, -.96)
		satellite(ctx, p, 1.55 + (1 - math.abs(i)) * .55, -.22 * i, .8 + i * .48)
		local tail = { V(.1, -.42, 0), V(-.4, 0, .16), V(-.16, .38, .14), V(-.23, .75, 0) }
		line(ctx.model, C(p) * A(0, i, .4), tail, .042, ctx.accent, Enum.Material.Neon, .17)
	end
end

function styles.thunder(ctx)
	for i = -1, 1, 2 do
		local bolt = { V(0, 1.7, 0), V(-.69, .51, .25), V(.08, .67, .15), V(-.29, -.11, -.08), V(.31, .08, .05), V(-.04, -1.22, .12) }
		line(ctx.model, C(i * 1.46, .48, i * .61) * A(0, i * .62, i * .35), bolt, .054, ctx.accent, Enum.Material.Neon, .06)
		satellite(ctx, V(i * 1.72, .83, -i * .72), 1.42, i * .36, i * .8)
	end
end

function styles.ghost(ctx)
	for i = 1, 3 do
		local a = i * tau / 3 + ctx.phase
		satellite(ctx, V(1.48 * cos(a), .28 + i * .51, 1.57 * sin(a)), 1.1 + i * .26, -.55, .68 * sin(a), nil, true)
	end
	for i = 1, 2 do
		ball(ctx.model, C(i * .76 - 1.14, -.42, .52), V(.18, .36, .15), ctx.accent, Enum.Material.Neon, .32)
	end
end

function styles.cursed(ctx)
	for i = 1, 5 do
		local a = i * tau / 5
		local cf = C(cos(a) * 1.69, -.52 + .2 * i, sin(a) * 1.51) * A(0, a + pi * .5, .3 + i * .38)
		diamond(ctx.model, cf, .42, .62, .16, ctx.color:Lerp(night, .66), 0, Enum.Material.Slate)
		diamond(ctx.model, cf * C(0, .02, -.1), .36, .025, .026, ctx.accent, .11)
	end
	satellite(ctx, V(0, 1.42, -1.07), 2.35, .23, 1.12, ctx.color:Lerp(night, .22))
end

function styles.crown(ctx)
	local height = 1.86 + ctx.rank * .10
	local h = C(0, height, 0)
	ring(ctx.model, h, 1.04, .076, ctx.color, 12, .86, Enum.Material.Metal)
	for i = 1, 5 do
		local a = i * tau / 5
		local cf = h * A(0, a, 0) * C(0, .26, .82)
		banana(ctx.model, cf * A(0, pi * .5, .84), .82 + (i % 2) * .16, ctx.color, ctx.accent, ctx.form, ctx.rich)
		diamond(ctx.model, cf * C(0, .26, .11), .135, .25, .13, ctx.accent, .14)
	end
	for i = -1, 1, 2 do
		local shoulder = V(i * 1.55, .59, -.63)
		satellite(ctx, shoulder, 1.6, .14 * i, -.81 * i)
	end
end

function styles.dragon(ctx)
	local count = ctx.small and 5 or 8
	for i = 0, count - 1 do
		local t = i / (count - 1)
		local a = -.8 + t * 4.4
		local pos = V(cos(a) * (2.6 - t * .4), 2.14 - t * 2.75, sin(a) * 2.21)
		local p = satellite(ctx, pos, 1.66 - t * .86, 0, .63 + t * 1.14,
			i % 2 == 0 and ctx.color or ctx.accent)
		if i == 0 then
			local head = p:GetPivot()
			for side = -1, 1, 2 do
				diamond(p, head * C(.26, .13, side * .27), .2, .13, .1, warm, .08)
				banana(p, head * C(-.07, .25, side * .28) * A(.38 * side, .64 * side, -.8),
					.81, ctx.accent, ctx.color, ctx.form, ctx.rich)
			end
		end
	end
	for side = -1, 1, 2 do
		local span = C(side * 1.96, 1.63, -1.22) * A(.1, side * .57, side * .34)
		for i = 1, 3 do
			banana(ctx.model, span * C(side * i * .33, .19 * i, i * .11) * A(0, 0, side * (i * .32 + .36)), 1.43,
				i % 2 == 0 and ctx.accent or ctx.color, ctx.accent, ctx.form, ctx.rich)
		end
	end
end

function styles.cosmic(ctx)
	local n = ctx.small and 3 or 5
	for i = 1, n do
		local a = i * tau / n
		satellite(ctx, V(cos(a) * 2.04, sin(a * 2) * .85 + .68, sin(a) * 2.22), .9 + .16 * i, .17, a * .41,
			i % 2 == 0 and ctx.accent or ctx.color, i % 3 == 0)
	end
	ring(ctx.model, C(0, .87, 0) * A(.32, 0, -.31), 2.16, .024, ctx.color, 16, 1)
	ring(ctx.model, C(0, .87, 0) * A(-.34, 0, .4), 2.46, .021, ctx.accent, 16, 1)
	ball(ctx.model, C(0, 2.35, 0), V(.54, .54, .54), ctx.accent, Enum.Material.Neon, .26)
end

function styles.seraph(ctx)
	for side = -1, 1, 2 do
		for i = 1, 5 do
			local f = i / 5
			satellite(ctx, V(side * (.97 + 2.05 * f), .42 + 2.2 * f, -1.16 - .38 * f),
				1.45 + f * .45, 0, side * (.25 + f * .54), ctx.color:Lerp(warm, f * .46))
		end
	end
	ring(ctx.model, C(0, 2.8, 0) * A(.27, 0, 0), .78, .051, ctx.accent, 14, 1)
	flourish(ctx, V(0, 1.4, -1.52), 2.0, ctx.accent, .12)
end

function styles.universe(ctx)
	styles.cosmic(ctx)
	local monument = satellite(ctx, V(0, 3.3, -1.75), 4.25, -.10, -.63)
	ball(monument, monument:GetPivot() * C(0, -.04, 0), V(1.19, 1.19, 1.19), ctx.accent, Enum.Material.Neon, .55)
	ring(ctx.model, C(0, 3.48, -1.75) * A(.4, 0, -.49), 2.26, .041, ctx.accent, 17)
	for i = 1, 4 do
		local a = .8 + i * tau / 4
		capsule(ctx.model, C(cos(a) * 2.02, 3.7 + sin(a) * .82, -1.75 + sin(a) * 2.04), .32, ctx.color)
	end
end

function styles.rift(ctx)
	local cf = C(0, 2.08, -1.55)
	local count = ctx.small and 9 or 13
	local outer, inner = {}, {}
	for i = 0, count - 1 do
		local t = i / (count - 1)
		local a = -.7 + t * 4.38
		local wave = sin(t * pi) * (i % 2 == 0 and 1 or -1)
		outer[i + 1] = V((2.71 + .13 * wave) * cos(a), (3.45 + .19 * wave) * sin(a), wave * .32)
		inner[i + 1] = V((2.42 + .08 * wave) * cos(a), (3.22 + .15 * wave) * sin(a), wave * .14)
	end
	line(ctx.model, cf, outer, .077, ctx.color, Enum.Material.Neon, .05)
	line(ctx.model, cf, inner, .024, ctx.accent, Enum.Material.Neon, .06)
	satellite(ctx, V(0, 2.74, -1.51), 3.66, -.10, -.89, ctx.color:Lerp(night, .24), true)
	for i = 1, 6 do
		local a = i * tau / 6
		local pos = V(cos(a) * (3.02 + .18 * (i % 2)), 2.0 + sin(a) * 2.17, -1.78 + .51 * sin(a * 2))
		diamond(ctx.model, C(pos) * A(.16 * i, a, a), .36 + i * .038, .43, .12, ctx.accent, .17)
	end
end

function styles.blade(ctx)
	for i = -1, 1, 2 do
		local pos = V(i * 1.67, .36, -.6)
		local blade = satellite(ctx, pos, 2.25, -.16 * i, -.97 * i, ctx.accent)
		local cf = blade:GetPivot()
		diamond(blade, cf * C(.31, .05, -.1), .18, .42, .16, ctx.color, .24, Enum.Material.Metal)
		tube(blade, cf:PointToWorldSpace(V(.29, .04, -.02)), cf:PointToWorldSpace(V(.65, .07, -.03)),
			.076, .075, ctx.color:Lerp(night, .62), Enum.Material.Metal)
	end
end

function styles.relic(ctx)
	local cf = C(0, .92, -1.29) * A(pi / 2, 0, .2)
	ring(ctx.model, cf, 1.52, .081, ctx.color, 8, 1, Enum.Material.Basalt)
	ring(ctx.model, cf, 1.33, .024, ctx.accent, 8)
	satellite(ctx, V(0, .93, -1.41), 1.74, .49, .6)
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			diamond(ctx.model, C(x * 1.07, .92 + y * 1.04, -1.29), .25, .25, .2, ctx.accent, .13)
		end
	end
end

function styles.coral(ctx)
	for i = -1, 1, 2 do
		local cf = C(i * 1.3, -.39, .72) * A(0, -.57 * i, .38 * i)
		flourish(ctx, cf.Position, 1.32, ctx.color, -.14 * i)
		for j = 1, 3 do
			capsule(ctx.model, cf * C(j * .09, .37 + j * .37, -.26 * j), .23 + .037 * j, ctx.accent)
		end
	end
	satellite(ctx, V(0, 1.3, -1.13), 1.52, .21, -.71)
end

function styles.storm(ctx)
	local cf = C(0, -.24, 0)
	ring(ctx.model, cf * A(.38, 0, -.11), 1.57, .035, ctx.accent, 12, 1.15)
	ring(ctx.model, cf * C(0, .8, 0) * A(.45, 0, .21), 1.93, .023, ctx.color, 12, 1.15)
	for i = 1, 3 do
		local a = i * tau / 3 + ctx.phase
		satellite(ctx, V(1.65 * cos(a), i * .43 - .54, 1.61 * sin(a)), .92 + i * .33, -.72, .63)
	end
end

function styles.comet(ctx)
	local pos = V(1.44, 1.43, -.75)
	local fruit = satellite(ctx, pos, 2.14, .22, -.56)
	local cf = fruit:GetPivot()
	local tail = {V(.25, .08, .11), V(.97, .21, .22), V(1.69, .63, .46), V(2.34, 1.21, .36)}
	line(fruit, cf, tail, .042, ctx.accent, Enum.Material.Neon, .13)
	line(fruit, cf * C(.01, -.18, .16), tail, .022, ctx.color, Enum.Material.Neon, .23)
	for i = 1, 3 do
		diamond(fruit, cf * C(.68 * i, .13 + i * .14, .24) * A(0, i, .19), .12, .18, .09, ctx.accent, .09)
	end
end

function styles.monolith(ctx)
	for i = -1, 1, 2 do
		local cf = C(i * 1.76, .55, -.84) * A(0, i * .32, .27 * i)
		diamond(ctx.model, cf, .51, 2.01, .38, ctx.color:Lerp(night, .48), 0, Enum.Material.Basalt)
		diamond(ctx.model, cf * C(.2, .15, -.22), .051, 1.19, .05, ctx.accent, .04)
		banana(ctx.model, cf * C(0, .86, -.37) * A(0, 0, .85), 1.04, ctx.color, ctx.accent, ctx.form, ctx.rich)
	end
end

function styles.chrysalis(ctx)
	local p = V(0, 1.1, -1.52)
	flourish(ctx, p, 2.06, ctx.color, .31)
	capsule(ctx.model, C(p + V(0, -.07, -.11)), .74, ctx.accent)
	for i = 1, 3 do
		local a = i / 3 * tau
		satellite(ctx, p + V(.8 * cos(a), .89 * sin(a), -.08), 1.05, 0, a, ctx.accent)
	end
end

function styles.prism(ctx)
	local n = 3 + ctx.variant % 2
	for i = 1, n do
		local a = i * tau / n
		local pos = V(1.69 * cos(a), .63 + .38 * sin(a * 2), 1.73 * sin(a))
		local part = satellite(ctx, pos, 1.12, .23, a * .28, ctx.color:Lerp(ctx.accent, i / n), true)
		diamond(part, part:GetPivot() * C(0, .3, 0), .22, .45, .18, ctx.accent, .37, Enum.Material.Glass)
	end
end

function styles.clockwork(ctx)
	local cf = C(0, 1.1, -1.42) * A(pi / 2, 0, 0)
	ring(ctx.model, cf, 1.49, .064, ctx.color, 12, .97, Enum.Material.Metal)
	ring(ctx.model, cf, 1.29, .023, ctx.accent, 12, .97)
	for i = 1, 12 do
		local a = i * tau / 12
		local at = cf * A(0, a, 0) * C(1.57, 0, 0)
		piece(ctx.model, at, V(.19, .12, .2), ctx.color, Enum.Material.Metal)
	end
	satellite(ctx, V(0, 1.1, -1.31), 2, .87, .3)
end

function styles.choir(ctx)
	for i = -2, 2 do
		local cf = C(i * .75, 1.23 + math.abs(i) * .31, -1.78) * A(0, i * .36, -i * .26)
		local node = satellite(ctx, cf.Position, 1.07 + math.abs(i) * .11, 0, -i * .26)
		local at = node:GetPivot()
		ball(node, at * C(0, -.35, 0), V(.26, .38, .26), ctx.accent, Enum.Material.Neon, .29)
		tube(node, at:PointToWorldSpace(V(0, -.62, 0)), at:PointToWorldSpace(V(0, -.32, 0)),
			.025, .025, ctx.color, Enum.Material.Metal)
	end
end

function styles.eclipse(ctx)
	local cf = C(0, 2.11, -1.51)
	ball(ctx.model, cf, V(2.57, 2.57, .24), ctx.color:Lerp(night, .87), Enum.Material.SmoothPlastic, .05)
	ring(ctx.model, cf * A(pi / 2, 0, .06), 1.45, .065, ctx.accent, 16)
	satellite(ctx, V(.2, 2.14, -1.32), 2.18, -.21, 1.24, ctx.color)
end

function styles.garden(ctx)
	for i = 1, 4 do
		local a = i * tau / 4
		flourish(ctx, V(1.47 * cos(a), -.57 + .22 * (i % 2), 1.47 * sin(a)),
			.76 + i * .15, ctx.color:Lerp(ctx.accent, i / 6), 0)
	end
	satellite(ctx, V(0, 1.3, -1.66), 1.79, .32, -.25)
end

function styles.mask(ctx)
	local cf = C(0, 1.35, -1.36)
	ball(ctx.model, cf, V(1.86, 1.45, .47), ctx.color:Lerp(night, .47), Enum.Material.Marble, .1)
	for i = -1, 1, 2 do
		banana(ctx.model, cf * C(i * .53, .44, -.23) * A(0, i * .16, i * 1.14), 1.24, ctx.color, ctx.accent, ctx.form, ctx.rich)
		diamond(ctx.model, cf * C(i * .37, .24, -.26) * A(0, 0, -.29 * i), .55, .13, .09, ctx.accent, .15)
	end
	banana(ctx.model, cf * C(0, -.25, -.31) * A(0, 0, .11), .92, ctx.accent, ctx.color, ctx.form, ctx.rich)
end

function styles.swarm(ctx)
	local n = ctx.small and 5 or 7
	for i = 1, n do
		local a = i * tau / n + ctx.phase
		local radius = 1.23 + i * .12
		satellite(ctx, V(cos(a) * radius, -.6 + i * .35, sin(a) * radius),
			.52 + i * .09, .49, cos(a) + .42, i % 3 == 0 and ctx.accent or ctx.color)
	end
end

function styles.archive(ctx)
	for i = -1, 1, 2 do
		local cf = C(i * 1.55, .9, -.76) * A(.18, i * .63, .37 * i)
		for j = 1, 3 do
			local at = cf * C(0, 0, j * .08)
			piece(ctx.model, at, V(.74, 1.2, .05), ctx.color:Lerp(warm, j * .15), Enum.Material.Fabric)
			tube(ctx.model, at:PointToWorldSpace(V(-.34, -.65, -.02)), at:PointToWorldSpace(V(-.34, .66, -.02)),
				.045, .045, ctx.accent, Enum.Material.Metal)
		end
		banana(ctx.model, cf * C(0, 0, -.08) * A(0, 0, .75 * i), .73, ctx.accent, ctx.color, ctx.form, ctx.rich)
	end
end

function styles.forge(ctx)
	for i = -1, 1, 2 do
		local cf = C(i * 1.57, -.36, -.76) * A(.18, -.48 * i, .28 * i)
		piece(ctx.model, cf, V(.53, .98, .52), ctx.color:Lerp(night, .49), Enum.Material.Basalt)
		ring(ctx.model, cf * C(0, .42, 0), .46, .054, ctx.accent, 6)
		satellite(ctx, cf.Position + V(0, .69, 0), 1.29, .37 * i, .81 * i)
	end
end

function styles.altar(ctx)
	local cf = C(0, -.76, -1.03)
	for i = 1, 3 do
		local p = cf * C(0, i * .13, 0)
		ring(ctx.model, p, 1.46 - i * .16, .045, i % 2 == 0 and ctx.accent or ctx.color, 8)
	end
	flourish(ctx, V(0, .18, -1.03), 2.12, ctx.color, .17)
	satellite(ctx, V(0, 1.58, -1.25), 2.1, -.29, .49)
end

local function assemble(aura, cf, reveal, small)
	local rank = math.clamp(tonumber(aura.rank) or 1, 1, 11)
	local variant = math.abs(tonumber(aura.seed) or 1)
	local ctx = {
		model = group(nil, C(), aura.name or "Peel aura"),
		color = aura.color or warm,
		accent = aura.accent or Color3.fromRGB(238, 172, 76),
		rank = rank, variant = variant, form = variant % 6,
		phase = (variant % 101) / 101 * tau,
		movers = {},
		rich = not reveal and not small,
		small = small,
	}
	local name = aura.style or "orbit"
	local build = styles[name] or styles.orbit
	build(ctx)
	-- A signature varies the spacing, accent placement and orbit of otherwise related designs.
	local n = (ctx.variant % 4) + 1
	for i = 1, n do
		local a = ctx.phase + i * tau / n
		local r = 1.14 + ctx.rank * .089 + .2 * (i % 2)
		local cfMark = C(cos(a) * r, -.83 + i * .13 + rank * .029, sin(a) * r) * A(0, a, pi / 4)
		diamond(ctx.model, cfMark, .081 + .004 * rank, .13 + .012 * rank, .074, ctx.accent, .25)
	end
	if rank > 2 and not small and not reveal then
		emitter(ctx.model.PrimaryPart, ctx.color, ctx.accent, rank, name, ctx.variant)
	end
	if rank >= 6 and not small and not reveal then
		local light = Instance.new("PointLight")
		light.Color = ctx.accent
		light.Brightness = .44 + rank * .04
		light.Range = math.min(13, 3 + rank * .69)
		light.Shadows = false
		light.Parent = ctx.model.PrimaryPart
	end
	ctx.model:PivotTo(cf)
	return ctx
end

local function pose(ctx, base, t, reduced)
	local spin = reduced and 0 or t * (.28 + .014 * ctx.rank)
	local hover = reduced and 0 or sin(t * 1.9 + ctx.phase) * .16
	local cf = base * C(0, hover, 0) * A(0, spin, 0)
	ctx.model:PivotTo(cf)
	if not reduced then
		for _, mover in ipairs(ctx.movers) do
			local w = math.sin(t * (1.65 + math.abs(mover.speed)) + mover.phase)
			local anchor = mover.anchor
			-- Orbit the fruit without ever moving its individual peel facets out of alignment.
			local turn = CFrame.Angles(0, t * mover.speed * .42, 0)
			mover.model:PivotTo(cf * turn * anchor * C(0, mover.sway * w, 0) * A(0, t * mover.speed * .18, mover.tilt * w))
		end
	end
end

local reveals = {}
local renderConnection
local updates
local function ensureAnimation()
	if renderConnection then
		return
	end
	local elapsed = 0
	renderConnection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / 27 then
			return
		end
		elapsed = 0
		local now = os.clock()
		for model, reveal in pairs(reveals) do
			if not model.Parent then
				reveals[model] = nil
			else
				pose(reveal.ctx, reveal.cf, now - reveal.began, false)
			end
		end
		if updates then
			updates(now)
		end
	end)
end

function AuraArt.reveal(aura, cf, parent)
	local ctx = assemble(aura, cf, true, false)
	ctx.model.Parent = parent
	reveals[ctx.model] = {ctx = ctx, cf = cf, began = os.clock()}
	ensureAnimation()
	return ctx.model
end

function AuraArt.display(aura, cf, parent)
	local rank = math.clamp(tonumber(aura.rank) or 1, 1, 11)
	local seed = math.abs(tonumber(aura.seed) or 1)
	local color, accent = aura.color or warm, aura.accent or bronze
	local model = group(parent, cf, aura.name or "Curved fruit")
	banana(model, cf * A(.16, -.22, .44), .78 + rank * .032, color, accent, seed % 6, false, aura.style == "ghost")
	if rank >= 5 then
		ring(model, cf * C(0, -.31, 0), .48, .022, accent, 8, .81)
	end
	if rank >= 9 then
		ring(model, cf * A(pi / 2, 0, .11), .56, .018, color, 9, 1)
	end
	return model
end

local gearShape = {
	FortuneRing = "ring", fortune_ring = "ring", ring = "ring",
	CelestialCrown = "crown", celestial_crown = "crown", crown = "crown",
	VoidPendant = "pendant", void_pendant = "pendant", pendant = "pendant",
	AncientHourglass = "hourglass", ancient_hourglass = "hourglass", hourglass = "hourglass",
	DivineNecklace = "necklace", divine_necklace = "necklace", necklace = "necklace",
}
local function weldAdornment(model, character, target)
	model:PivotTo(target.CFrame)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = target
			weld.Part1 = part
			weld.Parent = part
		end
	end
	model.Parent = character
	return model
end

local function gear(character, key)
	local shape = gearShape[key]
	if not shape then
		return
	end
	local head = character:FindFirstChild("Head")
	local right = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local target = shape == "crown" and head or (shape == "ring" and right or torso)
	if not target or not target:IsA("BasePart") then
		return
	end
	local model = group(nil, C(), "Equipped " .. shape)
	local glow = Color3.fromRGB(255, 186, 72)
	if shape == "crown" then
		local h = C(0, head.Size.Y * .59, 0)
		ring(model, h, head.Size.X * .49, .038, warm, 10, .91, Enum.Material.Metal)
		for i = 1, 5 do
			local angle = i * tau / 5
			banana(model, h * A(0, angle, 0) * C(0, .15, head.Size.X * .39) * A(0, pi / 2, .86),
				.47, glow, warm, i % 4, false)
		end
	elseif shape == "ring" then
		local cf = C(0, -right.Size.Y * .32, 0)
		ring(model, cf, right.Size.X * .53, .037, glow, 8, .94, Enum.Material.Metal)
		banana(model, cf * C(0, .08, -.27) * A(0, 0, .61), .38, warm, glow, 2, false)
	elseif shape == "hourglass" then
		local cf = C(-.7, -.38, -.26) * A(0, 0, -.28)
		diamond(model, cf * C(0, .16, 0), .29, .27, .14, glow, .28, Enum.Material.Glass)
		diamond(model, cf * C(0, -.16, 0), .29, .27, .14, glow, .28, Enum.Material.Glass)
		for i = -1, 1, 2 do
			ring(model, cf * C(0, i * .32, 0), .21, .04, warm, 8, 1, Enum.Material.Metal)
		end
		banana(model, cf, .35, glow, warm, 1, false)
	else
		local col = shape == "pendant" and Color3.fromRGB(146, 123, 227) or glow
		local z = -torso.Size.Z * .54
		line(model, C(0, .12, z), {V(-.44, .49, 0), V(-.18, .24, -.06), V(0, .18, -.11), V(.18, .24, -.06), V(.44, .49, 0)},
			.032, warm, Enum.Material.Metal, 0)
		banana(model, C(0, .21, z - .13) * A(0, 0, .77), .58, col, warm, 4, false)
	end
	return weldAdornment(model, character, target)
end

local cosmeticLooks = {
	amber_filament = {"trail", Color3.fromRGB(255, 183, 66)},
	dusk_halo = {"halo", Color3.fromRGB(180, 122, 255)},
	orchard_banner = {"banner", Color3.fromRGB(236, 209, 119)},
	botanist_lantern = {"lantern", Color3.fromRGB(105, 227, 174)},
	zenith_halo = {"halo", Color3.fromRGB(255, 241, 195)},
	founders_banner = {"banner", Color3.fromRGB(252, 149, 100)},
	aurora_trail = {"trail", Color3.fromRGB(112, 224, 253)},
	nightglass_halo = {"halo", Color3.fromRGB(162, 176, 255)},
	forest_signal = {"lantern", Color3.fromRGB(108, 255, 173)},
}
local function cosmetic(character, key)
	local look = cosmeticLooks[key]
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not look or not torso or not torso:IsA("BasePart") then
		return
	end
	local style, color = look[1], look[2]
	local model = group(nil, C(), "Equipped " .. style)
	local back = torso.Size.Z * .58
	if style == "trail" then
		local from = Instance.new("Attachment")
		from.Position = V(-.43, .22, back)
		from.Parent = model.PrimaryPart
		local to = Instance.new("Attachment")
		to.Position = V(.43, -.34, back)
		to.Parent = model.PrimaryPart
		local trail = Instance.new("Trail")
		trail.Attachment0 = from
		trail.Attachment1 = to
		trail.Color = ColorSequence.new(color, color:Lerp(warm, .45))
		trail.LightEmission = .85
		trail.MinLength = .13
		trail.Lifetime = .49
		trail.Transparency = NumberSequence.new(.29, 1)
		trail.WidthScale = NumberSequence.new(1, .13)
		trail.Parent = model.PrimaryPart
	elseif style == "halo" then
		local height = C(0, .98, back + .12) * A(.29, 0, 0)
		ring(model, height, .89, .032, color, 12, .87)
		local jewel = V(0, .18, -.68)
		banana(model, height * C(jewel) * A(0, 0, .29), .42, color, warm, 2, false)
	elseif style == "banner" then
		local at = C(0, .41, back + .10)
		piece(model, at, V(.95, 1.19, .07), color:Lerp(night, .73), Enum.Material.Fabric)
		tube(model, V(-.59, 1.02, back + .09), V(.59, 1.02, back + .09), .047, .047, color, Enum.Material.Metal)
		banana(model, at * C(0, .13, .07) * A(0, 0, .79), .68, color, warm, 3, false)
		diamond(model, at * C(0, -.31, .08), .092, .16, .05, warm, .11)
	else
		local at = C(.91, -.24, back * .53)
		capsule(model, at, .43, color)
		ring(model, at * C(0, .31, 0), .22, .043, color, 8, 1, Enum.Material.Metal)
		banana(model, at * C(0, .04, 0) * A(0, 0, .4), .51, warm, color, 1, false)
	end
	return weldAdornment(model, character, torso)
end

local function title(character, text)
	local head = character:FindFirstChild("Head")
	if not head or type(text) ~= "string" or #text == 0 then
		return
	end
	local sign = Instance.new("BillboardGui")
	sign.Name = "Earned Banana Title"
	sign.Adornee = head
	sign.Size = UDim2.fromOffset(168, 22)
	sign.StudsOffset = V(0, 2.2, 0)
	sign.MaxDistance = 52
	sign.AlwaysOnTop = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = warm
	label.TextStrokeColor3 = night
	label.TextStrokeTransparency = .46
	label.TextSize = 13
	label.Font = Enum.Font.GothamMedium
	label.Text = text
	label.Parent = sign
	sign.Parent = character
	return sign
end

local function entryFor(catalog, id)
	if type(catalog) ~= "table" or id == "" then
		return nil
	end
	local dict = catalog.byId or catalog.ById
	if type(dict) == "table" then
		return dict[id]
	end
	if type(catalog.get) == "function" then
		return catalog.get(id)
	elseif type(catalog.Get) == "function" then
		return catalog.Get(id)
	end
	local direct = catalog[id]
	return type(direct) == "table" and direct or nil
end

function AuraArt.start(catalog, settingsGetter)
	local tracked = {}
	local localPlayer = Players.LocalPlayer
	local scanAt = 0
	local opts = {}
	local folder = Instance.new("Folder")
	folder.Name = "Local Peelforms"
	folder.Parent = workspace
	updates = function(now)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		if now >= scanAt then
			scanAt = now + .26
			local settings = settingsGetter and settingsGetter()
			opts = type(settings) == "table" and settings or {reducedFx = settings == true}
			local candidates = {}
			local low = opts.reducedFx or opts.effectsQuality == "Low"
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local current = tracked[player]
				local radius = low and 69 or 107
				local distance = root and (root.CFrame.Position - camera.CFrame.Position).Magnitude
				if root and (player == localPlayer or (not opts.hideOtherAuras and distance < radius + (current and 11 or 0))) then
					table.insert(candidates, {player = player, character = character, root = root, distance = distance})
				end
			end
			table.sort(candidates, function(a, b)
				local da = a.player == localPlayer and -1 or a.distance
				local db = b.player == localPlayer and -1 or b.distance
				return da < db
			end)
			local active = {}
			for i = 1, math.min(#candidates, low and 4 or 7) do
				local entry = candidates[i]
				local player, character = entry.player, entry.character
				local id = character:GetAttribute("BananaAura") or player:GetAttribute("BananaAura") or ""
				local key = character:GetAttribute("BananaGear") or player:GetAttribute("BananaGear") or ""
				local cosmeticKey = character:GetAttribute("BananaCosmetic") or player:GetAttribute("BananaCosmetic") or ""
				local titleKey = character:GetAttribute("BananaTitle") or player:GetAttribute("BananaTitle") or ""
				local current = tracked[player]
				local small = low or (player ~= localPlayer and entry.distance > 47)
				if current and (current.character ~= character or current.id ~= id or current.small ~= small) then
					if current.ctx then
						current.ctx.model:Destroy()
					end
					if current.gear then current.gear:Destroy() end
					if current.cosmetic then current.cosmetic:Destroy() end
					if current.title then current.title:Destroy() end
					current = nil
				end
				if not current then
					local info = entryFor(catalog, id)
					local ctx = info and assemble(info, C(entry.root.CFrame.Position), false, small) or nil
					if ctx then
						ctx.model.Parent = folder
					end
					current = {root = entry.root, character = character, id = id, ctx = ctx, small = small}
					tracked[player] = current
				end
				if current.gearKey ~= key then
					if current.gear then
						current.gear:Destroy()
					end
					current.gear = gear(character, key)
					current.gearKey = key
				end
				if current.cosmeticKey ~= cosmeticKey then
					if current.cosmetic then current.cosmetic:Destroy() end
					current.cosmetic = cosmetic(character, cosmeticKey)
					current.cosmeticKey = cosmeticKey
				end
				if current.titleKey ~= titleKey then
					if current.title then current.title:Destroy() end
					current.title = title(character, titleKey)
					current.titleKey = titleKey
				end
				current.poseInterval = player == localPlayer and (low and .066 or 0) or (small and .114 or .058)
				active[player] = true
			end
			for player, entry in pairs(tracked) do
				if not active[player] then
					if entry.ctx then
						entry.ctx.model:Destroy()
					end
					if entry.gear then entry.gear:Destroy() end
					if entry.cosmetic then entry.cosmetic:Destroy() end
					if entry.title then entry.title:Destroy() end
					tracked[player] = nil
				end
			end
		end
		for _, current in pairs(tracked) do
			if current.ctx and current.root.Parent and now >= (current.nextPose or 0) then
				current.nextPose = now + current.poseInterval
				local yaw = opts.reducedFx and select(2, current.root.CFrame:ToOrientation()) or 0
				pose(current.ctx, C(current.root.CFrame.Position) * A(0, yaw, 0), now, opts.reducedFx)
			end
		end
	end
	ensureAnimation()
end

return AuraArt

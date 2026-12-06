local TweenService = game:GetService("TweenService")

local Skin = {}

Skin.colors = {
	Ink = Color3.fromRGB(14, 14, 23),
	Panel = Color3.fromRGB(24, 24, 37),
	Inset = Color3.fromRGB(32, 32, 48),
	Elevated = Color3.fromRGB(41, 41, 59),
	Line = Color3.fromRGB(66, 62, 78),
	Text = Color3.fromRGB(250, 246, 233),
	Muted = Color3.fromRGB(183, 180, 197),
	Quiet = Color3.fromRGB(149, 146, 165),
	Gold = Color3.fromRGB(251, 208, 110),
	Pale = Color3.fromRGB(255, 231, 153),
	Teal = Color3.fromRGB(128, 223, 196),
	Rose = Color3.fromRGB(250, 157, 166),
	Lavender = Color3.fromRGB(195, 176, 255),
}

Skin.font = Enum.Font.Gotham
Skin.medium = Enum.Font.GothamMedium
Skin.bold = Enum.Font.GothamBold
Skin.heading = Enum.Font.Garamond

function Skin.create(className, parent, properties)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

function Skin.corner(parent, radius)
	return Skin.create("UICorner", parent, {CornerRadius = UDim.new(0, radius or 12)})
end

function Skin.stroke(parent, color, transparency, thickness)
	return Skin.create("UIStroke", parent, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = color or Skin.colors.Line,
		Transparency = transparency or 0,
		Thickness = thickness or 1,
	})
end

function Skin.gradient(parent, first, last, rotation)
	return Skin.create("UIGradient", parent, {
		Color = ColorSequence.new(first, last),
		Rotation = rotation or 90,
	})
end

function Skin.frame(parent, size, position, color, radius, transparency)
	local frame = Skin.create("Frame", parent, {
		BackgroundColor3 = color or Skin.colors.Panel,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		Position = position or UDim2.fromScale(0, 0),
		Size = size or UDim2.fromScale(1, 1),
	})
	if radius then
		Skin.corner(frame, radius)
	end
	return frame
end

function Skin.text(parent, value, size, properties)
	local label = Skin.create("TextLabel", parent, {
		BackgroundTransparency = 1,
		Text = value or "",
		TextSize = size or 14,
		Font = Skin.font,
		TextColor3 = Skin.colors.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.fromScale(1, 1),
	})
	for key, setting in pairs(properties or {}) do
		label[key] = setting
	end
	return label
end

local function colorTween(object, target)
	TweenService:Create(object, TweenInfo.new(0.13, Enum.EasingStyle.Quad), {BackgroundColor3 = target}):Play()
end

function Skin.button(parent, value, callback, options)
	options = options or {}
	local colors = Skin.colors
	local normal = options.color or (options.primary and colors.Gold or colors.Elevated)
	local button = Skin.create("TextButton", parent, {
		AutoButtonColor = false,
		BackgroundColor3 = normal,
		BorderSizePixel = 0,
		Font = options.font or Skin.bold,
		Selectable = true,
		Text = value,
		TextSize = options.textSize or 13,
		TextColor3 = options.textColor or (options.primary and colors.Ink or colors.Text),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = options.size or UDim2.fromOffset(124, 42),
		Position = options.position or UDim2.fromOffset(0, 0),
	})
	Skin.corner(button, options.radius or 9)
	if not options.primary then
		Skin.stroke(button, options.strokeColor, options.strokeTransparency or 0.42)
	end
	button.MouseEnter:Connect(function()
		if button.Active then
			colorTween(button, normal:Lerp(Color3.new(1, 1, 1), 0.12))
		end
	end)
	button.MouseLeave:Connect(function()
		colorTween(button, normal)
	end)
	if callback then
		button.Activated:Connect(function()
			if button.Active then
				if Skin.onActivate then
					Skin.onActivate()
				end
				callback(button)
			end
		end)
	end
	return button
end

function Skin.list(parent, padding, horizontal)
	return Skin.create("UIListLayout", parent, {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, padding or 8),
	})
end

function Skin.padding(parent, x, y)
	return Skin.create("UIPadding", parent, {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y or x),
		PaddingBottom = UDim.new(0, y or x),
	})
end

function Skin.input(parent, placeholder, options)
	options = options or {}
	local box = Skin.create("TextBox", parent, {
		BackgroundColor3 = Skin.colors.Ink,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Skin.medium,
		TextSize = 14,
		PlaceholderColor3 = Skin.colors.Quiet,
		PlaceholderText = placeholder,
		TextColor3 = Skin.colors.Text,
		Text = options.text or "",
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = options.size or UDim2.new(1, 0, 0, 40),
		Position = options.position or UDim2.fromOffset(0, 0),
	})
	Skin.corner(box, 8)
	Skin.stroke(box, Skin.colors.Line, 0.16)
	Skin.padding(box, 12, 0)
	return box
end

function Skin.number(value)
	if type(value) ~= "number" then
		return "—"
	end
	local str = string.format("%.0f", value)
	local sign, digits = string.match(str, "^([%-]?)(%d+)$")
	if not digits then
		return str
	end
	local reversed = string.reverse(digits):gsub("(%d%d%d)", "%1,")
	return sign .. string.reverse(reversed):gsub("^,", "")
end

function Skin.odds(value)
	if type(value) ~= "number" or value <= 0 then
		return "Outside current pool"
	end
	if value < 10 then
		return "1 in " .. string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", "")
	end
	return "1 in " .. Skin.number(value)
end

function Skin.duration(seconds)
	seconds = math.max(0, math.ceil(seconds or 0))
	if seconds >= 60 then
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	return string.format("%ds", seconds)
end

function Skin.date(value)
	if type(value) ~= "number" or value < 1 then
		return "—"
	end
	return os.date("!%d %b %Y", value)
end

return Skin

--!nonstrict
-- Icons: asset-free vector icons (drawn from Frames), glyph fallbacks, and user-registered image icons.
-- Icon names: "close" "minimize" "plus" "check" "search" "chevron-down|up|left|right" "dot"
-- plus a glyph set (home, settings, star, ...). Unknown names fall back to the first letter.
-- Register sprite sheets or single images:  Library:RegisterIcon("sword", { Image = "rbxassetid://...",
--   RectOffset = Vector2.new(0, 0), RectSize = Vector2.new(48, 48) })
local Import = ...
local Util = Import("Util")

local Icons = {}
Icons.__index = Icons

local GLYPHS = {
	home = "⌂", settings = "⚙", star = "★", heart = "♥", info = "ℹ", warning = "⚠", error = "✖", success = "✔",
	user = "☺", list = "☰", menu = "☰", keyboard = "⌨", bolt = "⚡", target = "◎", eye = "◉", palette = "◐",
	code = "⌘", folder = "▤", cube = "◆", bell = "♪", save = "▼", download = "▼", upload = "▲", play = "▶",
	lock = "■", flag = "⚑", sword = "⚔", globe = "◍", wrench = "⚒", save2 = "◼",
}

local function thick(size)
	return math.max(2, math.floor(size / 8 + 0.5))
end

local function bar(theme, parent, token, w, h, x, y, rot)
	local f = Util.make("Frame", {
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.new(0.5, x, 0.5, y),
		Rotation = rot or 0,
		Parent = parent,
	})
	Util.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
	theme:Bind(f, { BackgroundColor3 = token })
	return f
end

local V = {}

V.close = function(theme, p, s, tok)
	local th = thick(s)
	bar(theme, p, tok, s * 0.95, th, 0, 0, 45)
	bar(theme, p, tok, s * 0.95, th, 0, 0, -45)
end

V.minimize = function(theme, p, s, tok)
	bar(theme, p, tok, s * 0.8, thick(s), 0, 0, 0)
end

V.plus = function(theme, p, s, tok)
	local th = thick(s)
	bar(theme, p, tok, s * 0.8, th, 0, 0, 0)
	bar(theme, p, tok, th, s * 0.8, 0, 0, 0)
end

V.check = function(theme, p, s, tok)
	local th = thick(s)
	bar(theme, p, tok, s * 0.36 + th, th, -0.225 * s, 0.175 * s, 45)
	bar(theme, p, tok, s * 0.78 + th, th, 0.15 * s, 0, -50)
end

V.chevron = function(theme, p, s, tok)
	local th = thick(s)
	bar(theme, p, tok, s * 0.42 + th, th, -0.15 * s, 0.03 * s, 45)
	bar(theme, p, tok, s * 0.42 + th, th, 0.15 * s, 0.03 * s, -45)
end

V["chevron-down"] = V.chevron
V["chevron-up"] = function(theme, p, s, tok)
	V.chevron(theme, p, s, tok)
	p.Rotation = 180
end
V["chevron-left"] = function(theme, p, s, tok)
	V.chevron(theme, p, s, tok)
	p.Rotation = 90
end
V["chevron-right"] = function(theme, p, s, tok)
	V.chevron(theme, p, s, tok)
	p.Rotation = -90
end

V.search = function(theme, p, s, tok)
	local th = thick(s)
	local ring = Util.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(s * 0.62, s * 0.62),
		Position = UDim2.new(0.5, -0.1 * s, 0.5, -0.1 * s),
		Parent = p,
	})
	Util.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
	local stroke = Util.make("UIStroke", { Thickness = th, Parent = ring })
	theme:Bind(stroke, { Color = tok })
	bar(theme, p, tok, s * 0.34, th, 0.3 * s, 0.3 * s, 45)
end

V.dot = function(theme, p, s, tok)
	local d = bar(theme, p, tok, s * 0.4, s * 0.4, 0, 0, 0)
	return d
end

function Icons.new(theme)
	return setmetatable({ Theme = theme, _registry = {} }, Icons)
end

function Icons:Register(name, spec)
	assert(type(name) == "string" and type(spec) == "table" and spec.Image, "Icons:Register(name, { Image = ... })")
	self._registry[name:lower()] = spec
end

-- Returns a transparent holder Frame (size x size) containing the icon.
function Icons:Create(name, size, parent, token, props)
	token = token or "Text"
	local theme = self.Theme
	local holder = Util.make("Frame", {
		Name = "Icon",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size),
		Parent = parent,
	})
	if props then
		for k, v in props do
			holder[k] = v
		end
	end
	local key = tostring(name or ""):lower()
	local reg = self._registry[key]
	local isAsset = (type(name) == "string" and name:match("^rbx")) or type(name) == "number"
	if reg or isAsset then
		local img = Util.make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = reg and reg.Image or (type(name) == "number" and "rbxassetid://" .. name or name),
			Parent = holder,
		})
		if reg and reg.RectSize then
			img.ImageRectOffset = reg.RectOffset or Vector2.zero
			img.ImageRectSize = reg.RectSize
		end
		theme:Bind(img, { ImageColor3 = token })
	elseif V[key] then
		V[key](theme, holder, size, token)
	else
		local glyph = GLYPHS[key] or (key ~= "" and key:sub(1, 1):upper()) or "●"
		local label = Util.make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = glyph,
			TextSize = math.floor(size * 0.95),
			Parent = holder,
		})
		theme:Bind(label, { TextColor3 = token, Font = "FontBold" })
	end
	return holder
end

-- Re-points every color binding inside an icon to a new token (or resolver function).
function Icons:SetToken(holder, token, duration)
	local theme = self.Theme
	local function retarget(inst)
		local map = theme._bindings[inst]
		if not map then
			return
		end
		for _, key in { "BackgroundColor3", "TextColor3", "ImageColor3", "Color" } do
			if map[key] ~= nil then
				map[key] = token
			end
		end
		theme:Update(inst, duration or 0)
	end
	retarget(holder)
	for _, d in holder:GetDescendants() do
		retarget(d)
	end
end

return Icons

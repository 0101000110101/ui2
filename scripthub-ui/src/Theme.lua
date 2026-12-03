--!nonstrict
-- Theme: token palette + live bindings. Every themed instance is registered with Theme:Bind and
-- re-evaluated whenever the theme changes, so switching themes updates the whole UI in place.
local Import = ...
local Util = Import("Util")

local rgb = Color3.fromRGB

local Theme = {}
Theme.__index = Theme

Theme.Palette = {
	"Background", "Panel", "Surface", "SurfaceHover", "SurfaceActive", "Border",
	"Accent", "AccentText", "Text", "TextDim", "Success", "Warning", "Error", "Info",
}

Theme.Fonts = {
	"Gotham", "GothamMedium", "SourceSans", "Ubuntu", "Roboto", "Nunito", "Arimo", "BuilderSans",
	"JosefinSans", "TitilliumWeb", "Code", "RobotoMono",
}

local BOLD = {
	Gotham = "GothamBold", GothamMedium = "GothamBold", SourceSans = "SourceSansBold",
	Arimo = "ArimoBold", BuilderSans = "BuilderSansBold",
}

local function preset(p)
	local base = {
		Radius = 6, TextSize = 13, Font = "Gotham", FontBold = "GothamBold", FontMono = "Code", Transparency = 0,
		Success = rgb(80, 200, 120), Warning = rgb(240, 180, 60), Error = rgb(235, 85, 85), Info = rgb(80, 150, 240),
	}
	for k, v in p do
		base[k] = v
	end
	return base
end

Theme.Presets = {
	Dark = preset({
		Background = rgb(28, 29, 35), Panel = rgb(34, 35, 43), Surface = rgb(42, 43, 53),
		SurfaceHover = rgb(50, 52, 64), SurfaceActive = rgb(60, 62, 76), Border = rgb(56, 58, 70),
		Accent = rgb(110, 222, 130), AccentText = rgb(12, 28, 18), Text = rgb(236, 237, 243), TextDim = rgb(140, 144, 158),
	}),
	Light = preset({
		Background = rgb(244, 245, 248), Panel = rgb(234, 236, 241), Surface = rgb(255, 255, 255),
		SurfaceHover = rgb(240, 242, 246), SurfaceActive = rgb(226, 230, 238), Border = rgb(208, 212, 222),
		Accent = rgb(70, 110, 240), AccentText = rgb(255, 255, 255), Text = rgb(28, 30, 38), TextDim = rgb(104, 110, 126),
		Success = rgb(30, 160, 80), Warning = rgb(200, 130, 10), Error = rgb(210, 55, 55), Info = rgb(40, 110, 220),
	}),
	Midnight = preset({
		Background = rgb(13, 15, 24), Panel = rgb(17, 20, 32), Surface = rgb(23, 27, 43),
		SurfaceHover = rgb(30, 35, 56), SurfaceActive = rgb(38, 44, 70), Border = rgb(38, 44, 68),
		Accent = rgb(74, 128, 255), AccentText = rgb(255, 255, 255), Text = rgb(226, 232, 248), TextDim = rgb(122, 132, 165),
	}),
	AMOLED = preset({
		Background = rgb(0, 0, 0), Panel = rgb(8, 8, 8), Surface = rgb(17, 17, 17),
		SurfaceHover = rgb(27, 27, 27), SurfaceActive = rgb(38, 38, 38), Border = rgb(42, 42, 42),
		Accent = rgb(0, 214, 255), AccentText = rgb(0, 0, 0), Text = rgb(245, 245, 245), TextDim = rgb(130, 130, 130),
		Radius = 4,
	}),
	Purple = preset({
		Background = rgb(20, 19, 24), Panel = rgb(26, 25, 32), Surface = rgb(34, 32, 42),
		SurfaceHover = rgb(44, 42, 56), SurfaceActive = rgb(54, 50, 72), Border = rgb(60, 56, 76),
		Accent = rgb(204, 190, 255), AccentText = rgb(30, 20, 60), Text = rgb(232, 230, 240), TextDim = rgb(150, 146, 170),
		Radius = 10,
	}),
}
Theme.Presets.Custom = Util.copy(Theme.Presets.Dark)
Theme.Order = { "Dark", "Light", "Midnight", "AMOLED", "Purple", "Custom" }

function Theme.new(name)
	local self = setmetatable({
		Presets = Util.copy(Theme.Presets),
		Values = {},
		Name = "Dark",
		Animations = true,
		Changed = Util.Signal.new(),
		_bindings = {},
		_initial = name or "Dark",
	}, Theme)
	if not self:Set(self._initial, true) then
		self._initial = "Dark"
		self:Set("Dark", true)
	end
	return self
end

function Theme:List()
	local out = {}
	for _, n in Theme.Order do
		out[#out + 1] = n
	end
	local extra = {}
	for n in self.Presets do
		if not table.find(Theme.Order, n) then
			extra[#extra + 1] = n
		end
	end
	table.sort(extra)
	for _, n in extra do
		out[#out + 1] = n
	end
	return out
end

-- Registers (or replaces) a named theme. Missing keys fall back to Dark.
function Theme:Register(name, tokens)
	assert(type(name) == "string" and type(tokens) == "table", "Theme:Register(name, tokens)")
	local vals = Util.copy(self.Presets.Dark)
	for k, v in tokens do
		if vals[k] ~= nil and typeof(vals[k]) == typeof(v) then
			vals[k] = v
		end
	end
	self.Presets[name] = vals
	if self.Name == name then
		self:Set(name, true)
	end
end

function Theme:Get(token)
	if token == "Font" or token == "FontBold" or token == "FontMono" then
		local ok, font = pcall(function()
			return Enum.Font[self.Values[token]]
		end)
		return ok and font or Enum.Font.Gotham
	end
	return self.Values[token]
end

function Theme:Set(name, silent)
	local preset = self.Presets[name]
	if not preset then
		warn(("[Library] unknown theme %q"):format(tostring(name)))
		return false
	end
	self.Name = name
	self.Values = Util.copy(preset)
	self:Refresh()
	if not silent then
		self.Changed:Fire(name)
	end
	return true
end

-- Changing any token turns the active theme into "Custom" (the edited copy).
function Theme:SetValue(token, value)
	local cur = self.Values[token]
	if cur == nil or typeof(cur) ~= typeof(value) then
		warn(("[Library] invalid theme value for %q"):format(tostring(token)))
		return false
	end
	self.Values[token] = value
	if token == "Font" then
		self.Values.FontBold = BOLD[value] or value
	end
	self.Presets.Custom = Util.copy(self.Values)
	self.Name = "Custom"
	self:Refresh()
	self.Changed:Fire("Custom")
	return true
end

function Theme:_resolve(v)
	if type(v) == "string" then
		return self:Get(v)
	elseif type(v) == "function" then
		return v(self)
	end
	return v
end

function Theme:Bind(inst, map)
	local existing = self._bindings[inst]
	if existing then
		for k, v in map do
			existing[k] = v
		end
	else
		self._bindings[inst] = Util.merge({}, map)
		local bindings = self._bindings
		inst.Destroying:Once(function()
			bindings[inst] = nil
		end)
	end
	for k, v in map do
		inst[k] = self:_resolve(v)
	end
	return inst
end

function Theme:Unbind(inst)
	self._bindings[inst] = nil
end

-- Re-evaluates one instance's bindings, optionally tweening numbers and colors.
function Theme:Update(inst, duration)
	local map = self._bindings[inst]
	if not map then
		return
	end
	local goal, tweenable = {}, {}
	for k, v in map do
		local value = self:_resolve(v)
		local t = typeof(value)
		if duration and duration > 0 and self.Animations and (t == "Color3" or t == "number") then
			tweenable[k] = value
		else
			goal[k] = value
		end
	end
	for k, v in goal do
		inst[k] = v
	end
	if next(tweenable) then
		Util.tween(inst, tweenable, duration)
	end
end

function Theme:Refresh()
	for inst, map in self._bindings do
		for k, v in map do
			inst[k] = self:_resolve(v)
		end
	end
end

function Theme:Export()
	local out = { Name = self.Name, Values = {} }
	for k, v in self.Values do
		out.Values[k] = typeof(v) == "Color3" and Util.toHex(v) or v
	end
	return out
end

function Theme:Import(data)
	if type(data) ~= "table" or type(data.Values) ~= "table" then
		return false, "invalid theme data"
	end
	local vals = Util.copy(self.Presets.Dark)
	for k, v in data.Values do
		local cur = vals[k]
		if typeof(cur) == "Color3" then
			local c = Util.fromHex(v)
			if c then
				vals[k] = c
			end
		elseif cur ~= nil and type(cur) == type(v) then
			vals[k] = v
		end
	end
	local name = data.Name
	if type(name) == "string" and name ~= "Custom" and self.Presets[name] then
		self:Set(name)
	else
		self.Presets.Custom = vals
		self:Set("Custom")
	end
	return true
end

function Theme:Reset()
	self:Set(self._initial)
end

function Theme:Destroy()
	self._bindings = {}
	self.Changed:Destroy()
end

return Theme

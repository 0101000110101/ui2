--!nonstrict
-- Slider: Min/Max/Increment, live value box (editable), mouse + touch drag.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")

local Slider = {}

function Slider.new(ctx, section, opts)
	Kit.expect("Slider", opts, {
		Name = "string", Description = "string", Min = "number", Max = "number", Default = "number",
		Increment = "number", Suffix = "string", Decimals = "number", Callback = "function",
	})
	local theme = ctx.Theme
	local min, max = opts.Min or 0, opts.Max or 100
	if min >= max then
		error("[Library] Slider: Min must be lower than Max", 2)
	end
	local inc = (opts.Increment and opts.Increment > 0) and opts.Increment or 1
	local decimals = opts.Decimals or Util.decimals(inc)
	local suffix = opts.Suffix or ""
	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local h = hasDesc and 70 or 54
	local frame, title, desc = Kit.row(ctx, opts, { Height = h, ControlWidth = 70, TitleY = 9 })
	local obj = Kit.component(ctx, section, "Slider", opts, frame)

	local box = Kit.text(ctx, frame, {
		Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(62, 22),
		TextXAlignment = Enum.TextXAlignment.Center, ClearTextOnFocus = false, BorderSizePixel = 0,
		TextEditable = opts.ShowInput ~= false,
	}, "Text", "monoSmall", "TextBox")
	theme:Bind(box, { BackgroundColor3 = "Background" })
	Kit.corner(ctx, box, -3)
	local boxStroke = Kit.stroke(ctx, box, "Border")

	local hitArea = Util.make("Frame", {
		Name = "Track", BackgroundTransparency = 1, Active = true, Position = UDim2.new(0, 12, 0, h - 26),
		Size = UDim2.new(1, -24, 0, 20), Parent = frame,
	})
	local rail = Util.make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 4), Parent = hitArea,
	})
	Kit.pill(rail)
	theme:Bind(rail, { BackgroundColor3 = "SurfaceActive" })
	local fill = Util.make("Frame", { BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = rail })
	Kit.pill(fill)
	theme:Bind(fill, { BackgroundColor3 = "Accent" })
	local knob = Util.make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(12, 12), Parent = rail,
	})
	Kit.pill(knob)
	theme:Bind(knob, { BackgroundColor3 = "Accent" })

	local value
	local function display(v)
		box.Text = Util.fmt(v, decimals) .. suffix
	end
	local function visual(v, dur)
		local a = (v - min) / (max - min)
		ctx:Tween(fill, { Size = UDim2.fromScale(a, 1) }, dur)
		ctx:Tween(knob, { Position = UDim2.fromScale(a, 0.5) }, dur)
		display(v)
	end
	local function set(v, silent, dur)
		v = math.clamp(Util.snap(v, inc, min), min, max)
		local changed = v ~= value
		value = v
		visual(v, dur or 0.12)
		if changed and not silent then
			obj:Emit(v)
		end
	end

	local function fromInput(input)
		local x = input.Position.X
		local a = math.clamp((x - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
		set(min + a * (max - min), false, 0.04)
	end
	Util.bindDrag(obj._janitor, hitArea, {
		Scroll = section.Scroll,
		Began = function(input)
			if obj._disabled then
				return
			end
			ctx:Tween(knob, { Size = UDim2.fromOffset(15, 15) }, 0.1)
			fromInput(input)
		end,
		Moved = function(input)
			if not obj._disabled then
				fromInput(input)
			end
		end,
		Ended = function()
			ctx:Tween(knob, { Size = UDim2.fromOffset(12, 12) }, 0.1)
		end,
	})
	obj._janitor:Connect(box.Focused, function()
		theme:Bind(boxStroke, { Color = "Accent" })
		theme:Update(boxStroke, ctx:Dur(0.1))
		box.Text = Util.fmt(value, decimals)
	end)
	obj._janitor:Connect(box.FocusLost, function()
		theme:Bind(boxStroke, { Color = "Border" })
		theme:Update(boxStroke, ctx:Dur(0.1))
		local n = tonumber((box.Text:gsub("[^%d%.%-eE]", "")))
		if n then
			set(n, false, 0.12)
		else
			display(value)
		end
	end)

	function obj:SetValue(v, silent)
		if type(v) ~= "number" then
			warn("[Library] Slider:SetValue expects a number")
			return
		end
		set(v, silent, 0.15)
	end
	function obj:GetValue()
		return value
	end
	function obj:SetRange(newMin, newMax)
		if type(newMin) == "number" and type(newMax) == "number" and newMin < newMax then
			min, max = newMin, newMax
			set(value, true, 0)
		end
	end
	function obj:GetRange()
		return min, max
	end

	set(opts.Default or min, true, 0)
	return Kit.finish(obj, value)
end

return Slider

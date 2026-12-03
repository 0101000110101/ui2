--!nonstrict
-- Toggle: styles "Switch" (default), "Checkbox", "Circle".
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")

local Toggle = {}
local STYLES = { Switch = true, Checkbox = true, Circle = true }

function Toggle.new(ctx, section, opts)
	Kit.expect("Toggle", opts, { Name = "string", Description = "string", Default = "boolean", Callback = "function", Style = "string" })
	local theme = ctx.Theme
	local style = STYLES[opts.Style] and opts.Style or "Switch"
	local frame, title, desc, hit = Kit.row(ctx, opts, { Hit = true, ControlWidth = 40 })
	local obj = Kit.component(ctx, section, "Toggle", opts, frame)
	obj.Hit = hit
	Kit.interactive(ctx, obj, frame, hit)
	local value = opts.Default == true
	local controls = {}
	local anchor = { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) }

	local render
	if style == "Switch" then
		local track = Util.make("Frame", { BorderSizePixel = 0, Size = UDim2.fromOffset(38, 20), Parent = frame })
		track.AnchorPoint, track.Position = anchor.AnchorPoint, anchor.Position
		Kit.pill(track)
		local knob = Util.make("Frame", {
			BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(14, 14),
			Position = UDim2.new(0, value and 21 or 3, 0.5, 0), Parent = track,
		})
		Kit.pill(knob)
		theme:Bind(track, {
			BackgroundColor3 = function(t) return value and t:Get("Accent") or t:Get("SurfaceActive") end,
		})
		theme:Bind(knob, {
			BackgroundColor3 = function(t) return value and t:Get("AccentText") or t:Get("TextDim") end,
		})
		controls = { track, knob }
		render = function(d)
			ctx:Tween(knob, { Position = UDim2.new(0, value and 21 or 3, 0.5, 0) }, d)
		end
	elseif style == "Checkbox" then
		local box = Util.make("Frame", { BorderSizePixel = 0, Size = UDim2.fromOffset(18, 18), Parent = frame })
		box.AnchorPoint, box.Position = anchor.AnchorPoint, anchor.Position
		Kit.corner(ctx, box, -3)
		local stroke = Kit.stroke(ctx, box, "Border")
		theme:Bind(box, { BackgroundColor3 = function(t) return value and t:Get("Accent") or t:Get("Background") end })
		theme:Bind(stroke, { Color = function(t) return value and t:Get("Accent") or t:Get("Border") end })
		local check = ctx.Icons:Create("check", 12, box, "AccentText", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = value,
		})
		controls = { box, stroke }
		render = function()
			check.Visible = value
		end
	else
		local ring = Util.make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 22), Parent = frame })
		ring.AnchorPoint, ring.Position = anchor.AnchorPoint, anchor.Position
		Kit.pill(ring)
		local stroke = Util.make("UIStroke", { Thickness = 2, Parent = ring })
		theme:Bind(stroke, { Color = function(t) return value and t:Get("Accent") or t:Get("TextDim") end })
		local dot = Util.make("Frame", {
			BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(value and 10 or 0, value and 10 or 0), Parent = ring,
		})
		Kit.pill(dot)
		theme:Bind(dot, { BackgroundColor3 = "Accent" })
		controls = { stroke }
		render = function(d)
			ctx:Tween(dot, { Size = value and UDim2.fromOffset(10, 10) or UDim2.fromOffset(0, 0) }, d)
		end
	end

	local function refresh(animated)
		local d = animated and 0.16 or 0
		for _, c in controls do
			theme:Update(c, ctx:Dur(d))
		end
		render(d)
	end

	function obj:SetValue(v, silent)
		v = v and true or false
		if v == value then
			return
		end
		value = v
		refresh(true)
		if not silent then
			self:Emit(value)
		end
	end
	function obj:GetValue()
		return value
	end
	function obj:Toggle()
		self:SetValue(not value)
	end
	function obj:SetDescription(text)
		if desc then
			desc.Text = tostring(text)
		end
	end

	obj._janitor:Connect(hit.Activated, function()
		if not obj._disabled then
			obj:SetValue(not value)
		end
	end)
	refresh(false)
	return Kit.finish(obj, value)
end

return Toggle

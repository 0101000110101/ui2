--!nonstrict
-- ColorPicker: saturation/value square, hue bar, transparency bar, RGB + HEX inputs, presets, live preview.
-- Value is a Color3; Transparency follows Roblox convention (0 = opaque). Callback(color, transparency).
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")

local ColorPicker = {}

local PRESETS = {
	"#FF4D4D", "#FF8A3D", "#FFC83D", "#A6E22E", "#3DDC84", "#2EC4B6", "#3DA9FC", "#4D6BFF",
	"#8A5CFF", "#C45CFF", "#FF5CC8", "#FFFFFF", "#C7C9D1", "#8A8D99", "#4A4C57", "#000000",
}

local HUE_KEYS = {}
for i = 0, 6 do
	HUE_KEYS[#HUE_KEYS + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1))
end

function ColorPicker.new(ctx, section, opts)
	Kit.expect("ColorPicker", opts, {
		Name = "string", Description = "string", Default = "Color3", Transparency = "number", Alpha = "boolean",
		Presets = "table", Callback = "function",
	})
	local theme = ctx.Theme
	local useAlpha = opts.Alpha ~= false
	local frame, title, desc, hit = Kit.row(ctx, opts, { Hit = true, ControlWidth = 100 })
	local obj = Kit.component(ctx, section, "ColorPicker", opts, frame)
	obj.Hit = hit
	Kit.interactive(ctx, obj, frame, hit)

	local color = opts.Default or Color3.fromRGB(130, 90, 255)
	local h, s, v = color:ToHSV()
	local alpha = math.clamp(opts.Transparency or 0, 0, 1)

	local swatch = Util.make("Frame", {
		Name = "Swatch", BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(36, 20), Parent = frame,
	})
	Kit.corner(ctx, swatch, -3)
	Kit.stroke(ctx, swatch, "Border")
	local hexLabel = Kit.text(ctx, frame, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -54, 0.5, 0), Size = UDim2.fromOffset(56, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, "TextDim", "monoSmall")

	local refreshPopup
	local function updateRow()
		swatch.BackgroundColor3 = color
		swatch.BackgroundTransparency = useAlpha and alpha or 0
		hexLabel.Text = Util.toHex(color)
	end
	local function commit(silent)
		updateRow()
		if refreshPopup then
			refreshPopup()
		end
		if not silent then
			obj:Emit(color, alpha)
		end
	end
	local function fromHSV()
		color = Color3.fromHSV(h, s, v)
		commit(false)
	end
	local function fromColor(c, silent)
		color = c
		local nh, ns, nv = c:ToHSV()
		v = nv
		if nv > 0 then
			s = ns
			if ns > 0 then
				h = nh
			end
		end
		commit(silent)
	end

	local handle
	local function open()
		if handle then
			handle:Close()
			return
		end
		local pj = Util.Janitor.new()
		local W, PAD = 232, 10
		local inner = W - PAD * 2
		local popup = Util.make("Frame", { Name = "ColorPicker", BorderSizePixel = 0, Size = UDim2.fromOffset(W, 100) })
		theme:Bind(popup, { BackgroundColor3 = "Panel" })
		Kit.corner(ctx, popup, -1)
		Kit.stroke(ctx, popup, "Border")
		local original = color
		local y = PAD

		-- preview (old | new)
		local oldBox = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = original, Position = UDim2.fromOffset(PAD, y), Size = UDim2.fromOffset(inner / 2, 18), Parent = popup })
		local newBox = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = color, Position = UDim2.fromOffset(PAD + inner / 2, y), Size = UDim2.fromOffset(inner / 2, 18), Parent = popup })
		Kit.corner(ctx, oldBox, -4)
		Kit.corner(ctx, newBox, -4)
		y += 18 + 8

		-- saturation / value square
		local sv = Util.make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(PAD, y), Size = UDim2.fromOffset(inner, 128), Parent = popup })
		Kit.corner(ctx, sv, -3)
		local white = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Parent = sv })
		Kit.corner(ctx, white, -3)
		Util.make("UIGradient", {
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = white,
		})
		local black = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0), Size = UDim2.fromScale(1, 1), Parent = sv })
		Kit.corner(ctx, black, -3)
		Util.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }), Parent = black,
		})
		local svKnob = Util.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), Parent = sv })
		Kit.pill(svKnob)
		Util.make("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Parent = svKnob })
		local svOuter = Util.make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Parent = svKnob })
		Kit.pill(svOuter)
		Util.make("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.5, Parent = svOuter })
		y += 128 + 10

		-- hue bar
		local hue = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(PAD, y), Size = UDim2.fromOffset(inner, 12), Parent = popup })
		Kit.pill(hue)
		Util.make("UIGradient", { Color = ColorSequence.new(HUE_KEYS), Parent = hue })
		local hueKnob = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 18), Parent = hue })
		Kit.pill(hueKnob)
		Util.make("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.5, Parent = hueKnob })
		y += 12 + 8

		-- transparency bar
		local alphaBar, alphaKnob
		if useAlpha then
			local back = Util.make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(PAD, y), Size = UDim2.fromOffset(inner, 12), Parent = popup })
			Kit.pill(back)
			theme:Bind(back, { BackgroundColor3 = "SurfaceActive" })
			alphaBar = Util.make("Frame", { BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = back })
			Kit.pill(alphaBar)
			Util.make("UIGradient", {
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = alphaBar,
			})
			alphaKnob = Util.make("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 18), Parent = back })
			Kit.pill(alphaKnob)
			Util.make("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.5, Parent = alphaKnob })
			y += 12 + 10
			Util.bindDrag(pj, back, {
				Began = function(input)
					alpha = math.clamp((input.Position.X - back.AbsolutePosition.X) / back.AbsoluteSize.X, 0, 1)
					commit(false)
				end,
				Moved = function(input)
					alpha = math.clamp((input.Position.X - back.AbsolutePosition.X) / back.AbsoluteSize.X, 0, 1)
					commit(false)
				end,
			})
		else
			y += 2
		end

		-- numeric inputs
		local function box(x, w, ph)
			local f = Util.make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 24), Parent = popup })
			theme:Bind(f, { BackgroundColor3 = "Background" })
			Kit.corner(ctx, f, -3)
			local st = Kit.stroke(ctx, f, "Border")
			local t = Kit.text(ctx, f, {
				Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ClearTextOnFocus = false, PlaceholderText = ph,
			}, "Text", "monoSmall", "TextBox")
			theme:Bind(t, { PlaceholderColor3 = "TextDim" })
			t.Focused:Connect(function()
				theme:Bind(st, { Color = "Accent" })
			end)
			t.FocusLost:Connect(function()
				theme:Bind(st, { Color = "Border" })
			end)
			return t
		end
		local gap = 7
		local cw = (inner - gap * 2) / 3
		local rBox, gBox, bBox = box(PAD, cw, "R"), box(PAD + cw + gap, cw, "G"), box(PAD + (cw + gap) * 2, cw, "B")
		y += 24 + 7
		local hexBox = box(PAD, useAlpha and 120 or inner, "#HEX")
		local aBox = useAlpha and box(PAD + 127, inner - 127, "A%") or nil
		y += 24 + 10

		local function applyRGB()
			local r = tonumber(rBox.Text)
			local g = tonumber(gBox.Text)
			local b = tonumber(bBox.Text)
			if r and g and b then
				fromColor(Color3.fromRGB(math.clamp(math.floor(r + 0.5), 0, 255), math.clamp(math.floor(g + 0.5), 0, 255), math.clamp(math.floor(b + 0.5), 0, 255)))
			else
				refreshPopup()
			end
		end
		for _, t in { rBox, gBox, bBox } do
			pj:Connect(t.FocusLost, applyRGB)
		end
		pj:Connect(hexBox.FocusLost, function()
			local c = Util.fromHex(hexBox.Text)
			if c then
				fromColor(c)
			else
				refreshPopup()
			end
		end)
		if aBox then
			pj:Connect(aBox.FocusLost, function()
				local n = tonumber((aBox.Text:gsub("[^%d%.]", "")))
				if n then
					alpha = 1 - math.clamp(n, 0, 100) / 100
					commit(false)
				else
					refreshPopup()
				end
			end)
		end

		-- presets
		local presets = opts.Presets
		if not presets then
			presets = {}
			for _, hx in PRESETS do
				presets[#presets + 1] = Util.fromHex(hx)
			end
		end
		local size, pgap = 22, 5
		local perRow = math.floor((inner + pgap) / (size + pgap))
		for i, c in presets do
			local row, col = math.floor((i - 1) / perRow), (i - 1) % perRow
			local p = Util.make("TextButton", {
				Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = c,
				Position = UDim2.fromOffset(PAD + col * (size + pgap), y + row * (size + pgap)), Size = UDim2.fromOffset(size, size), Parent = popup,
			})
			Kit.corner(ctx, p, -3)
			Kit.stroke(ctx, p, "Border")
			p.Activated:Connect(function()
				fromColor(c)
			end)
		end
		y += math.ceil(#presets / perRow) * (size + pgap) - pgap + PAD
		popup.Size = UDim2.fromOffset(W, y)

		local function pick(input)
			s = math.clamp((input.Position.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
			v = 1 - math.clamp((Util.pointer(input, ctx.Gui).Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
			fromHSV()
		end
		Util.bindDrag(pj, sv, { Began = pick, Moved = pick })
		local function pickHue(input)
			h = math.clamp((input.Position.X - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 0.999)
			fromHSV()
		end
		Util.bindDrag(pj, hue, { Began = pickHue, Moved = pickHue })

		refreshPopup = function()
			sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			svKnob.Position = UDim2.fromScale(s, 1 - v)
			hueKnob.Position = UDim2.fromScale(h, 0.5)
			newBox.BackgroundColor3 = color
			newBox.BackgroundTransparency = useAlpha and alpha or 0
			if alphaBar then
				alphaBar.BackgroundColor3 = color
				alphaKnob.Position = UDim2.fromScale(alpha, 0.5)
			end
			local r, g, b = math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255)
			rBox.Text, gBox.Text, bBox.Text = tostring(r), tostring(g), tostring(b)
			hexBox.Text = Util.toHex(color)
			if aBox then
				aBox.Text = tostring(math.round((1 - alpha) * 100)) .. "%"
			end
		end
		refreshPopup()
		handle = ctx.Overlay:Open(swatch, popup, {
			Width = W, Height = y, AlignRight = true,
			OnClose = function()
				handle, refreshPopup = nil, nil
				pj:Destroy()
			end,
		})
	end

	function obj:SetValue(c, silent)
		if typeof(c) ~= "Color3" then
			warn("[Library] ColorPicker:SetValue expects a Color3")
			return
		end
		fromColor(c, silent)
	end
	function obj:GetValue()
		return color
	end
	function obj:SetTransparency(t, silent)
		alpha = math.clamp(tonumber(t) or 0, 0, 1)
		commit(silent)
	end
	function obj:GetTransparency()
		return alpha
	end
	function obj:SetHSV(nh, ns, nv, silent)
		h, s, v = math.clamp(nh, 0, 1), math.clamp(ns, 0, 1), math.clamp(nv, 0, 1)
		color = Color3.fromHSV(h, s, v)
		commit(silent)
	end
	function obj:GetHSV()
		return h, s, v
	end
	function obj:ConfigGet()
		return { color = color, transparency = alpha }
	end
	function obj:ConfigSet(data)
		if type(data) == "table" and typeof(data.color) == "Color3" then
			alpha = math.clamp(tonumber(data.transparency) or 0, 0, 1)
			fromColor(data.color)
		end
	end
	function obj:OnDestroy()
		if handle then
			handle:Close()
		end
	end

	obj._janitor:Connect(hit.Activated, function()
		if not obj._disabled then
			open()
		end
	end)
	updateRow()
	return Kit.finish(obj, color, alpha)
end

return ColorPicker

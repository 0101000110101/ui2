--!nonstrict
-- Display components: Label, Paragraph, Divider, SearchBar, ProgressBar, Badge, Status, Card.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")
local TweenService = game:GetService("TweenService")

local Misc = {}

local TYPE_TOKENS = { Accent = "Accent", Success = "Success", Warning = "Warning", Error = "Error", Info = "Info", Neutral = "TextDim" }
local function typeToken(name)
	return TYPE_TOKENS[name] or "Accent"
end

local function plain(ctx, section, kind, opts, frame)
	local obj = Kit.component(ctx, section, kind, opts, frame)
	return obj
end

----------------------------------------------------------------------------
function Misc.Label(ctx, section, opts)
	Kit.expect("Label", opts, { Name = "string", Text = "string", Style = "string" })
	local text = opts.Text or opts.Name or ""
	local style = opts.Style or "Normal" -- Normal | Dim | Header
	local frame = Util.make("Frame", { Name = "Label", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local label = Kit.text(ctx, frame, {
		Name = "Title", Text = text, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
		Position = UDim2.fromOffset(2, 0), TextYAlignment = Enum.TextYAlignment.Top,
	}, style == "Dim" and "TextDim" or "Text", style == "Header" and "bold" or "body")
	Kit.pad(frame, 0, 3, 0, 3)
	local obj = plain(ctx, section, "Label", { Name = text, Visible = opts.Visible }, frame)
	function obj:SetValue(t)
		self.Name = tostring(t)
		label.Text = self.Name
	end
	function obj:GetValue()
		return label.Text
	end
	obj.SetText = obj.SetValue
	return obj
end

function Misc.Paragraph(ctx, section, opts)
	Kit.expect("Paragraph", opts, { Title = "string", Content = "string" })
	local frame = Util.make("Frame", { Name = "Paragraph", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	ctx.Theme:Bind(frame, { BackgroundColor3 = "Surface" })
	Kit.corner(ctx, frame, -2)
	Kit.stroke(ctx, frame, "Border")
	Kit.pad(frame, 12, 10, 12, 10)
	Kit.list(frame, 4)
	local title
	if opts.Title then
		title = Kit.text(ctx, frame, { Text = opts.Title, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1 }, "Text", "bold")
	end
	local body = Kit.text(ctx, frame, {
		Text = opts.Content or "", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, RichText = opts.RichText == true,
	}, "TextDim", "body")
	local obj = plain(ctx, section, "Paragraph", { Name = opts.Title, Description = opts.Content, Visible = opts.Visible }, frame)
	function obj:SetValue(t)
		body.Text = tostring(t)
		self.Description = body.Text
	end
	function obj:GetValue()
		return body.Text
	end
	function obj:SetTitle(t)
		if title then
			title.Text = tostring(t)
			self.Name = title.Text
		end
	end
	return obj
end

function Misc.Divider(ctx, section, opts)
	Kit.expect("Divider", opts, { Name = "string", Text = "string" })
	local text = opts.Text or opts.Name
	local frame = Util.make("Frame", { Name = "Divider", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, text and 18 or 10) })
	local function line(anchorX, pos, size)
		local l = Util.make("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(anchorX, 0.5), Position = pos, Size = size, Parent = frame })
		ctx.Theme:Bind(l, { BackgroundColor3 = "Border" })
		return l
	end
	if text then
		local label = Kit.text(ctx, frame, {
			Text = text, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center,
		}, "TextDim", "small")
		line(0, UDim2.fromScale(0, 0.5), UDim2.new(0.5, -(label.TextBounds.X / 2 + 12), 0, 1))
		line(1, UDim2.fromScale(1, 0.5), UDim2.new(0.5, -(label.TextBounds.X / 2 + 12), 0, 1))
	else
		line(0, UDim2.fromScale(0, 0.5), UDim2.new(1, 0, 0, 1))
	end
	local obj = plain(ctx, section, "Divider", { Name = text, Visible = opts.Visible }, frame)
	obj.NoFilter = false
	function obj:SetValue() end
	function obj:GetValue()
		return text
	end
	return obj
end

----------------------------------------------------------------------------
-- host must implement :_applyFilter(query). Created by Section:CreateSearchBar / Tab:CreateSearchBar.
function Misc.SearchBar(ctx, host, opts)
	Kit.expect("SearchBar", opts, { Placeholder = "string", Callback = "function" })
	local frame = Util.make("Frame", { Name = "SearchBar", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34) })
	ctx.Theme:Bind(frame, { BackgroundColor3 = "Surface" })
	Kit.corner(ctx, frame, -2)
	local stroke = Kit.stroke(ctx, frame, "Border")
	ctx.Icons:Create("search", 14, frame, "Accent", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0) })
	local input = Kit.text(ctx, frame, {
		PlaceholderText = opts.Placeholder or "Search...", Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -62, 1, 0),
		ClearTextOnFocus = false,
	}, "Text", "body", "TextBox")
	ctx.Theme:Bind(input, { PlaceholderColor3 = "TextDim" })
	local clear = Util.make("TextButton", {
		Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(20, 20), Visible = false, Parent = frame,
	})
	ctx.Icons:Create("close", 10, clear, "TextDim", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	local obj = plain(ctx, host, "SearchBar", { Name = "Search", Visible = opts.Visible }, frame)
	obj.NoFilter = true
	local query = ""
	local function apply()
		query = input.Text:lower()
		clear.Visible = query ~= ""
		host:_applyFilter(query)
		obj.Changed:Fire(input.Text)
		Util.safeCall(opts.Callback, input.Text)
	end
	obj._janitor:Connect(input:GetPropertyChangedSignal("Text"), apply)
	obj._janitor:Connect(input.Focused, function()
		ctx.Theme:Bind(stroke, { Color = "Accent" })
		ctx.Theme:Update(stroke, ctx:Dur(0.1))
	end)
	obj._janitor:Connect(input.FocusLost, function()
		ctx.Theme:Bind(stroke, { Color = "Border" })
		ctx.Theme:Update(stroke, ctx:Dur(0.1))
	end)
	obj._janitor:Connect(clear.Activated, function()
		input.Text = ""
	end)
	function obj:SetValue(t)
		input.Text = tostring(t)
	end
	function obj:GetValue()
		return input.Text
	end
	function obj:OnDestroy()
		host:_applyFilter("")
	end
	return obj
end

----------------------------------------------------------------------------
function Misc.ProgressBar(ctx, section, opts)
	Kit.expect("ProgressBar", opts, { Name = "string", Description = "string", Min = "number", Max = "number", Default = "number", Color = "string", Suffix = "string" })
	local theme = ctx.Theme
	local min, max = opts.Min or 0, opts.Max or 100
	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local h = hasDesc and 66 or 50
	local frame = Kit.row(ctx, opts, { Height = h, ControlWidth = 60, TitleY = 9 })
	local obj = plain(ctx, section, "ProgressBar", opts, frame)
	local valueLabel = Kit.text(ctx, frame, {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 9), Size = UDim2.fromOffset(60, 16), TextXAlignment = Enum.TextXAlignment.Right,
	}, "TextDim", "monoSmall")
	local rail = Util.make("Frame", { BorderSizePixel = 0, Position = UDim2.new(0, 12, 0, h - 18), Size = UDim2.new(1, -24, 0, 6), ClipsDescendants = true, Parent = frame })
	Kit.pill(rail)
	theme:Bind(rail, { BackgroundColor3 = "SurfaceActive" })
	local fill = Util.make("Frame", { BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = rail })
	Kit.pill(fill)
	theme:Bind(fill, { BackgroundColor3 = typeToken(opts.Color) })
	local value = min
	local sweep
	local function show()
		valueLabel.Text = string.format("%d%%", math.round((value - min) / (max - min) * 100)) .. (opts.Suffix or "")
	end
	function obj:SetValue(v)
		if type(v) ~= "number" then
			return
		end
		value = math.clamp(v, min, max)
		if sweep then
			self:SetIndeterminate(false)
		end
		ctx:Tween(fill, { Size = UDim2.fromScale((value - min) / (max - min), 1) }, 0.2)
		show()
	end
	function obj:GetValue()
		return value
	end
	function obj:SetColor(name)
		theme:Bind(fill, { BackgroundColor3 = typeToken(name) })
	end
	function obj:SetIndeterminate(on)
		if on and not sweep then
			fill.Size = UDim2.fromScale(0.3, 1)
			fill.Position = UDim2.fromScale(-0.3, 0)
			sweep = TweenService:Create(fill, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(1, 0) })
			sweep:Play()
			valueLabel.Text = "..."
		elseif not on and sweep then
			sweep:Cancel()
			sweep = nil
			fill.Position = UDim2.fromScale(0, 0)
			fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
			show()
		end
	end
	obj._janitor:Add(function()
		if sweep then
			sweep:Cancel()
		end
	end)
	value = math.clamp(opts.Default or min, min, max)
	fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
	show()
	return Kit.finish(obj, value)
end

function Misc.Badge(ctx, section, opts)
	Kit.expect("Badge", opts, { Name = "string", Description = "string", Text = "string", Type = "string" })
	local theme = ctx.Theme
	local frame = Kit.row(ctx, opts, { ControlWidth = 90 })
	local obj = plain(ctx, section, "Badge", opts, frame)
	local kind = opts.Type
	local pill = Util.make("Frame", {
		Name = "Pill", BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), Parent = frame,
	})
	Kit.pill(pill)
	Kit.pad(pill, 9, 0, 9, 0)
	theme:Bind(pill, { BackgroundColor3 = function() return theme:Get(typeToken(kind)) end, BackgroundTransparency = 0.8 })
	local label = Kit.text(ctx, pill, {
		Text = tostring(opts.Text or "BADGE"), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20),
	}, function() return theme:Get(typeToken(kind)) end, "smallBold")
	function obj:SetValue(text, newType)
		label.Text = tostring(text)
		if newType then
			kind = newType
		end
		theme:Update(pill, 0)
		theme:Update(label, 0)
	end
	function obj:GetValue()
		return label.Text
	end
	return obj
end

function Misc.Status(ctx, section, opts)
	Kit.expect("Status", opts, { Name = "string", Description = "string", Status = "string", Type = "string", Pulse = "boolean" })
	local theme = ctx.Theme
	local frame = Kit.row(ctx, opts, { ControlWidth = 110, TitleInset = 18 })
	local obj = plain(ctx, section, "Status", opts, frame)
	local kind = opts.Type or "Success"
	local pulse = opts.Pulse ~= false
	local dot = Util.make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0, opts.Description and 17 or 19),
		Size = UDim2.fromOffset(8, 8), Parent = frame,
	})
	Kit.pill(dot)
	theme:Bind(dot, { BackgroundColor3 = function() return theme:Get(typeToken(kind)) end })
	local halo = Util.make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 0.6, Parent = dot,
	})
	Kit.pill(halo)
	theme:Bind(halo, { BackgroundColor3 = function() return theme:Get(typeToken(kind)) end })
	local label = Kit.text(ctx, frame, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(100, 16),
		Text = tostring(opts.Status or "Online"), TextXAlignment = Enum.TextXAlignment.Right,
	}, function() return theme:Get(typeToken(kind)) end, "smallBold")
	local anim
	local function restart()
		if anim then
			anim:Cancel()
			anim = nil
		end
		halo.Size, halo.BackgroundTransparency = UDim2.fromOffset(8, 8), 0.6
		if pulse then
			anim = TweenService:Create(halo, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), {
				Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1,
			})
			anim:Play()
		end
	end
	obj._janitor:Add(function()
		if anim then
			anim:Cancel()
		end
	end)
	function obj:SetValue(text, newType)
		label.Text = tostring(text)
		if newType then
			kind = newType
		end
		theme:Update(dot, 0)
		theme:Update(halo, 0)
		theme:Update(label, 0)
	end
	function obj:GetValue()
		return label.Text
	end
	function obj:SetPulse(on)
		pulse = on and true or false
		restart()
	end
	restart()
	return obj
end

function Misc.Card(ctx, section, opts)
	Kit.expect("Card", opts, { Title = "string", Content = "string", Icon = "string", Accent = "boolean", Callback = "function" })
	local theme = ctx.Theme
	local frame = Util.make("Frame", { Name = "Card", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Kit.corner(ctx, frame, -2)
	local stroke = Kit.stroke(ctx, frame, opts.Accent and "Accent" or "Border")
	local st = { hover = false }
	theme:Bind(frame, { BackgroundColor3 = function(t) return st.hover and t:Get("SurfaceHover") or t:Get("Surface") end })
	Kit.pad(frame, 12, 12, 12, 12)
	local layout = Kit.list(frame, 12, Enum.FillDirection.Horizontal)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	local iconHolder
	if opts.Icon then
		iconHolder = Util.make("Frame", { BorderSizePixel = 0, Size = UDim2.fromOffset(36, 36), LayoutOrder = 1, Parent = frame })
		Kit.corner(ctx, iconHolder, -2)
		theme:Bind(iconHolder, { BackgroundColor3 = "Accent", BackgroundTransparency = 0.82 })
		ctx.Icons:Create(opts.Icon, 18, iconHolder, "Accent", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	end
	local text = Util.make("Frame", {
		BackgroundTransparency = 1, LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.Y, Parent = frame,
		Size = UDim2.new(1, opts.Icon and -48 or 0, 0, 0),
	})
	Kit.list(text, 3)
	local title = Kit.text(ctx, text, { Text = opts.Title or "Card", Size = UDim2.new(1, 0, 0, 18), LayoutOrder = 1, TextTruncate = Enum.TextTruncate.AtEnd }, "Text", "bold")
	local body = Kit.text(ctx, text, {
		Text = opts.Content or "", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2,
	}, "TextDim", "small")
	local obj = plain(ctx, section, "Card", { Name = opts.Title, Description = opts.Content, Visible = opts.Visible }, frame)
	if opts.Callback then
		local hit = Util.make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = frame })
		obj.Hit = hit
		obj._janitor:Connect(hit.MouseEnter, function()
			st.hover = true
			theme:Update(frame, ctx:Dur(0.12))
		end)
		obj._janitor:Connect(hit.MouseLeave, function()
			st.hover = false
			theme:Update(frame, ctx:Dur(0.12))
		end)
		obj._janitor:Connect(hit.Activated, function()
			if not obj._disabled then
				Util.safeCall(opts.Callback)
				obj.Changed:Fire()
			end
		end)
	end
	function obj:SetValue(content, newTitle)
		body.Text = tostring(content)
		self.Description = body.Text
		if newTitle then
			title.Text = tostring(newTitle)
			self.Name = title.Text
		end
	end
	function obj:GetValue()
		return body.Text
	end
	return obj
end

return Misc

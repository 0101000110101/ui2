--!nonstrict
-- Kit: shared building blocks so every component has identical spacing, borders, states and methods.
local Import = ...
local Util = Import("Util")

local Kit = {}

local KINDS = {
	body = { "Font", 0 }, bold = { "FontBold", 0 }, small = { "Font", -2 }, smallBold = { "FontBold", -2 },
	mono = { "FontMono", 0 }, monoSmall = { "FontMono", -1 }, title = { "FontBold", 2 },
}

function Kit.fail(kind, field, expected, got)
	error(("[Library] %s: option '%s' expected %s, got %s"):format(kind, field, expected, typeof(got)), 3)
end

-- Validates optional option fields: Kit.expect("Slider", opts, { Min = "number", Name = "string" })
function Kit.expect(kind, opts, schema)
	for field, expected in schema do
		local v = opts[field]
		if v ~= nil and typeof(v) ~= expected then
			Kit.fail(kind, field, expected, v)
		end
	end
end

function Kit.corner(ctx, parent, delta)
	local c = Util.make("UICorner", { Parent = parent })
	ctx.Theme:Bind(c, {
		CornerRadius = function(t)
			return UDim.new(0, math.max(t.Values.Radius + (delta or 0), 0))
		end,
	})
	return c
end

function Kit.pill(parent)
	return Util.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = parent })
end

function Kit.stroke(ctx, parent, token, thickness)
	local s = Util.make("UIStroke", {
		Parent = parent,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	ctx.Theme:Bind(s, { Color = token or "Border" })
	return s
end

-- CanvasGroups clip their own UIStroke, so the border is drawn by an inset child frame.
function Kit.outline(ctx, group, token, delta)
	local f = Util.make("Frame", {
		Name = "Outline",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(1, 1),
		Size = UDim2.new(1, -2, 1, -2),
		ZIndex = 100,
		Parent = group,
	})
	Kit.corner(ctx, f, (delta or 0) - 1)
	Kit.stroke(ctx, f, token or "Border")
	return f
end

function Kit.pad(parent, l, t, r, b)
	return Util.make("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingTop = UDim.new(0, t or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingBottom = UDim.new(0, b or 0),
		Parent = parent,
	})
end

function Kit.list(parent, padding, direction)
	return Util.make("UIListLayout", {
		Padding = UDim.new(0, padding or 0),
		FillDirection = direction or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

function Kit.text(ctx, parent, props, color, kind, class)
	local k = KINDS[kind or "body"]
	local p = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
		Parent = parent,
	}
	for key, v in props do
		p[key] = v
	end
	local inst = Util.make(class or "TextLabel", p)
	ctx.Theme:Bind(inst, {
		TextColor3 = color or "Text",
		Font = k[1],
		TextSize = function(t)
			return t.Values.TextSize + k[2]
		end,
	})
	return inst
end

----------------------------------------------------------------------------
-- Rows: title/description on the left, control on the right
----------------------------------------------------------------------------
function Kit.row(ctx, opts, o)
	o = o or {}
	local theme = ctx.Theme
	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local h = o.Height or (hasDesc and 54 or 38)
	local frame = Util.make("Frame", {
		Name = tostring(opts.Name or "Row"),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, h),
	})
	theme:Bind(frame, { BackgroundColor3 = "Surface" })
	Kit.corner(ctx, frame, -2)
	Kit.stroke(ctx, frame, "Border")

	local hit
	if o.Hit then
		hit = Util.make("TextButton", {
			Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
			BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = frame,
		})
	end

	local inset = 12 + (o.TitleInset or 0)
	local cw = o.ControlWidth or 0
	local width = -(inset + 12 + cw + (cw > 0 and 8 or 0))
	local titleY = o.TitleY or (hasDesc and 9 or math.floor((h - 16) / 2))
	local title, desc
	if opts.Name ~= nil and not o.NoTitle then
		title = Kit.text(ctx, frame, {
			Name = "Title", Text = tostring(opts.Name), Position = UDim2.fromOffset(inset, titleY),
			Size = UDim2.new(1, width, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd,
		}, o.TitleColor or "Text", "body")
	end
	if hasDesc then
		desc = Kit.text(ctx, frame, {
			Name = "Description", Text = opts.Description, Position = UDim2.fromOffset(inset, titleY + 18),
			Size = UDim2.new(1, width, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd,
		}, "TextDim", "small")
	end
	return frame, title, desc, hit
end

-- Row hover/press feedback. Returns the state table.
function Kit.interactive(ctx, obj, frame, hit)
	local st = { hover = false, down = false }
	ctx.Theme:Bind(frame, {
		BackgroundColor3 = function(t)
			return (st.down and t:Get("SurfaceActive")) or (st.hover and t:Get("SurfaceHover")) or t:Get("Surface")
		end,
	})
	local function refresh()
		ctx.Theme:Update(frame, ctx:Dur(0.12))
	end
	local j = obj._janitor
	j:Connect(hit.MouseEnter, function()
		st.hover = true
		refresh()
	end)
	j:Connect(hit.MouseLeave, function()
		st.hover, st.down = false, false
		refresh()
	end)
	j:Connect(hit.MouseButton1Down, function()
		st.down = true
		refresh()
	end)
	j:Connect(hit.MouseButton1Up, function()
		st.down = false
		refresh()
	end)
	j:Connect(hit.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			st.hover, st.down = false, false
			refresh()
		end
	end)
	return st
end

----------------------------------------------------------------------------
-- Button primitive (used by ButtonGroup, dialogs)
----------------------------------------------------------------------------
function Kit.palette(t, style, st)
	local bg, fg, line
	if style == "Primary" then
		bg, fg, line = t:Get("Accent"), t:Get("AccentText"), t:Get("Accent")
		if st.down then
			bg = bg:Lerp(Color3.new(0, 0, 0), 0.18)
		elseif st.hover then
			bg = bg:Lerp(Color3.new(1, 1, 1), 0.14)
		end
	elseif style == "Destructive" then
		bg, fg, line = t:Get("Error"), Color3.new(1, 1, 1), t:Get("Error")
		if st.down then
			bg = bg:Lerp(Color3.new(0, 0, 0), 0.18)
		elseif st.hover then
			bg = bg:Lerp(Color3.new(1, 1, 1), 0.14)
		end
	else
		bg, fg, line = t:Get("Surface"), t:Get("Text"), t:Get("Border")
		if st.down then
			bg = t:Get("SurfaceActive")
		elseif st.hover then
			bg = t:Get("SurfaceHover")
		end
	end
	return bg, fg, line
end

-- p: Text, Icon, Style, Size, Callback, Parent, LayoutOrder. Returns { Instance, SetText, Destroy }.
function Kit.button(ctx, parent, p)
	local theme = ctx.Theme
	local st = { hover = false, down = false }
	local style = p.Style or "Secondary"
	local btn = Util.make("TextButton", {
		Name = "Button", Text = "", AutoButtonColor = false, BorderSizePixel = 0,
		Size = p.Size or UDim2.new(1, 0, 0, 32), LayoutOrder = p.LayoutOrder or 0, Parent = parent,
	})
	Kit.corner(ctx, btn, -2)
	local stroke = Kit.stroke(ctx, btn, "Border")
	theme:Bind(btn, {
		BackgroundColor3 = function(t)
			return (Kit.palette(t, style, st))
		end,
	})
	theme:Bind(stroke, {
		Color = function(t)
			local _, _, line = Kit.palette(t, style, st)
			return line
		end,
	})
	local inner = Util.make("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Parent = btn,
	})
	local layout = Kit.list(inner, 6, Enum.FillDirection.Horizontal)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	local label, icon
	local function textColor(t)
		return (select(2, Kit.palette(t, style, st)))
	end
	if p.Icon then
		icon = ctx.Icons:Create(p.Icon, 14, inner, "Text", { LayoutOrder = 1 })
		ctx.Icons:SetToken(icon, textColor, 0)
	end
	if p.Text then
		label = Kit.text(ctx, inner, {
			Text = tostring(p.Text), AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), LayoutOrder = 2,
		}, textColor, "bold")
	end
	local function refresh()
		theme:Update(btn, ctx:Dur(0.1))
		theme:Update(stroke, ctx:Dur(0.1))
		if label then
			theme:Update(label, ctx:Dur(0.1))
		end
		if icon then
			ctx.Icons:SetToken(icon, textColor, ctx:Dur(0.1))
		end
	end
	btn.MouseEnter:Connect(function()
		st.hover = true
		refresh()
	end)
	btn.MouseLeave:Connect(function()
		st.hover, st.down = false, false
		refresh()
	end)
	btn.MouseButton1Down:Connect(function()
		st.down = true
		refresh()
	end)
	btn.MouseButton1Up:Connect(function()
		st.down = false
		refresh()
	end)
	btn.Activated:Connect(function()
		if p.Callback then
			p.Callback()
		end
	end)
	return {
		Instance = btn,
		SetText = function(_, text)
			if label then
				label.Text = tostring(text)
			end
		end,
		SetDisabled = function(_, d)
			btn.Active = not d
			btn.AutoButtonColor = false
			btn.BackgroundTransparency = d and 0.5 or 0
			if label then
				label.TextTransparency = d and 0.5 or 0
			end
		end,
		Destroy = function()
			btn:Destroy()
		end,
	}
end

----------------------------------------------------------------------------
-- Component base: consistent public methods for every control
----------------------------------------------------------------------------
local Methods = {}

function Methods:_refreshVisible()
	self.Frame.Visible = self._userVisible and not self._filtered
end

function Methods:SetVisible(v)
	self._userVisible = v and true or false
	self:_refreshVisible()
end

function Methods:GetVisible()
	return self._userVisible
end

function Methods:_setFiltered(f)
	if self.NoFilter then
		return
	end
	self._filtered = f
	self:_refreshVisible()
end

function Methods:SetDisabled(d)
	d = d and true or false
	self._disabled = d
	local ctx = self.Library
	if d and not self._cover then
		local cover = Util.make("TextButton", {
			Name = "DisabledCover", Text = "", AutoButtonColor = false, Active = true, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.4, ZIndex = 50, Parent = self.Frame,
		})
		ctx.Theme:Bind(cover, { BackgroundColor3 = "Panel" })
		Kit.corner(ctx, cover, -2)
		self._cover = cover
	end
	if self._cover then
		self._cover.Visible = d
	end
	if self.OnDisabled then
		self:OnDisabled(d)
	end
end

function Methods:GetDisabled()
	return self._disabled
end

function Methods:SetName(text)
	self.Name = tostring(text)
	local title = self.Frame:FindFirstChild("Title")
	if title then
		title.Text = self.Name
	end
end

-- Fires Changed, then the Callback option (each handler in its own protected thread).
function Methods:Emit(...)
	if self._destroyed then
		return
	end
	self.Changed:Fire(...)
	Util.safeCall(self._opts.Callback, ...)
end

function Methods:AttachContextMenu(items)
	local ctx = self.Library
	local target = self.Hit or self.Frame
	local hold
	local function show(pos)
		local list = type(items) == "function" and items(self) or items
		ctx:ContextMenu(list, { Position = pos })
	end
	if target:IsA("GuiButton") then
		self._janitor:Connect(target.MouseButton2Click, function()
			show(game:GetService("UserInputService"):GetMouseLocation())
		end)
	end
	self._janitor:Connect(target.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			hold = task.delay(0.5, function()
				hold = nil
				show(Util.pointer(input, ctx.Gui))
			end)
		end
	end)
	self._janitor:Connect(target.InputEnded, function(input)
		if hold and input.UserInputType == Enum.UserInputType.Touch then
			task.cancel(hold)
			hold = nil
		end
	end)
end

function Methods:_register()
	local flag = self.Flag
	if not flag then
		return
	end
	local ctx = self.Library
	local old = ctx.Flags[flag]
	if old and old ~= self then
		warn(("[Library] duplicate flag %q: the newest component replaces the older one"):format(flag))
	end
	ctx.Flags[flag] = self
	local function getter()
		local f = self.ConfigGet or self.GetValue
		return f(self)
	end
	ctx.Config:Register(flag, {
		get = getter,
		set = function(v)
			local f = self.ConfigSet or self.SetValue
			f(self, v)
		end,
		default = getter(),
	})
end

function Methods:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	local ctx = self.Library
	if self.Flag and ctx.Flags[self.Flag] == self then
		ctx.Flags[self.Flag] = nil
		ctx.Config:Unregister(self.Flag)
	end
	if self.Section and self.Section._removeComponent then
		self.Section:_removeComponent(self)
	end
	if self.OnDestroy then
		self:OnDestroy()
	end
	self._janitor:Destroy()
end

function Kit.component(ctx, section, kind, opts, frame)
	local obj = {
		Kind = kind, Name = opts.Name, Description = opts.Description, Flag = opts.Flag, Frame = frame,
		Section = section, Library = ctx, Changed = Util.Signal.new(), _janitor = Util.Janitor.new(),
		_userVisible = true, _filtered = false, _disabled = false, _destroyed = false, _opts = opts,
	}
	obj._janitor:Add(frame)
	obj._janitor:Add(obj.Changed)
	for name, fn in Methods do
		obj[name] = fn
	end
	if opts.Visible == false then
		obj:SetVisible(false)
	end
	return obj
end

-- Call at the end of a constructor: registers the flag, applies Disabled, optional initial callback.
function Kit.finish(obj, ...)
	obj:_register()
	if obj._opts.Disabled then
		obj:SetDisabled(true)
	end
	if obj._opts.FireInitial then
		local args = table.pack(...)
		task.defer(function()
			if not obj._destroyed then
				obj:Emit(table.unpack(args, 1, args.n))
			end
		end)
	end
	return obj
end

return Kit

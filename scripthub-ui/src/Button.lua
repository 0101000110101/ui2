--!nonstrict
-- Button (row with title/description, loading indicator) and ButtonGroup (compact buttons incl. icon-only).
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")
local TweenService = game:GetService("TweenService")

local Button = {}

local STYLES = { Primary = true, Secondary = true, Destructive = true }

function Button.new(ctx, section, opts)
	Kit.expect("Button", opts, { Name = "string", Description = "string", Style = "string", Callback = "function" })
	local theme = ctx.Theme
	opts.Name = opts.Name or "Button"
	local style = STYLES[opts.Style] and opts.Style or "Secondary"
	local frame, title, desc, hit = Kit.row(ctx, opts, {
		Hit = true, ControlWidth = 24, TitleInset = opts.Icon and 24 or 0,
	})
	local obj = Kit.component(ctx, section, "Button", opts, frame)
	obj.Hit = hit
	obj.Style = style
	local st = { hover = false, down = false }
	local loading = false

	local stroke = frame:FindFirstChildOfClass("UIStroke")
	local function textColor(t)
		return (select(2, Kit.palette(t, obj.Style, st)))
	end
	theme:Bind(frame, { BackgroundColor3 = function(t) return (Kit.palette(t, obj.Style, st)) end })
	theme:Bind(stroke, { Color = function(t) return (select(3, Kit.palette(t, obj.Style, st))) end })
	theme:Bind(title, { TextColor3 = textColor })
	if desc then
		theme:Bind(desc, {
			TextColor3 = function(t)
				if obj.Style == "Secondary" then
					return t:Get("TextDim")
				end
				return textColor(t):Lerp(select(1, Kit.palette(t, obj.Style, st)), 0.25)
			end,
		})
	end
	local icon
	if opts.Icon then
		icon = ctx.Icons:Create(opts.Icon, 16, frame, "Text", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0, desc and 17 or 19),
		})
		ctx.Icons:SetToken(icon, textColor, 0)
	end

	-- loading spinner: ring with a rotating transparency gradient
	local spinner = Util.make("Frame", {
		Name = "Spinner", BackgroundTransparency = 1, Visible = false, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(16, 16), Parent = frame,
	})
	Kit.pill(spinner)
	local ring = Util.make("UIStroke", { Thickness = 2, Parent = spinner })
	theme:Bind(ring, { Color = textColor })
	local grad = Util.make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = ring,
	})
	local spin
	local function refresh()
		theme:Update(frame, ctx:Dur(0.1))
		theme:Update(stroke, ctx:Dur(0.1))
		theme:Update(title, ctx:Dur(0.1))
		if desc then
			theme:Update(desc, ctx:Dur(0.1))
		end
		theme:Update(ring, 0)
		if icon then
			ctx.Icons:SetToken(icon, textColor, ctx:Dur(0.1))
		end
	end
	obj._janitor:Add(function()
		if spin then
			spin:Cancel()
		end
	end)

	function obj:SetLoading(on)
		on = on and true or false
		if on == loading then
			return
		end
		loading = on
		spinner.Visible = on
		if on then
			spin = TweenService:Create(grad, TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
			spin:Play()
		elseif spin then
			spin:Cancel()
			spin = nil
			grad.Rotation = 0
		end
	end
	function obj:IsLoading()
		return loading
	end
	function obj:SetStyle(name)
		if STYLES[name] then
			self.Style = name
			refresh()
		end
	end
	function obj:SetDescription(text)
		if desc then
			desc.Text = tostring(text)
		end
	end
	function obj:SetValue(text)
		self:SetName(text)
	end
	function obj:GetValue()
		return self.Name
	end

	obj._janitor:Connect(hit.MouseEnter, function()
		st.hover = true
		refresh()
	end)
	obj._janitor:Connect(hit.MouseLeave, function()
		st.hover, st.down = false, false
		refresh()
	end)
	obj._janitor:Connect(hit.MouseButton1Down, function()
		st.down = true
		refresh()
	end)
	obj._janitor:Connect(hit.MouseButton1Up, function()
		st.down = false
		refresh()
	end)
	obj._janitor:Connect(hit.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			st.hover, st.down = false, false
			refresh()
		end
	end)
	obj._janitor:Connect(hit.Activated, function()
		if obj._disabled or loading then
			return
		end
		if opts.AutoLoading then
			obj:SetLoading(true)
			task.spawn(function()
				local ok, err = pcall(opts.Callback or function() end)
				if not ok then
					warn("[Library] callback error: " .. tostring(err))
				end
				if not obj._destroyed then
					obj:SetLoading(false)
					obj.Changed:Fire()
				end
			end)
		else
			obj:Emit()
		end
	end)
	return Kit.finish(obj)
end

-- opts.Buttons = { { Name, Icon, Style, Callback, Disabled } ... }; omit Name for an icon-only button.
function Button.newGroup(ctx, section, opts)
	assert(type(opts.Buttons) == "table" and #opts.Buttons > 0, "ButtonGroup needs a Buttons array")
	local frame = Util.make("Frame", {
		Name = "ButtonGroup", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, opts.Height or 34),
	})
	local layout = Kit.list(frame, 6, Enum.FillDirection.Horizontal)
	local obj = Kit.component(ctx, section, "ButtonGroup", opts, frame)
	obj.Buttons = {}
	local n = #opts.Buttons
	for i, b in opts.Buttons do
		local handle = Kit.button(ctx, frame, {
			Text = b.Name, Icon = b.Icon, Style = STYLES[b.Style] and b.Style or "Secondary", LayoutOrder = i,
			Size = UDim2.new(1 / n, -6 * (n - 1) / n, 1, 0), Callback = function()
				Util.safeCall(b.Callback)
				obj.Changed:Fire(i, b.Name)
			end,
		})
		if b.Disabled then
			handle:SetDisabled(true)
		end
		obj.Buttons[i] = handle
	end
	layout.Padding = UDim.new(0, 6)
	function obj:GetValue()
		return #self.Buttons
	end
	function obj:SetValue() end
	return Kit.finish(obj)
end

return Button

--!nonstrict
-- Keybind: rebinding, Toggle/Hold/Press modes, clear, conflict handling.
-- Callback(active, key): Toggle -> new toggle state, Hold -> true on press / false on release, Press -> true.
-- Changed(key) fires when the binding changes. Activated(active) fires on activation.
-- Conflict option: "Warn" (default), "Block", "Replace", "Allow".
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")
local UserInputService = game:GetService("UserInputService")

local Keybind = {}

local ALIASES = {
	LeftShift = "LShift", RightShift = "RShift", LeftControl = "LCtrl", RightControl = "RCtrl",
	LeftAlt = "LAlt", RightAlt = "RAlt", MouseButton1 = "MB1", MouseButton2 = "MB2", MouseButton3 = "MB3",
	Return = "Enter", Backspace = "Bksp", Escape = "Esc", Delete = "Del", Insert = "Ins",
	PageUp = "PgUp", PageDown = "PgDn", Semicolon = ";", Comma = ",", Period = ".", Slash = "/",
}
local MODES = { Toggle = true, Hold = true, Press = true }

local function keyName(k)
	if not k then
		return "None"
	end
	return ALIASES[k.Name] or k.Name
end

local function parseBind(v)
	if typeof(v) == "EnumItem" and (v.EnumType == Enum.KeyCode or v.EnumType == Enum.UserInputType) then
		return v
	end
	if type(v) == "string" then
		local ok, k = pcall(function() return Enum.KeyCode[v] end)
		if ok and k and k ~= Enum.KeyCode.Unknown then
			return k
		end
		local ok2, u = pcall(function() return Enum.UserInputType[v] end)
		if ok2 and u then
			return u
		end
	end
	return nil
end

local function matches(bind, input)
	if not bind then
		return false
	end
	if bind.EnumType == Enum.KeyCode then
		return input.KeyCode == bind
	end
	return input.UserInputType == bind
end

function Keybind.new(ctx, section, opts)
	Kit.expect("Keybind", opts, { Name = "string", Description = "string", Mode = "string", Conflict = "string", Callback = "function" })
	local theme = ctx.Theme
	local frame, title, desc = Kit.row(ctx, opts, { ControlWidth = 140 })
	local obj = Kit.component(ctx, section, "Keybind", opts, frame)
	obj.Activated = Util.Signal.new()
	obj._janitor:Add(obj.Activated)

	local bind = parseBind(opts.Default)
	local mode = MODES[opts.Mode] and opts.Mode or "Toggle"
	local conflictMode = opts.Conflict or "Warn"
	local state, listening, conflict, boundAt = false, false, false, 0

	local box = Util.make("TextButton", {
		Name = "Key", Text = "", AutoButtonColor = false, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(78, 24), Parent = frame,
	})
	theme:Bind(box, { BackgroundColor3 = "Background" })
	Kit.corner(ctx, box, -3)
	local stroke = Kit.stroke(ctx, box, "Border")
	local keyLabel = Kit.text(ctx, box, {
		Size = UDim2.new(1, -18, 1, 0), Position = UDim2.fromOffset(8, 0), TextXAlignment = Enum.TextXAlignment.Center,
	}, function(t) return (listening and t:Get("Accent")) or (bind and t:Get("Text")) or t:Get("TextDim") end, "monoSmall")
	local clear = Util.make("TextButton", {
		Name = "Clear", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -3, 0.5, 0), Size = UDim2.fromOffset(16, 16), Parent = box,
	})
	ctx.Icons:Create("close", 8, clear, "TextDim", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	theme:Bind(stroke, {
		Color = function(t)
			return (listening and t:Get("Accent")) or (conflict and t:Get("Warning")) or t:Get("Border")
		end,
	})
	local modeLabel = Kit.text(ctx, frame, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -96, 0.5, 0), Size = UDim2.fromOffset(46, 14),
		TextXAlignment = Enum.TextXAlignment.Right,
	}, "TextDim", "small")
	obj.Hit = box

	local function render()
		keyLabel.Text = listening and "..." or keyName(bind)
		clear.Visible = bind ~= nil and not listening
		modeLabel.Text = mode
		theme:Update(keyLabel, 0)
		theme:Update(stroke, ctx:Dur(0.1))
	end

	local function findConflict(key)
		if not key then
			return nil
		end
		for other in ctx.Keybinds do
			if other ~= obj and other:GetValue() == key then
				return other
			end
		end
		return nil
	end
	function obj:_updateConflict()
		local c = bind ~= nil and findConflict(bind) ~= nil and conflictMode ~= "Allow"
		if c ~= conflict then
			conflict = c
			render()
		end
	end

	function obj:SetValue(v, silent)
		local new = parseBind(v)
		if new and conflictMode ~= "Allow" then
			local other = findConflict(new)
			if other then
				if conflictMode == "Block" then
					ctx:Notify({ Title = "Key already in use", Content = keyName(new) .. " is bound to " .. tostring(other.Name), Type = "Warning" })
					render()
					return false
				elseif conflictMode == "Replace" then
					other:SetValue(nil)
				else
					ctx:Notify({ Title = "Key conflict", Content = keyName(new) .. " is also bound to " .. tostring(other.Name), Type = "Warning", Duration = 3 })
				end
			end
		end
		bind = new
		state = false
		render()
		ctx:_refreshKeybindConflicts()
		if not silent then
			self.Changed:Fire(bind)
			Util.safeCall(opts.OnBindChanged, bind)
		end
		return true
	end
	function obj:GetValue()
		return bind
	end
	function obj:GetKeyName()
		return keyName(bind)
	end
	function obj:SetMode(m)
		if MODES[m] then
			mode, state = m, false
			render()
		end
	end
	function obj:GetMode()
		return mode
	end
	function obj:GetState()
		return state
	end
	function obj:SetState(on)
		state = on and true or false
		self.Activated:Fire(state)
		Util.safeCall(opts.Callback, state, bind)
	end
	function obj:ConfigGet()
		return { key = bind, mode = mode }
	end
	function obj:ConfigSet(data)
		if type(data) == "table" then
			self:SetMode(data.mode)
			self:SetValue(data.key, false)
		end
	end
	function obj:OnDestroy()
		ctx.Keybinds[self] = nil
		ctx:_refreshKeybindConflicts()
	end

	local function stopListening()
		listening = false
		render()
	end
	obj._janitor:Connect(box.Activated, function()
		if obj._disabled or listening then
			return
		end
		listening = true
		render()
	end)
	obj._janitor:Connect(clear.Activated, function()
		if not obj._disabled then
			obj:SetValue(nil)
		end
	end)
	obj._janitor:Connect(box.MouseButton2Click, function()
		if obj._disabled or listening or os.clock() - boundAt < 0.3 then
			return
		end
		local items = {}
		for _, m in { "Toggle", "Hold", "Press" } do
			items[#items + 1] = {
				Name = (mode == m and "✔ " or "    ") .. m,
				Callback = function()
					obj:SetMode(m)
				end,
			}
		end
		items[#items + 1] = { Separator = true }
		items[#items + 1] = {
			Name = "Clear binding", Danger = true, Disabled = bind == nil,
			Callback = function()
				obj:SetValue(nil)
			end,
		}
		ctx:ContextMenu(items, { Position = UserInputService:GetMouseLocation() })
	end)

	obj._janitor:Connect(UserInputService.InputBegan, function(input, processed)
		if listening then
			if input.KeyCode == Enum.KeyCode.Escape then
				stopListening()
			elseif input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
				listening = false
				boundAt = os.clock()
				obj:SetValue(nil)
			elseif input.KeyCode ~= Enum.KeyCode.Unknown then
				listening = false
				boundAt = os.clock()
				obj:SetValue(input.KeyCode)
			elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
				listening = false
				boundAt = os.clock()
				obj:SetValue(input.UserInputType)
			end
			return
		end
		if processed or obj._disabled or not matches(bind, input) then
			return
		end
		if mode == "Toggle" then
			state = not state
		elseif mode == "Hold" then
			state = true
		else
			state = true
		end
		obj.Activated:Fire(state)
		Util.safeCall(opts.Callback, state, bind)
	end)
	obj._janitor:Connect(UserInputService.InputEnded, function(input)
		if mode == "Hold" and state and matches(bind, input) then
			state = false
			obj.Activated:Fire(false)
			Util.safeCall(opts.Callback, false, bind)
		end
	end)

	ctx.Keybinds[obj] = true
	render()
	obj:_updateConflict()
	return Kit.finish(obj)
end

return Keybind

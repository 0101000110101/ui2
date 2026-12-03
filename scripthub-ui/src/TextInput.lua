--!nonstrict
-- TextInput: single-line, multiline, numeric. Placeholder, validation, clear button.
-- Callback(value) fires when the box loses focus (or on every edit with Live = true).
-- Validate(text) -> boolean | (boolean, message). Numeric inputs return numbers and honor Min/Max.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")

local TextInput = {}

function TextInput.new(ctx, section, opts)
	Kit.expect("TextInput", opts, {
		Name = "string", Description = "string", Placeholder = "string", Multiline = "boolean",
		Numeric = "boolean", Min = "number", Max = "number", MaxLength = "number", Validate = "function", Callback = "function",
	})
	local theme = ctx.Theme
	local multiline, numeric = opts.Multiline == true, opts.Numeric == true
	local hasName = opts.Name ~= nil
	local boxH = multiline and (opts.Height or 90) or 26
	local rowH
	if multiline then
		rowH = (hasName and 30 or 8) + boxH + 8
	else
		rowH = hasName and 38 or 40
	end
	local frame = Kit.row(ctx, opts, { Height = rowH, ControlWidth = multiline and 0 or (hasName and 180 or 0), TitleY = multiline and 8 or nil })
	local obj = Kit.component(ctx, section, "TextInput", opts, frame)

	local box = Util.make("Frame", { Name = "Box", BorderSizePixel = 0, Parent = frame })
	if multiline then
		box.Position = UDim2.fromOffset(10, hasName and 30 or 8)
		box.Size = UDim2.new(1, -20, 0, boxH)
	elseif hasName then
		box.AnchorPoint = Vector2.new(1, 0.5)
		box.Position = UDim2.new(1, -10, 0.5, 0)
		box.Size = UDim2.fromOffset(180, 26)
	else
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Position = UDim2.fromScale(0.5, 0.5)
		box.Size = UDim2.new(1, -20, 0, 26)
	end
	theme:Bind(box, { BackgroundColor3 = "Background" })
	Kit.corner(ctx, box, -3)
	local stroke = Kit.stroke(ctx, box, "Border")
	local input = Kit.text(ctx, box, {
		Name = "Input", Position = UDim2.fromOffset(8, multiline and 4 or 0), Size = UDim2.new(1, -(multiline and 16 or 30), 1, multiline and -8 or 0),
		PlaceholderText = opts.Placeholder or "", ClearTextOnFocus = false, MultiLine = multiline, TextWrapped = multiline,
		TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center, ClipsDescendants = true,
		TextTruncate = Enum.TextTruncate.None,
	}, "Text", multiline and "mono" or "body", "TextBox")
	theme:Bind(input, { PlaceholderColor3 = "TextDim" })
	local clear = Util.make("TextButton", {
		Name = "Clear", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, multiline and 4 or 5),
		Size = UDim2.fromOffset(16, 16), Visible = false, Parent = box,
	})
	ctx.Icons:Create("close", 9, clear, "TextDim", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })

	local value = numeric and (tonumber(opts.Default) or 0) or tostring(opts.Default or "")
	local function format(v)
		return numeric and tostring(v) or v
	end
	local function show(v)
		input.Text = format(v)
		clear.Visible = input.Text ~= ""
	end
	local function flash()
		theme:Bind(stroke, { Color = "Error" })
		theme:Update(stroke, 0)
		task.delay(0.9, function()
			if not obj._destroyed then
				theme:Bind(stroke, { Color = input:IsFocused() and "Accent" or "Border" })
				theme:Update(stroke, ctx:Dur(0.2))
			end
		end)
	end

	-- returns accepted value or nil, message
	local function normalize(raw)
		if numeric then
			local n = tonumber(raw)
			if not n or n ~= n or n == math.huge or n == -math.huge then
				return nil, "Enter a valid number"
			end
			if opts.Min then
				n = math.max(n, opts.Min)
			end
			if opts.Max then
				n = math.min(n, opts.Max)
			end
			raw = n
		elseif opts.MaxLength then
			raw = string.sub(raw, 1, opts.MaxLength)
		end
		if opts.Validate then
			local ok, a, b = pcall(opts.Validate, raw)
			if not ok then
				return nil, "Validation error"
			end
			if a == false then
				return nil, b or "Invalid value"
			end
		end
		return raw
	end

	local function commit(raw, silent)
		local v, msg = normalize(raw)
		if v == nil then
			flash()
			if msg and not silent and opts.NotifyInvalid then
				ctx:Notify({ Title = obj.Name or "Input", Content = msg, Type = "Warning", Duration = 3 })
			end
			show(value)
			return false
		end
		local changed = v ~= value
		value = v
		show(v)
		if changed and not silent then
			obj:Emit(v)
		end
		return true
	end

	obj._janitor:Connect(input.Focused, function()
		theme:Bind(stroke, { Color = "Accent" })
		theme:Update(stroke, ctx:Dur(0.1))
	end)
	obj._janitor:Connect(input.FocusLost, function()
		theme:Bind(stroke, { Color = "Border" })
		theme:Update(stroke, ctx:Dur(0.1))
		commit(input.Text, false)
	end)
	obj._janitor:Connect(input:GetPropertyChangedSignal("Text"), function()
		clear.Visible = input.Text ~= ""
		if opts.MaxLength and not numeric and #input.Text > opts.MaxLength then
			input.Text = input.Text:sub(1, opts.MaxLength)
		end
		if opts.Live and not numeric and input:IsFocused() then
			obj.Changed:Fire(input.Text)
			Util.safeCall(opts.Callback, input.Text)
		end
	end)
	obj._janitor:Connect(clear.Activated, function()
		if obj._disabled then
			return
		end
		local reset = numeric and (tonumber(opts.Default) or opts.Min or 0) or ""
		commit(tostring(reset), false)
		if input:IsFocused() then
			input.Text = ""
		end
	end)

	function obj:SetValue(v, silent)
		commit(tostring(v), silent)
	end
	function obj:GetValue()
		return value
	end
	function obj:SetPlaceholder(text)
		input.PlaceholderText = tostring(text)
	end
	function obj:Focus()
		input:CaptureFocus()
	end
	function obj:GetText()
		return input.Text
	end

	show(value)
	return Kit.finish(obj, value)
end

return TextInput

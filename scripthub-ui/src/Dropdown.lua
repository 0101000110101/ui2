--!nonstrict
-- Dropdown: single or multi select, searchable, scrollable, dynamic options.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")

local Dropdown = {}
local ITEM_H = 28

function Dropdown.new(ctx, section, opts)
	Kit.expect("Dropdown", opts, {
		Name = "string", Description = "string", Options = "table", Multi = "boolean", Searchable = "boolean",
		MaxVisible = "number", Placeholder = "string", Callback = "function",
	})
	local theme = ctx.Theme
	local multi = opts.Multi == true
	local options, has, selected = {}, {}, {}
	local frame, title, desc, hit = Kit.row(ctx, opts, { Hit = true, ControlWidth = 160 })
	local obj = Kit.component(ctx, section, "Dropdown", opts, frame)
	obj.Hit = hit
	Kit.interactive(ctx, obj, frame, hit)

	local box = Util.make("Frame", {
		Name = "Box", BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(160, 26), Parent = frame,
	})
	theme:Bind(box, { BackgroundColor3 = "Background" })
	Kit.corner(ctx, box, -3)
	local boxStroke = Kit.stroke(ctx, box, "Border")
	local function ordered()
		local out = {}
		for _, o in options do
			if selected[o] then
				out[#out + 1] = o
			end
		end
		return out
	end
	local label = Kit.text(ctx, box, {
		Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -28, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
	}, function(t)
		return next(selected) and t:Get("Text") or t:Get("TextDim")
	end, "body")
	local chevron = ctx.Icons:Create("chevron-down", 10, box, "TextDim", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0),
	})

	local function refreshLabel()
		local sel = ordered()
		local text
		if #sel == 0 then
			text = opts.Placeholder or "Select..."
		elseif multi then
			text = #sel <= 2 and table.concat(sel, ", ") or (#sel .. " selected")
		else
			text = sel[1]
		end
		label.Text = text
		theme:Update(label, 0)
	end
	local function getValue()
		local sel = ordered()
		return multi and sel or sel[1]
	end

	local handle, refreshButtons
	local function close()
		if handle then
			handle:Close()
		end
	end
	local function pick(o)
		local before = getValue()
		if multi then
			selected[o] = (not selected[o]) or nil
		else
			if selected[o] then
				close()
				return
			end
			selected = { [o] = true }
		end
		refreshLabel()
		if refreshButtons then
			refreshButtons()
		end
		if before ~= getValue() or multi then
			obj:Emit(getValue())
		end
		if not multi then
			close()
		end
	end

	local function open()
		if handle then
			close()
			return
		end
		local width = math.max(box.AbsoluteSize.X, 170)
		local searchH = opts.Searchable and 36 or 0
		local maxVisible = opts.MaxVisible or 6
		local function listHeight(count)
			return count == 0 and 34 or (math.min(count, maxVisible) * ITEM_H + 8)
		end
		local popup = Util.make("Frame", { Name = "DropdownList", BorderSizePixel = 0, Size = UDim2.fromOffset(width, searchH + listHeight(#options)) })
		theme:Bind(popup, { BackgroundColor3 = "Panel" })
		Kit.corner(ctx, popup, -1)
		Kit.stroke(ctx, popup, "Border")
		local list = Util.make("ScrollingFrame", {
			Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, searchH),
			Size = UDim2.new(1, 0, 0, listHeight(#options)), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = popup,
		})
		theme:Bind(list, { ScrollBarImageColor3 = "TextDim" })
		Kit.pad(list, 4, 4, 4, 4)
		Kit.list(list, 0)
		if #options == 0 then
			Kit.text(ctx, list, { Text = "No options", Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Center }, "TextDim", "body")
		end
		local buttons = {}
		for i, o in options do
			local st = { hover = false }
			local btn = Util.make("TextButton", {
				Name = o, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i, Size = UDim2.new(1, 0, 0, ITEM_H), Parent = list,
			})
			Kit.corner(ctx, btn, -3)
			theme:Bind(btn, {
				BackgroundColor3 = "SurfaceHover",
				BackgroundTransparency = function() return st.hover and 0 or 1 end,
			})
			local mark
			if multi then
				local cb = Util.make("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(14, 14), Parent = btn })
				Kit.corner(ctx, cb, -4)
				local cbs = Kit.stroke(ctx, cb, "Border")
				theme:Bind(cb, { BackgroundColor3 = function(t) return selected[o] and t:Get("Accent") or t:Get("Background") end })
				theme:Bind(cbs, { Color = function(t) return selected[o] and t:Get("Accent") or t:Get("Border") end })
				mark = ctx.Icons:Create("check", 10, cb, "AccentText", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
				buttons[o] = { btn = btn, cb = cb, cbs = cbs, mark = mark }
			else
				buttons[o] = { btn = btn }
			end
			local text = Kit.text(ctx, btn, {
				Text = o, Position = UDim2.fromOffset(multi and 30 or 10, 0), Size = UDim2.new(1, -40, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
			}, function(t) return selected[o] and (multi and t:Get("Text") or t:Get("Accent")) or t:Get("Text") end, "body")
			buttons[o].text = text
			if not multi then
				buttons[o].dot = Util.make("Frame", {
					BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(6, 6), Visible = selected[o] == true, Parent = btn,
				})
				Kit.pill(buttons[o].dot)
				theme:Bind(buttons[o].dot, { BackgroundColor3 = "Accent" })
			end
			btn.MouseEnter:Connect(function()
				st.hover = true
				theme:Update(btn, ctx:Dur(0.08))
			end)
			btn.MouseLeave:Connect(function()
				st.hover = false
				theme:Update(btn, ctx:Dur(0.08))
			end)
			btn.Activated:Connect(function()
				pick(o)
			end)
		end
		refreshButtons = function()
			for o, b in buttons do
				if b.cb then
					theme:Update(b.cb, ctx:Dur(0.1))
					theme:Update(b.cbs, ctx:Dur(0.1))
				end
				if b.mark then
					b.mark.Visible = selected[o] == true
				end
				if b.dot then
					b.dot.Visible = selected[o] == true
				end
				theme:Update(b.text, 0)
			end
		end
		for o, b in buttons do
			if b.mark then
				b.mark.Visible = selected[o] == true
			end
		end
		if opts.Searchable then
			local sb = Util.make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 24), Parent = popup })
			theme:Bind(sb, { BackgroundColor3 = "Background" })
			Kit.corner(ctx, sb, -3)
			Kit.stroke(ctx, sb, "Border")
			ctx.Icons:Create("search", 12, sb, "TextDim", { Position = UDim2.fromOffset(7, 6) })
			local input = Kit.text(ctx, sb, {
				PlaceholderText = "Search...", Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -32, 1, 0),
				ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd,
			}, "Text", "body", "TextBox")
			theme:Bind(input, { PlaceholderColor3 = "TextDim" })
			input:GetPropertyChangedSignal("Text"):Connect(function()
				local q = input.Text:lower()
				local count = 0
				for o, b in buttons do
					local show = q == "" or o:lower():find(q, 1, true) ~= nil
					b.btn.Visible = show
					if show then
						count += 1
					end
				end
				local lh = listHeight(count)
				list.Size = UDim2.new(1, 0, 0, lh)
				popup.Size = UDim2.fromOffset(width, searchH + lh)
			end)
			task.defer(function()
				if input.Parent then
					input:CaptureFocus()
				end
			end)
		end
		ctx:Tween(chevron, { Rotation = 180 }, 0.15)
		theme:Bind(boxStroke, { Color = "Accent" })
		theme:Update(boxStroke, ctx:Dur(0.1))
		handle = ctx.Overlay:Open(box, popup, {
			Width = width, Height = searchH + listHeight(#options), AlignRight = true,
			OnClose = function()
				handle, refreshButtons = nil, nil
				if not obj._destroyed then
					ctx:Tween(chevron, { Rotation = 0 }, 0.15)
					theme:Bind(boxStroke, { Color = "Border" })
					theme:Update(boxStroke, ctx:Dur(0.1))
				end
			end,
		})
	end

	local function setOptions(list, keep)
		options, has = {}, {}
		for _, o in list do
			local s = tostring(o)
			if not has[s] then
				has[s] = true
				options[#options + 1] = s
			end
		end
		local before = getValue()
		local kept = {}
		if keep then
			for o in selected do
				if has[o] then
					kept[o] = true
				end
			end
		end
		selected = kept
		close()
		refreshLabel()
		return before ~= getValue()
	end

	function obj:SetOptions(list, keepSelection, silent)
		if type(list) ~= "table" then
			warn("[Library] Dropdown:SetOptions expects an array")
			return
		end
		local changed = setOptions(list, keepSelection ~= false)
		if changed and not silent then
			self:Emit(getValue())
		end
	end
	function obj:GetOptions()
		return table.clone(options)
	end
	function obj:SetValue(v, silent)
		local new = {}
		if multi then
			if type(v) == "string" then
				v = { v }
			end
			for k, x in v or {} do
				local name = type(k) == "number" and x or (x == true and k or nil)
				if type(name) == "string" and has[name] then
					new[name] = true
				end
			end
		else
			if type(v) == "table" then
				v = v[1]
			end
			if type(v) == "string" and has[v] then
				new[v] = true
			end
		end
		selected = new
		refreshLabel()
		if refreshButtons then
			refreshButtons()
		end
		if not silent then
			self:Emit(getValue())
		end
	end
	function obj:GetValue()
		return getValue()
	end
	function obj:Open()
		if not handle then
			open()
		end
	end
	function obj:Close()
		close()
	end
	function obj:OnDestroy()
		close()
	end

	obj._janitor:Connect(hit.Activated, function()
		if not obj._disabled then
			open()
		end
	end)
	setOptions(opts.Options or {}, false)
	if opts.Default ~= nil then
		obj:SetValue(opts.Default, true)
	end
	return Kit.finish(obj, getValue())
end

return Dropdown

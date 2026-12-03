--!nonstrict
-- Window: draggable/resizable/minimizable main window with sidebar navigation, plus Tab (pages, subtabs, search).
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")
local Section = Import("Section")
local Misc = Import("Misc")
local UserInputService = game:GetService("UserInputService")

local View = Section.View
local TITLE_H = 40
local COMPACT_BELOW = 480

local Tab = {}
Tab.__index = Tab
local Window = {}
Window.__index = Window

----------------------------------------------------------------------------
-- Tab
----------------------------------------------------------------------------
function Tab.new(window, opts)
	local lib = window.Library
	local theme = lib.Theme
	local self = setmetatable({
		Window = window, Library = lib, Name = tostring(opts.Name or "Tab"), Description = opts.Description,
		Icon = opts.Icon, Columns = opts.Columns or 1, Views = {}, Chips = {}, Active = false,
		_visible = true, _hover = false, _janitor = Util.Janitor.new(), _hasSearch = false, _currentView = nil,
	}, Tab)

	-- sidebar button ----------------------------------------------------
	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local btnH = hasDesc and 44 or 34
	local btn = Util.make("TextButton", {
		Name = "Tab_" .. self.Name, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = window:_nextOrder(),
		Size = UDim2.new(1, 0, 0, btnH), Parent = window.TabList,
	})
	Kit.corner(lib, btn, -2)
	theme:Bind(btn, {
		BackgroundColor3 = function(t) return self.Active and t:Get("Surface") or t:Get("SurfaceHover") end,
		BackgroundTransparency = function() return self.Active and 0 or (self._hover and 0.35 or 1) end,
	})
	self.Button = btn
	local indicator = Util.make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 0), Parent = btn,
	})
	Kit.pill(indicator)
	theme:Bind(indicator, { BackgroundColor3 = "Accent" })
	self.Indicator = indicator
	local iconX = 12
	self.IconHolder = lib.Icons:Create(opts.Icon or "dot", 16, btn, "TextDim", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, iconX, 0.5, 0),
	})
	self.NameLabel = Kit.text(lib, btn, {
		Text = self.Name, Position = UDim2.fromOffset(iconX + 24, hasDesc and 5 or 0), Size = UDim2.new(1, -(iconX + 32), 0, hasDesc and 16 or btnH),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, function(t) return self.Active and t:Get("Text") or t:Get("TextDim") end, "bold")
	if hasDesc then
		self.DescLabel = Kit.text(lib, btn, {
			Text = opts.Description, Position = UDim2.fromOffset(iconX + 24, 22), Size = UDim2.new(1, -(iconX + 32), 0, 14),
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, "TextDim", "small")
	end

	-- page --------------------------------------------------------------
	self.Page = Util.make("CanvasGroup", {
		Name = "Page_" .. self.Name, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		Visible = false, GroupTransparency = 1, Parent = window.Content,
	})
	self.Header = Util.make("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), Parent = self.Page })
	self.Scroll = Util.make("ScrollingFrame", {
		Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarImageTransparency = 0.3, Parent = self.Page,
	})
	theme:Bind(self.Scroll, { ScrollBarImageColor3 = "TextDim" })
	Kit.pad(self.Scroll, 12, 12, 12, 12)
	self.Default = View.new(lib, self, self.Scroll, self.Columns)
	self.Views[1] = self.Default

	self._janitor:Connect(btn.MouseEnter, function()
		self._hover = true
		theme:Update(btn, lib:Dur(0.1))
	end)
	self._janitor:Connect(btn.MouseLeave, function()
		self._hover = false
		theme:Update(btn, lib:Dur(0.1))
	end)
	self._janitor:Connect(btn.Activated, function()
		window:SelectTab(self)
	end)
	self._janitor:Add(btn)
	self._janitor:Add(self.Page)
	self:_applyCompact(window.Compact)
	if opts.Visible == false then
		self:SetVisible(false)
	end
	return self
end

function Tab:_applyCompact(compact)
	self.NameLabel.Visible = not compact
	if self.DescLabel then
		self.DescLabel.Visible = not compact
	end
	self.IconHolder.Position = compact and UDim2.new(0.5, -8, 0.5, 0) or UDim2.new(0, 12, 0.5, 0)
end

function Tab:_refresh(animated)
	local lib, theme = self.Library, self.Library.Theme
	local d = animated and 0.15 or 0
	theme:Update(self.Button, lib:Dur(d))
	theme:Update(self.NameLabel, lib:Dur(d))
	lib.Icons:SetToken(self.IconHolder, self.Active and "Accent" or "TextDim", lib:Dur(d))
	lib:Tween(self.Indicator, { Size = UDim2.fromOffset(3, self.Active and 18 or 0) }, d)
end

function Tab:_layoutHeader()
	local h = 0
	if self._searchBar then
		h += 42
	end
	if #self.Chips > 0 then
		h += 38
	end
	if h > 0 then
		h += 4
	end
	self.Header.Size = UDim2.new(1, 0, 0, h)
	self.Scroll.Position = UDim2.fromOffset(0, h)
	self.Scroll.Size = UDim2.new(1, 0, 1, -h)
end

function Tab:_holder()
	if #self.Chips > 0 and not self._general then
		self._general = self.Default
		self:_addChip("General", self.Default, true)
	end
	return self._general or self.Default
end

function Tab:CreateSection(opts)
	return self:_holder():CreateSection(opts)
end

-- Subtabs render as a chip row; each owns its own columns of sections.
function Tab:CreateSubTab(opts)
	opts = type(opts) == "string" and { Name = opts } or opts or {}
	local lib, theme = self.Library, self.Library.Theme
	if #self.Chips == 0 then
		self.ChipRow = Util.make("ScrollingFrame", {
			Name = "Chips", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(12, self._searchBar and 54 or 12),
			Size = UDim2.new(1, -24, 0, 30), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, Parent = self.Header,
		})
		local layout = Kit.list(self.ChipRow, 6, Enum.FillDirection.Horizontal)
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		-- tab-level sections created before the first subtab become the "General" subtab
		if #self.Default.Sections > 0 then
			self._general = self.Default
			self:_addChip(opts.GeneralName or "General", self.Default)
		else
			self.Default:SetVisible(false)
		end
	end
	local view = View.new(lib, self, self.Scroll, opts.Columns or self.Columns)
	view:SetVisible(false)
	self.Views[#self.Views + 1] = view
	self:_addChip(tostring(opts.Name or "Subtab"), view)
	if not self._current then
		self:SelectView(view)
	end
	self:_layoutHeader()
	return view
end

function Tab:_addChip(name, view, first)
	local lib, theme = self.Library, self.Library.Theme
	local chip = Util.make("TextButton", {
		Name = name, Text = "", AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = first and 0 or (#self.Chips + 1),
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), Parent = self.ChipRow,
	})
	Kit.pill(chip)
	Kit.pad(chip, 12, 0, 12, 0)
	local entry = { Chip = chip, View = view }
	theme:Bind(chip, {
		BackgroundColor3 = function(t) return self._current == view and t:Get("SurfaceActive") or t:Get("Surface") end,
	})
	local label = Kit.text(lib, chip, {
		Text = name, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26),
	}, function(t) return self._current == view and t:Get("Accent") or t:Get("TextDim") end, "smallBold")
	entry.Label = label
	self._janitor:Connect(chip.Activated, function()
		self:SelectView(view)
	end)
	table.insert(self.Chips, entry)
	if not self._current and view == self.Default then
		self._current = view
	end
end

function Tab:SelectView(view)
	local lib, theme = self.Library, self.Library.Theme
	self._current = view
	for _, v in self.Views do
		v:SetVisible(v == view)
	end
	for _, e in self.Chips do
		theme:Update(e.Chip, lib:Dur(0.12))
		theme:Update(e.Label, lib:Dur(0.12))
	end
	self.Scroll.CanvasPosition = Vector2.zero
end

function Tab:CreateSearchBar(opts)
	opts = type(opts) == "table" and opts or {}
	if self._searchBar then
		return self._searchBar
	end
	local bar = Misc.SearchBar(self.Library, self, opts)
	bar.Frame.Position = UDim2.fromOffset(12, 12)
	bar.Frame.Size = UDim2.new(1, -24, 0, 34)
	bar.Frame.Parent = self.Header
	self._searchBar = bar
	if self.ChipRow then
		self.ChipRow.Position = UDim2.fromOffset(12, 54)
	end
	self:_layoutHeader()
	return bar
end

function Tab:_removeComponent()
	self._searchBar = nil
	self:_layoutHeader()
end

function Tab:_applyFilter(q)
	local any = false
	for _, v in self.Views do
		if v:_applyFilter(q) then
			any = true
		end
	end
	return any
end

function Tab:SetVisible(v)
	self._visible = v and true or false
	self.Button.Visible = self._visible and not self._filtered
	if not self._visible and self.Active then
		self.Window:_selectFirstVisible(self)
	end
end

function Tab:Select()
	self.Window:SelectTab(self)
end

function Tab:SetName(text)
	self.Name = tostring(text)
	self.NameLabel.Text = self.Name
end

function Tab:Destroy()
	local w = self.Window
	local i = table.find(w.Tabs, self)
	if i then
		table.remove(w.Tabs, i)
	end
	if w.ActiveTab == self then
		w.ActiveTab = nil
		w:_selectFirstVisible(self)
	end
	for _, v in self.Views do
		v:Destroy()
	end
	self._janitor:Destroy()
end

----------------------------------------------------------------------------
-- Window
----------------------------------------------------------------------------
function Window.new(lib, o)
	local theme = lib.Theme
	local vp = lib:Viewport()
	local size = o.Size or UDim2.fromOffset(650, 450)
	local minSize = o.MinSize or Vector2.new(360, 260)
	local w = size.X.Scale * vp.X + size.X.Offset
	local h = size.Y.Scale * vp.Y + size.Y.Offset
	w = math.clamp(w, minSize.X, math.max(minSize.X, vp.X - 20))
	h = math.clamp(h, minSize.Y, math.max(minSize.Y, vp.Y - 20))

	local self = setmetatable({
		Library = lib, Options = o, Tabs = {}, ActiveTab = nil, Compact = false, MinSize = minSize, MaxSize = o.MaxSize,
		ToggleKey = o.ToggleKey, _visible = true, _minimized = false, _destroyed = false, _orderCounter = 0, _version = 0,
		_size = Vector2.new(w, h), _janitor = Util.Janitor.new(),
		Shown = Util.Signal.new(), Hidden = Util.Signal.new(), Resized = Util.Signal.new(), Closed = Util.Signal.new(),
	}, Window)
	self._janitor:Add(self.Shown)
	self._janitor:Add(self.Hidden)
	self._janitor:Add(self.Resized)
	self._janitor:Add(self.Closed)
	self.Changed = Util.Signal.new()
	self._janitor:Add(self.Changed)

	local main = Util.make("CanvasGroup", {
		Name = "Window", BorderSizePixel = 0, GroupTransparency = 1, Size = UDim2.fromOffset(w, h),
		Position = o.Position or UDim2.fromOffset(math.floor((vp.X - w) / 2), math.floor((vp.Y - h) / 2)), Parent = lib.Gui,
	})
	theme:Bind(main, {
		BackgroundColor3 = "Background",
		BackgroundTransparency = function(t) return t.Values.Transparency end,
	})
	Kit.corner(lib, main, 2)
	Kit.outline(lib, main, "Border", 2)
	self.Main = main
	self._janitor:Add(main)

	-- title bar -----------------------------------------------------------
	local bar = Util.make("Frame", { Name = "TitleBar", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, TITLE_H), Parent = main })
	theme:Bind(bar, { BackgroundColor3 = "Panel" })
	local line = Util.make("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), Parent = bar })
	theme:Bind(line, { BackgroundColor3 = "Accent" })
	local logo
	if o.Logo then
		logo = lib.Icons:Create(o.Logo, 20, bar, "Accent", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0) })
	else
		logo = Util.make("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(22, 22), Parent = bar })
		Kit.corner(lib, logo, -2)
		theme:Bind(logo, { BackgroundColor3 = "Accent" })
		Kit.text(lib, logo, {
			Text = tostring(o.Title or lib.Name):sub(1, 1):upper(), Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
		}, "AccentText", "bold")
	end
	local titleRow = Util.make("Frame", {
		Name = "TitleRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -130, 1, 0), Parent = bar,
	})
	local tl = Kit.list(titleRow, 8, Enum.FillDirection.Horizontal)
	tl.VerticalAlignment = Enum.VerticalAlignment.Center
	self.TitleLabel = Kit.text(lib, titleRow, {
		Text = tostring(o.Title or lib.Name), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 1,
	}, "Text", "bold")
	self.SubtitleLabel = Kit.text(lib, titleRow, {
		Text = o.Subtitle and ("|  " .. o.Subtitle) or "", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 2,
	}, "TextDim", "body")

	local function titleButton(iconName, x, hoverToken)
		local b = Util.make("TextButton", {
			Text = "", AutoButtonColor = false, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(30, 26), Parent = bar,
		})
		Kit.corner(lib, b, -2)
		local st = { hover = false }
		theme:Bind(b, {
			BackgroundColor3 = hoverToken,
			BackgroundTransparency = function() return st.hover and 0 or 1 end,
		})
		local icon = lib.Icons:Create(iconName, 12, b, "TextDim", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		b.MouseEnter:Connect(function()
			st.hover = true
			theme:Update(b, lib:Dur(0.1))
			lib.Icons:SetToken(icon, hoverToken == "Error" and "Text" or "Text", lib:Dur(0.1))
		end)
		b.MouseLeave:Connect(function()
			st.hover = false
			theme:Update(b, lib:Dur(0.1))
			lib.Icons:SetToken(icon, "TextDim", lib:Dur(0.1))
		end)
		return b
	end
	local minBtn = titleButton("minimize", -44, "SurfaceHover")
	local closeBtn = titleButton("close", -10, "Error")
	self._janitor:Connect(minBtn.Activated, function()
		self:ToggleMinimize()
	end)
	self._janitor:Connect(closeBtn.Activated, function()
		self:Close()
	end)

	-- dragging
	local startMouse, startPos
	Util.bindDrag(self._janitor, bar, {
		Began = function(input)
			startMouse, startPos = input.Position, main.Position
			lib.Overlay:CloseAll()
		end,
		Moved = function(input)
			local d = input.Position - startMouse
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end,
		Ended = function()
			self:_keepOnScreen()
		end,
	})

	-- body ----------------------------------------------------------------
	local body = Util.make("Frame", {
		Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, TITLE_H), Size = UDim2.new(1, 0, 1, -TITLE_H), Parent = main,
	})
	self.Body = body
	self.Sidebar = Util.make("Frame", { Name = "Sidebar", BorderSizePixel = 0, Size = UDim2.new(0, 150, 1, 0), Parent = body })
	theme:Bind(self.Sidebar, { BackgroundColor3 = "Panel" })
	local edge = Util.make("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 1, 1, 0), Parent = self.Sidebar })
	theme:Bind(edge, { BackgroundColor3 = "Border" })
	local listTop = 8
	if o.TabSearch then
		local sb = Util.make("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 28), Parent = self.Sidebar })
		theme:Bind(sb, { BackgroundColor3 = "Surface" })
		Kit.corner(lib, sb, -2)
		Kit.stroke(lib, sb, "Border")
		lib.Icons:Create("search", 12, sb, "TextDim", { Position = UDim2.fromOffset(8, 8) })
		self.TabSearchBox = Kit.text(lib, sb, {
			PlaceholderText = "Search tabs", Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), ClearTextOnFocus = false,
		}, "Text", "small", "TextBox")
		theme:Bind(self.TabSearchBox, { PlaceholderColor3 = "TextDim" })
		self._janitor:Connect(self.TabSearchBox:GetPropertyChangedSignal("Text"), function()
			local q = self.TabSearchBox.Text:lower()
			for _, t in self.Tabs do
				local hay = (t.Name .. " " .. tostring(t.Description or "")):lower()
				t._filtered = q ~= "" and not hay:find(q, 1, true)
				t.Button.Visible = t._visible and not t._filtered
			end
		end)
		listTop = 44
	end
	self.TabList = Util.make("ScrollingFrame", {
		Name = "Tabs", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, listTop),
		Size = UDim2.new(1, -1, 1, -listTop), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = self.Sidebar,
	})
	Kit.pad(self.TabList, 8, 0, 8, 8)
	Kit.list(self.TabList, 2)
	self.Content = Util.make("Frame", {
		Name = "Content", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(150, 0), Size = UDim2.new(1, -150, 1, 0), Parent = body,
	})

	-- resize grip -----------------------------------------------------------
	if o.Resizable ~= false then
		local grip = Util.make("Frame", {
			Name = "Grip", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(18, 18), ZIndex = 20, Active = true, Parent = main,
		})
		for i = 0, 2 do
			local dot = Util.make("Frame", {
				BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(2, 2), ZIndex = 21,
				Position = UDim2.new(1, -4 - ((i == 1 or i == 2) and 4 or 0), 1, -4 - ((i == 0 or i == 2) and 4 or 0)), Parent = grip,
			})
			theme:Bind(dot, { BackgroundColor3 = "TextDim" })
		end
		self.Grip = grip
		local startSize, startPointer
		Util.bindDrag(self._janitor, grip, {
			Began = function(input)
				startSize, startPointer = self._size, input.Position
				lib.Overlay:CloseAll()
				if o.CursorIcons and o.CursorIcons.Resize then
					lib.Adapter.SetCursor(o.CursorIcons.Resize)
				end
			end,
			Moved = function(input)
				local d = input.Position - startPointer
				self:SetSize(startSize.X + d.X, startSize.Y + d.Y)
			end,
			Ended = function()
				if o.CursorIcons then
					lib.Adapter.SetCursor("")
				end
			end,
		})
	end

	-- toggle key + mobile button
	self._janitor:Connect(UserInputService.InputBegan, function(input, processed)
		if not processed and self.ToggleKey and input.KeyCode == self.ToggleKey then
			self:Toggle()
		end
	end)
	if o.MobileButton == true or (o.MobileButton ~= false and lib.Adapter.IsTouch) then
		local mb = Util.make("TextButton", {
			Name = "MobileToggle", Text = "", AutoButtonColor = false, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 70),
			Size = UDim2.fromOffset(42, 42), ZIndex = 5, Parent = lib.Gui,
		})
		Kit.pill(mb)
		Kit.stroke(lib, mb, "Border")
		theme:Bind(mb, { BackgroundColor3 = "Panel" })
		lib.Icons:Create("menu", 18, mb, "Accent", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		self._janitor:Connect(mb.Activated, function()
			self:Toggle()
		end)
		self._janitor:Add(mb)
	end

	-- keep the window inside the viewport when it changes
	self._janitor:Connect(lib.Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		self:SetSize(self._size.X, self._size.Y)
		self:_keepOnScreen()
	end)

	self:_applyCompact()
	self:Show()
	return self
end

function Window:_nextOrder()
	self._orderCounter += 1
	return self._orderCounter
end

function Window:_applyCompact()
	local compact = self._size.X < COMPACT_BELOW
	self.Compact = compact
	local sw = compact and 52 or 150
	self.Sidebar.Size = UDim2.new(0, sw, 1, 0)
	self.Content.Position = UDim2.fromOffset(sw, 0)
	self.Content.Size = UDim2.new(1, -sw, 1, 0)
	if self.TabSearchBox then
		self.TabSearchBox.Parent.Visible = not compact
	end
	for _, t in self.Tabs do
		t:_applyCompact(compact)
	end
end

function Window:SetSize(w, h)
	local vp = self.Library:Viewport()
	local minS, maxS = self.MinSize, self.MaxSize
	w = math.clamp(w, minS.X, math.max(minS.X, maxS and math.min(maxS.X, vp.X - 10) or vp.X - 10))
	h = math.clamp(h, minS.Y, math.max(minS.Y, maxS and math.min(maxS.Y, vp.Y - 10) or vp.Y - 10))
	self._size = Vector2.new(w, h)
	if not self._minimized then
		self.Main.Size = UDim2.fromOffset(w, h)
	else
		self.Main.Size = UDim2.fromOffset(w, TITLE_H)
	end
	self:_applyCompact()
	self.Resized:Fire(w, h)
end

function Window:GetSize()
	return self._size
end

function Window:_keepOnScreen()
	local main, vp = self.Main, self.Library:Viewport()
	local pos, size = main.AbsolutePosition, main.AbsoluteSize
	local x = math.clamp(pos.X, -size.X + 80, vp.X - 80)
	local y = math.clamp(pos.Y, 0, vp.Y - TITLE_H)
	if x ~= pos.X or y ~= pos.Y then
		local p = main.Position
		self.Library:Tween(main, {
			Position = UDim2.new(p.X.Scale, p.X.Offset + (x - pos.X), p.Y.Scale, p.Y.Offset + (y - pos.Y)),
		}, 0.15)
	end
end

function Window:CreateTab(opts)
	opts = type(opts) == "string" and { Name = opts } or opts or {}
	local tab = Tab.new(self, opts)
	self.Tabs[#self.Tabs + 1] = tab
	if not self.ActiveTab and tab._visible then
		self:SelectTab(tab)
	end
	return tab
end

function Window:CreateTabHeader(text)
	local label = Kit.text(self.Library, self.TabList, {
		Text = string.upper(tostring(text)), Size = UDim2.new(1, 0, 0, 22), LayoutOrder = self:_nextOrder(),
		Position = UDim2.fromOffset(4, 0),
	}, "TextDim", "smallBold")
	Kit.pad(label, 4, 0, 0, 0)
	return label
end

function Window:GetTab(name)
	for _, t in self.Tabs do
		if t.Name == name then
			return t
		end
	end
	return nil
end

function Window:SelectTab(tab)
	if type(tab) == "string" then
		tab = self:GetTab(tab)
	end
	if not tab or tab == self.ActiveTab or tab.Window ~= self then
		return
	end
	local lib = self.Library
	lib.Overlay:CloseAll()
	local old = self.ActiveTab
	if old then
		old.Active = false
		old.Page.Visible = false
		old:_refresh(true)
	end
	self.ActiveTab = tab
	tab.Active = true
	tab:_refresh(old ~= nil)
	local page = tab.Page
	page.Visible = true
	page.GroupTransparency = 1
	page.Position = UDim2.fromOffset(0, 8)
	lib:Tween(page, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.18)
	self.Changed:Fire(tab)
end

function Window:_selectFirstVisible(except)
	for _, t in self.Tabs do
		if t ~= except and t._visible then
			self:SelectTab(t)
			return
		end
	end
end

function Window:SetTitle(text)
	self.TitleLabel.Text = tostring(text)
end

function Window:SetSubtitle(text)
	self.SubtitleLabel.Text = text and text ~= "" and ("|  " .. tostring(text)) or ""
end

function Window:SetToggleKey(key)
	self.ToggleKey = key
end

----------------------------------------------------------------------------
-- Visibility / animation
----------------------------------------------------------------------------
function Window:IsVisible()
	return self._visible
end

function Window:Show()
	if self._destroyed then
		return
	end
	self._version += 1
	self._visible = true
	local main, lib = self.Main, self.Library
	local base = main.Position
	if main.Visible and main.GroupTransparency == 0 then
		return
	end
	main.Visible = true
	main.GroupTransparency = 1
	main.Position = base + UDim2.fromOffset(0, 10)
	lib:Tween(main, { GroupTransparency = 0, Position = base }, 0.22)
	self.Shown:Fire()
end

function Window:Hide()
	if not self._visible or self._destroyed then
		return
	end
	self._visible = false
	self._version += 1
	local version = self._version
	local main, lib = self.Main, self.Library
	local base = main.Position
	lib.Overlay:CloseAll()
	lib:Tween(main, { GroupTransparency = 1, Position = base + UDim2.fromOffset(0, 10) }, 0.18)
	task.delay(lib:Dur(0.19), function()
		if not self._destroyed and self._version == version then
			main.Visible = false
			main.Position = base
		end
	end)
	self.Hidden:Fire()
end

function Window:Toggle()
	if self._visible then
		self:Hide()
	else
		self:Show()
	end
end

function Window:Minimize()
	if self._minimized then
		return
	end
	self._minimized = true
	self.Library.Overlay:CloseAll()
	if self.Grip then
		self.Grip.Visible = false
	end
	self.Library:Tween(self.Main, { Size = UDim2.fromOffset(self._size.X, TITLE_H) }, 0.2)
	task.delay(self.Library:Dur(0.2), function()
		if self._minimized and not self._destroyed then
			self.Body.Visible = false
		end
	end)
end

function Window:Restore()
	if not self._minimized then
		return
	end
	self._minimized = false
	self.Body.Visible = true
	if self.Grip then
		self.Grip.Visible = true
	end
	self.Library:Tween(self.Main, { Size = UDim2.fromOffset(self._size.X, self._size.Y) }, 0.2)
end

function Window:ToggleMinimize()
	if self._minimized then
		self:Restore()
	else
		self:Minimize()
	end
end

function Window:IsMinimized()
	return self._minimized
end

-- CloseBehavior: "Hide" (default) | "Destroy" | "Confirm"
function Window:Close()
	local behavior = self.Options.CloseBehavior or "Hide"
	self.Closed:Fire(behavior)
	if behavior == "Destroy" then
		self:Destroy()
	elseif behavior == "Confirm" then
		self.Library:Confirm({
			Title = "Close window?", Content = "Hide it (reopen with the toggle key) or unload it completely.",
			ConfirmText = "Unload", CancelText = "Hide", Destructive = true,
			Callback = function(unload)
				if unload then
					self:Destroy()
				else
					self:Hide()
				end
			end,
		})
	else
		self:Hide()
	end
end

function Window:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	local lib = self.Library
	local i = table.find(lib.Windows, self)
	if i then
		table.remove(lib.Windows, i)
	end
	for _, t in table.clone(self.Tabs) do
		t:Destroy()
	end
	lib.Overlay:CloseAll()
	self._janitor:Destroy()
end

return Window

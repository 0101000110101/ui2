--!nonstrict
-- Section: a titled card that owns components (and nested sections). View: the column layout for a
-- tab or subtab. Every Create* method validates options, builds the component and tracks it.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")
local Button = Import("Button")
local Toggle = Import("Toggle")
local Slider = Import("Slider")
local Dropdown = Import("Dropdown")
local ColorPicker = Import("ColorPicker")
local Keybind = Import("Keybind")
local TextInput = Import("TextInput")
local Misc = Import("Misc")

local Section = {}
Section.__index = Section

local BUILDERS = {
	CreateButton = Button.new, CreateButtonGroup = Button.newGroup, CreateToggle = Toggle.new,
	CreateSlider = Slider.new, CreateDropdown = Dropdown.new, CreateColorPicker = ColorPicker.new,
	CreateKeybind = Keybind.new, CreateTextInput = TextInput.new, CreateLabel = Misc.Label,
	CreateParagraph = Misc.Paragraph, CreateDivider = Misc.Divider, CreateSearchBar = Misc.SearchBar,
	CreateProgressBar = Misc.ProgressBar, CreateBadge = Misc.Badge, CreateStatus = Misc.Status, CreateCard = Misc.Card,
}

for method, ctor in BUILDERS do
	Section[method] = function(self, opts)
		if self._destroyed then
			error("[Library] cannot add components to a destroyed section", 2)
		end
		if type(opts) == "string" then
			opts = { Name = opts, Text = opts, Title = opts }
		elseif opts == nil then
			opts = {}
		elseif type(opts) ~= "table" then
			error(("[Library] %s expects an options table"):format(method), 2)
		end
		local comp = ctor(self.Library, self, opts)
		self._order += 1
		comp.Frame.LayoutOrder = self._order
		comp.Frame.Parent = self.Content
		self.Components[#self.Components + 1] = comp
		return comp
	end
end
Section.CreateInput = Section.CreateTextInput
Section.CreateTextbox = Section.CreateTextInput

-- container: GuiObject to parent into. parent: parent Section for nested sections (or nil).
function Section.new(lib, container, opts, parent, scroll)
	local theme = lib.Theme
	local nested = parent ~= nil
	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local self = setmetatable({
		Library = lib, Name = tostring(opts.Name or "Section"), Components = {}, Children = {}, Parent = parent,
		Scroll = scroll, Collapsed = false, _order = 0, _destroyed = false, _userVisible = true,
		_janitor = Util.Janitor.new(),
	}, Section)

	local frame = Util.make("Frame", {
		Name = "Section_" .. self.Name, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	})
	theme:Bind(frame, { BackgroundColor3 = nested and "Background" or "Panel" })
	Kit.corner(lib, frame)
	Kit.stroke(lib, frame, "Border")
	Kit.list(frame, 0)
	self.Frame = frame
	self._janitor:Add(frame)

	local headerH = hasDesc and 46 or (nested and 30 or 34)
	local header = Util.make("Frame", { Name = "Header", BackgroundTransparency = 1, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, headerH), Parent = frame })
	self.Title = Kit.text(lib, header, {
		Text = self.Name, Position = UDim2.fromOffset(12, hasDesc and 8 or 0), Size = UDim2.new(1, -40, 0, hasDesc and 16 or headerH),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, "Text", nested and "smallBold" or "bold")
	if hasDesc then
		Kit.text(lib, header, {
			Text = opts.Description, Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -40, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd,
		}, "TextDim", "small")
	end

	self.Content = Util.make("Frame", {
		Name = "Content", BackgroundTransparency = 1, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Parent = frame,
	})
	Kit.pad(self.Content, 8, 0, 8, 8)
	Kit.list(self.Content, 6)

	if opts.Collapsible or opts.Expandable then
		self.Chevron = lib.Icons:Create("chevron-down", 12, header, "TextDim", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, headerH / 2),
		})
		local click = Util.make("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = header })
		self._janitor:Connect(click.Activated, function()
			self:SetCollapsed(not self.Collapsed)
		end)
		if opts.Collapsed then
			task.defer(function()
				if not self._destroyed then
					self:SetCollapsed(true, true)
				end
			end)
		end
	end
	if opts.Visible == false then
		self:SetVisible(false)
	end
	frame.Parent = container
	return self
end

function Section:CreateSection(opts)
	opts = type(opts) == "string" and { Name = opts } or opts or {}
	local child = Section.new(self.Library, self.Content, opts, self, self.Scroll)
	self._order += 1
	child.Frame.LayoutOrder = self._order
	self.Children[#self.Children + 1] = child
	return child
end

function Section:CreateExpandable(opts)
	opts = type(opts) == "string" and { Name = opts } or opts or {}
	opts.Collapsible = true
	return self:CreateSection(opts)
end

function Section:SetCollapsed(c, instant)
	c = c and true or false
	if not self.Chevron then
		return
	end
	self.Collapsed = c
	self.Content.Visible = not c
	self.Library:Tween(self.Chevron, { Rotation = c and -90 or 0 }, instant and 0 or 0.15)
end
function Section:IsCollapsed()
	return self.Collapsed
end
function Section:Collapse()
	self:SetCollapsed(true)
end
function Section:Expand()
	self:SetCollapsed(false)
end

function Section:SetName(text)
	self.Name = tostring(text)
	self.Title.Text = self.Name
end

function Section:SetVisible(v)
	self._userVisible = v and true or false
	self.Frame.Visible = self._userVisible and not self._filtered
end

function Section:GetComponents()
	return table.clone(self.Components)
end

function Section:_removeComponent(comp)
	local i = table.find(self.Components, comp)
	if i then
		table.remove(self.Components, i)
	end
end

-- Search filtering: returns true when anything in this section stays visible.
function Section:_applyFilter(q)
	q = q or ""
	local any = q == ""
	local nameMatch = q ~= "" and self.Name:lower():find(q, 1, true) ~= nil
	for _, c in self.Components do
		local hay = (tostring(c.Name or "") .. " " .. tostring(c.Description or "")):lower()
		local m = q == "" or nameMatch or hay:find(q, 1, true) ~= nil
		c:_setFiltered(not m)
		if m or c.NoFilter then
			any = true
		end
	end
	for _, child in self.Children do
		if child:_applyFilter(q) then
			any = true
		end
	end
	self._filtered = not any
	self.Frame.Visible = self._userVisible and any
	return any
end

function Section:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	for _, c in table.clone(self.Components) do
		c:Destroy()
	end
	for _, child in table.clone(self.Children) do
		child:Destroy()
	end
	if self.Parent then
		local i = table.find(self.Parent.Children, self)
		if i then
			table.remove(self.Parent.Children, i)
		end
	elseif self.View then
		self.View:_removeSection(self)
	end
	self._janitor:Destroy()
end

----------------------------------------------------------------------------
-- View: one or two columns of sections inside a tab page (or subtab)
----------------------------------------------------------------------------
local View = {}
View.__index = View

function View.new(lib, tab, parentFrame, columns)
	local self = setmetatable({ Library = lib, Tab = tab, Columns = columns or 1, Sections = {}, _order = 0, _count = { 0, 0 } }, View)
	local holder = Util.make("Frame", {
		Name = "View", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Parent = parentFrame,
	})
	local layout = Kit.list(holder, 10, Enum.FillDirection.Horizontal)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	local function column(i)
		local col = Util.make("Frame", {
			Name = i == 1 and "Left" or "Right", BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = i,
			AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(self.Columns == 1 and 1 or 0.5, self.Columns == 1 and 0 or -5, 0, 0),
			Visible = i == 1 or self.Columns > 1, Parent = holder,
		})
		Kit.list(col, 10)
		return col
	end
	self.Holder = holder
	self.Left, self.Right = column(1), column(2)
	return self
end

function View:SetVisible(v)
	self.Holder.Visible = v
end

function View:CreateSection(opts)
	opts = type(opts) == "string" and { Name = opts } or opts or {}
	local side = opts.Side
	local idx
	if self.Columns == 1 then
		idx = 1
	elseif side == "Right" then
		idx = 2
	elseif side == "Left" then
		idx = 1
	else
		idx = self._count[1] <= self._count[2] and 1 or 2
	end
	self._count[idx] += 1
	local scroll = self.Tab and self.Tab.Scroll
	local sec = Section.new(self.Library, idx == 1 and self.Left or self.Right, opts, nil, scroll)
	sec.View = self
	self._order += 1
	sec.Frame.LayoutOrder = self._order
	self.Sections[#self.Sections + 1] = sec
	return sec
end

function View:_removeSection(sec)
	local i = table.find(self.Sections, sec)
	if i then
		table.remove(self.Sections, i)
	end
end

function View:_applyFilter(q)
	local any = false
	for _, s in self.Sections do
		if s:_applyFilter(q) then
			any = true
		end
	end
	return any
end

function View:Destroy()
	for _, s in table.clone(self.Sections) do
		s:Destroy()
	end
	self.Holder:Destroy()
end

Section.View = View
return Section

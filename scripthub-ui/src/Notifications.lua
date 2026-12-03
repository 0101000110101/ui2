--!nonstrict
-- Notifications: stacked, animated toasts. Types: Info, Success, Warning, Error, Custom.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")

local Notifications = {}
Notifications.__index = Notifications

local WIDTH, MARGIN = 300, 16
local TYPES = {
	Info = { token = "Info", icon = "info" },
	Success = { token = "Success", icon = "success" },
	Warning = { token = "Warning", icon = "warning" },
	Error = { token = "Error", icon = "error" },
	Custom = { token = "Accent", icon = "star" },
}

local POSITIONS = {
	TopLeft = { Vector2.new(0, 0), Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Top, -1 },
	TopCenter = { Vector2.new(0.5, 0), Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top, 0 },
	TopRight = { Vector2.new(1, 0), Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Top, 1 },
	BottomLeft = { Vector2.new(0, 1), Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Bottom, -1 },
	BottomCenter = { Vector2.new(0.5, 1), Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom, 0 },
	BottomRight = { Vector2.new(1, 1), Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom, 1 },
}

function Notifications.new(lib, position, maxVisible)
	local self = setmetatable({
		Library = lib, MaxVisible = maxVisible or 6, _active = {}, _order = 0, _position = "BottomRight",
	}, Notifications)
	self.Container = Util.make("Frame", {
		Name = "Notifications", BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 30, Parent = lib.Gui,
	})
	self.Layout = Kit.list(self.Container, 8)
	self:SetPosition(position or "BottomRight")
	return self
end

function Notifications:SetPosition(name)
	local p = POSITIONS[name]
	if not p then
		warn(("[Library] unknown notification position %q"):format(tostring(name)))
		return
	end
	self._position = name
	local c = self.Container
	c.AnchorPoint = p[1]
	c.Position = UDim2.new(p[1].X, p[1].X == 0 and MARGIN or (p[1].X == 1 and -MARGIN or 0), p[1].Y, p[1].Y == 0 and MARGIN or -MARGIN)
	c.Size = UDim2.new(0, WIDTH, 1, -MARGIN * 2)
	self.Layout.HorizontalAlignment = p[2]
	self.Layout.VerticalAlignment = p[3]
	self._side = p[4]
end

-- opts: Title, Content/Description, Type, Icon, Duration (seconds; 0 = until closed), Color (Color3), Callback (on click)
function Notifications:Notify(opts)
	opts = type(opts) == "table" and opts or { Title = tostring(opts) }
	local lib = self.Library
	local theme = lib.Theme
	local kind = TYPES[opts.Type] and opts.Type or "Info"
	local def = TYPES[kind]
	local duration = tonumber(opts.Duration) or 4
	local desc = opts.Content or opts.Description
	local width = math.min(WIDTH, lib:Viewport().X - MARGIN * 2)

	if #self._active >= self.MaxVisible then
		self._active[1]:Close()
	end

	local descH = 0
	if desc and desc ~= "" then
		descH = Util.textSize(tostring(desc), theme.Values.TextSize - 1, theme:Get("Font"), width - 76).Y
	end
	local height = math.max(58, 16 + 18 + (descH > 0 and descH + 4 or 0) + 16)

	self._order += 1
	local holder = Util.make("Frame", {
		Name = "Toast", BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = self._order,
		Size = UDim2.new(0, width, 0, height), Parent = self.Container,
	})
	local card = Util.make("CanvasGroup", {
		BorderSizePixel = 0, GroupTransparency = 1, Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromOffset(self._side * (width + MARGIN * 2), 0), Parent = holder,
	})
	theme:Bind(card, { BackgroundColor3 = "Panel" })
	Kit.corner(lib, card)
	Kit.outline(lib, card)

	local accentColor = opts.Color
	local function accent(t)
		return accentColor or t:Get(def.token)
	end
	local badge = Util.make("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(32, 32), Parent = card,
	})
	Kit.pill(badge)
	theme:Bind(badge, { BackgroundColor3 = accent, BackgroundTransparency = 0.82 })
	local icon = lib.Icons:Create(opts.Icon or def.icon, 16, badge, "Text", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	})
	lib.Icons:SetToken(icon, accent, 0)

	Kit.text(lib, card, {
		Text = tostring(opts.Title or kind), Position = UDim2.fromOffset(58, 12),
		Size = UDim2.new(1, -72, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd,
	}, "Text", "bold")
	if descH > 0 then
		Kit.text(lib, card, {
			Text = tostring(desc), Position = UDim2.fromOffset(58, 32), Size = UDim2.new(1, -72, 0, descH),
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		}, "TextDim", "small")
	end
	local bar
	if duration > 0 then
		bar = Util.make("Frame", {
			BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 2), Parent = card,
		})
		theme:Bind(bar, { BackgroundColor3 = accent })
	end
	local click = Util.make("TextButton", {
		Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = card,
	})

	local entry = { Closed = false }
	local self_ = self
	function entry:Close()
		if self.Closed then
			return
		end
		self.Closed = true
		local i = table.find(self_._active, self)
		if i then
			table.remove(self_._active, i)
		end
		lib:Tween(card, { GroupTransparency = 1, Position = UDim2.fromOffset(self_._side * (width + MARGIN * 2), 0) }, 0.2)
		task.delay(lib:Dur(0.2), function()
			lib:Tween(holder, { Size = UDim2.new(0, width, 0, 0) }, 0.15)
			task.delay(lib:Dur(0.16), function()
				holder:Destroy()
			end)
		end)
	end
	click.Activated:Connect(function()
		Util.safeCall(opts.Callback)
		entry:Close()
	end)
	table.insert(self._active, entry)

	lib:Tween(card, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.25, Enum.EasingStyle.Back)
	if bar then
		lib:Tween(bar, { Size = UDim2.new(0, 0, 0, 2) }, duration, Enum.EasingStyle.Linear)
		task.delay(duration, function()
			entry:Close()
		end)
	end
	return entry
end

function Notifications:Clear()
	for _, e in table.clone(self._active) do
		e:Close()
	end
end

function Notifications:Destroy()
	self.Container:Destroy()
	self._active = {}
end

return Notifications

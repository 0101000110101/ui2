--!nonstrict
-- Overlay: everything that must draw above the window and escape its clipping:
-- dropdown lists, color picker popup, context menus and confirmation dialogs.
local Import = ...
local Util = Import("Util")
local Kit = Import("Kit")
local UserInputService = game:GetService("UserInputService")

local Overlay = {}
Overlay.__index = Overlay

function Overlay.new(lib)
	local self = setmetatable({ Library = lib, _open = {}, _dialogs = {} }, Overlay)
	self.Layer = Util.make("Frame", {
		Name = "Popups", BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = lib.Gui,
	})
	self.DialogLayer = Util.make("Frame", {
		Name = "Dialogs", BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = lib.Gui,
	})
	return self
end

-- Opens `popup` (already sized) below `anchor`, or at opts.Position. Click outside closes it.
-- opts: Width, Height, Position (Vector2), AlignRight, OnClose. Returns handle with :Close().
function Overlay:Open(anchor, popup, opts)
	opts = opts or {}
	local lib = self.Library
	local layer = self.Layer
	local blocker = Util.make("TextButton", {
		Name = "Blocker", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = layer,
	})
	local lp, ls = layer.AbsolutePosition, layer.AbsoluteSize
	local w = opts.Width or popup.Size.X.Offset
	local h = opts.Height or popup.Size.Y.Offset
	local x, y
	if opts.Position then
		x, y = opts.Position.X - lp.X, opts.Position.Y - lp.Y
	else
		local ap, as = anchor.AbsolutePosition, anchor.AbsoluteSize
		x = ap.X - lp.X + (opts.AlignRight and (as.X - w) or 0)
		y = ap.Y - lp.Y + as.Y + 4
		if y + h > ls.Y - 6 then
			y = ap.Y - lp.Y - h - 4
		end
	end
	x = math.clamp(x, 6, math.max(ls.X - w - 6, 6))
	y = math.clamp(y, 6, math.max(ls.Y - h - 6, 6))
	popup.Position = UDim2.fromOffset(x, y - 4)
	popup.ZIndex = 2
	popup.Parent = layer
	lib:Tween(popup, { Position = UDim2.fromOffset(x, y) }, 0.12)

	local handle = { Popup = popup, Closed = false }
	local overlay = self
	function handle:Close()
		if self.Closed then
			return
		end
		self.Closed = true
		local i = table.find(overlay._open, self)
		if i then
			table.remove(overlay._open, i)
		end
		blocker:Destroy()
		popup:Destroy()
		if opts.OnClose then
			opts.OnClose()
		end
	end
	blocker.Activated:Connect(function()
		handle:Close()
	end)
	blocker.MouseButton2Click:Connect(function()
		handle:Close()
	end)
	table.insert(self._open, handle)
	return handle
end

function Overlay:CloseAll()
	for _, h in table.clone(self._open) do
		h:Close()
	end
end

----------------------------------------------------------------------------
-- Context menu: items = { { Name, Icon, Callback, Disabled, Danger } | { Separator = true } }
----------------------------------------------------------------------------
function Overlay:ContextMenu(items, opts)
	opts = opts or {}
	local lib = self.Library
	local theme = lib.Theme
	local itemH, pad = 26, 4
	local width = opts.Width or 150
	local height = pad * 2
	local font, size = theme:Get("Font"), theme.Values.TextSize
	for _, it in items do
		if it.Separator then
			height += 7
		else
			height += itemH
			width = math.max(width, Util.textSize(tostring(it.Name or ""), size, font).X + 52)
		end
	end
	local popup = Util.make("Frame", { Name = "ContextMenu", BorderSizePixel = 0, Size = UDim2.fromOffset(width, height) })
	theme:Bind(popup, { BackgroundColor3 = "Panel" })
	Kit.corner(lib, popup, -1)
	Kit.stroke(lib, popup, "Border")
	Kit.pad(popup, pad, pad, pad, pad)
	Kit.list(popup, 0)

	local handle
	for i, it in items do
		if it.Separator then
			local sep = Util.make("Frame", { Size = UDim2.new(1, 0, 0, 7), BackgroundTransparency = 1, LayoutOrder = i, Parent = popup })
			local line = Util.make("Frame", {
				BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 1), Parent = sep,
			})
			theme:Bind(line, { BackgroundColor3 = "Border" })
		else
			local st = { hover = false }
			local btn = Util.make("TextButton", {
				Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, itemH),
				LayoutOrder = i, Parent = popup,
			})
			Kit.corner(lib, btn, -3)
			theme:Bind(btn, {
				BackgroundColor3 = "SurfaceHover",
				BackgroundTransparency = function()
					return st.hover and not it.Disabled and 0 or 1
				end,
			})
			local color = it.Danger and "Error" or (it.Disabled and "TextDim" or "Text")
			if it.Icon then
				lib.Icons:Create(it.Icon, 14, btn, color, { Position = UDim2.fromOffset(8, 6) })
			end
			Kit.text(lib, btn, {
				Text = tostring(it.Name or ""), Position = UDim2.fromOffset(it.Icon and 30 or 10, 0),
				Size = UDim2.new(1, -36, 1, 0),
			}, color, "body")
			btn.MouseEnter:Connect(function()
				st.hover = true
				theme:Update(btn, lib:Dur(0.08))
			end)
			btn.MouseLeave:Connect(function()
				st.hover = false
				theme:Update(btn, lib:Dur(0.08))
			end)
			btn.Activated:Connect(function()
				if it.Disabled then
					return
				end
				handle:Close()
				Util.safeCall(it.Callback)
			end)
		end
	end
	handle = self:Open(nil, popup, {
		Width = width, Height = height,
		Position = opts.Position or UserInputService:GetMouseLocation(),
	})
	return handle
end

----------------------------------------------------------------------------
-- Confirmation dialog
-- opts: Title, Content, ConfirmText, CancelText, Destructive, HideCancel, Callback(confirmed)
----------------------------------------------------------------------------
function Overlay:Confirm(opts)
	opts = opts or {}
	local lib = self.Library
	local theme = lib.Theme
	local layer = self.DialogLayer
	local janitor = Util.Janitor.new()
	local done = false

	local backdrop = Util.make("TextButton", {
		Name = "Backdrop", Text = "", AutoButtonColor = false, Active = true, BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = layer,
	})
	theme:Bind(backdrop, { BackgroundColor3 = "Background" })
	local card = Util.make("Frame", {
		Name = "Dialog", BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10), AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.fromOffset(math.min(360, lib:Viewport().X - 24), 0), Parent = backdrop,
	})
	theme:Bind(card, { BackgroundColor3 = "Panel" })
	Kit.corner(lib, card)
	Kit.stroke(lib, card, "Border")
	Kit.pad(card, 16, 16, 16, 16)
	Kit.list(card, 10)
	Kit.text(lib, card, {
		Text = tostring(opts.Title or "Confirm"), Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1,
	}, "Text", "title")
	if opts.Content then
		Kit.text(lib, card, {
			Text = tostring(opts.Content), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2,
		}, "TextDim", "body")
	end
	local row = Util.make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = 3, Parent = card })
	local rowLayout = Kit.list(row, 8, Enum.FillDirection.Horizontal)
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right

	local function finish(result)
		if done then
			return
		end
		done = true
		janitor:Destroy()
		lib:Tween(backdrop, { BackgroundTransparency = 1 }, 0.12)
		lib:Tween(card, { Position = UDim2.new(0.5, 0, 0.5, 8) }, 0.12)
		task.delay(lib:Dur(0.14), function()
			backdrop:Destroy()
		end)
		Util.safeCall(opts.Callback, result)
	end

	if not opts.HideCancel then
		Kit.button(lib, row, {
			Text = opts.CancelText or "Cancel", Size = UDim2.fromOffset(88, 32), LayoutOrder = 1,
			Callback = function()
				finish(false)
			end,
		})
	end
	Kit.button(lib, row, {
		Text = opts.ConfirmText or "Confirm", Style = opts.Destructive and "Destructive" or "Primary",
		Size = UDim2.fromOffset(96, 32), LayoutOrder = 2,
		Callback = function()
			finish(true)
		end,
	})
	janitor:Connect(UserInputService.InputBegan, function(input)
		if input.KeyCode == Enum.KeyCode.Escape then
			finish(false)
		elseif input.KeyCode == Enum.KeyCode.Return then
			finish(true)
		end
	end)
	lib:Tween(backdrop, { BackgroundTransparency = 0.45 }, 0.15)
	lib:Tween(card, { Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.18)
	return {
		Close = function(_, confirmed)
			finish(confirmed == true)
		end,
	}
end

function Overlay:Destroy()
	self:CloseAll()
	self.Layer:Destroy()
	self.DialogLayer:Destroy()
end

return Overlay

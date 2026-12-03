--!nonstrict
-- Init: the public entry point. Library.new(opts) -> Library; Library:CreateWindow() -> Window.
local Import = ...
local Util = Import("Util")
local Adapter = Import("Adapter")
local Icons = Import("Icons")
local Theme = Import("Theme")
local Config = Import("Config")
local Kit = Import("Kit")
local Overlay = Import("Overlay")
local Notifications = Import("Notifications")
local Window = Import("Window")
local ThemeEditor = Import("ThemeEditor")
local Showcase = Import("Showcase")

local Library = {}
Library.__index = Library
Library.Version = "1.0.0"

local DEFAULTS = {
	Name = "Script Hub",
	Theme = "Dark",
	Size = UDim2.fromOffset(650, 450),
	Animations = true,
	NotificationPosition = "BottomRight",
	MaxNotifications = 6,
	DisplayOrder = 100,
	ToggleKey = Enum.KeyCode.RightShift,
	Resizable = true,
	CloseBehavior = "Hide",
}

-- Options: Name, Theme, Size, Animations, NotificationPosition, MaxNotifications, DisplayOrder, ToggleKey,
-- Resizable, CloseBehavior, TabSearch, MobileButton, Title, Subtitle, Logo, Adapter = { ... see Adapter.lua }
function Library.new(opts)
	opts = opts or {}
	if type(opts) ~= "table" then
		error("[Library] Library.new expects an options table", 2)
	end
	Kit.expect("Library", opts, {
		Name = "string", Theme = "string", Size = "UDim2", Animations = "boolean", NotificationPosition = "string",
		MaxNotifications = "number", DisplayOrder = "number", Resizable = "boolean", CloseBehavior = "string", Adapter = "table",
	})
	local options = Util.copy(DEFAULTS)
	for k, v in opts do
		options[k] = v
	end

	local self = setmetatable({
		Name = options.Name, Options = options, Windows = {}, Flags = {}, Keybinds = {}, _destroyed = false,
		_janitor = Util.Janitor.new(),
	}, Library)

	self.Adapter = Adapter.new(options.Adapter)
	self.Theme = Theme.new(options.Theme)
	self.Theme.Animations = options.Animations ~= false
	self.Config = Config.new(self.Adapter.Storage)
	self.Icons = Icons.new(self.Theme)
	self.Config:RegisterExtra("theme", {
		get = function() return self.Theme:Export() end,
		set = function(data) self.Theme:Import(data) end,
		reset = function() self.Theme:Reset() end,
	})

	self.Gui = Util.make("ScreenGui", {
		Name = options.GuiName or "ScriptHubUI", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = options.DisplayOrder,
		Parent = self.Adapter.GetParent(),
	})
	self._janitor:Add(self.Gui)
	self.Overlay = Overlay.new(self)
	self.Notifications = Notifications.new(self, options.NotificationPosition, options.MaxNotifications)
	return self
end

----------------------------------------------------------------------------
-- Internals used by every module
----------------------------------------------------------------------------
function Library:Dur(d)
	return self.Options.Animations == false and 0 or d
end

function Library:Tween(inst, props, dur, style, dir)
	return Util.tween(inst, props, self:Dur(dur), style, dir)
end

function Library:Viewport()
	local a = self.Gui.AbsoluteSize
	if a.X < 50 or a.Y < 50 then
		local cam = workspace.CurrentCamera
		return cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	return a
end

function Library:_refreshKeybindConflicts()
	for kb in self.Keybinds do
		kb:_updateConflict()
	end
end

----------------------------------------------------------------------------
-- Windows
----------------------------------------------------------------------------
function Library:CreateWindow(opts)
	if self._destroyed then
		error("[Library] the library was destroyed", 2)
	end
	local o = Util.copy(self.Options)
	for k, v in opts or {} do
		o[k] = v
	end
	o.Title = o.Title or self.Name
	local win = Window.new(self, o)
	self.Windows[#self.Windows + 1] = win
	return win
end

function Library:SetAnimations(on)
	self.Options.Animations = on and true or false
	self.Theme.Animations = self.Options.Animations
end

----------------------------------------------------------------------------
-- Notifications, dialogs, menus
----------------------------------------------------------------------------
function Library:Notify(opts)
	return self.Notifications:Notify(opts)
end

function Library:SetNotificationPosition(pos)
	self.Notifications:SetPosition(pos)
end

function Library:Confirm(opts)
	return self.Overlay:Confirm(opts)
end

-- Yields until the user answers; returns true when confirmed. Call from a coroutine/task, not an event handler you need to keep responsive.
function Library:ConfirmAsync(opts)
	local co = coroutine.running()
	local o = Util.copy(opts or {})
	o.Callback = function(result)
		task.spawn(co, result)
	end
	self.Overlay:Confirm(o)
	return coroutine.yield()
end

function Library:ContextMenu(items, opts)
	return self.Overlay:ContextMenu(items, opts)
end

----------------------------------------------------------------------------
-- Themes
----------------------------------------------------------------------------
function Library:SetTheme(name)
	return self.Theme:Set(name)
end
function Library:GetTheme()
	return self.Theme.Name
end
function Library:GetThemes()
	return self.Theme:List()
end
function Library:RegisterTheme(name, tokens)
	self.Theme:Register(name, tokens)
end
function Library:SetThemeValue(token, value)
	return self.Theme:SetValue(token, value)
end
function Library:CreateThemeEditor(tab)
	return ThemeEditor.build(self, tab)
end
function Library:CreateShowcase(window, opts)
	return Showcase.build(self, window, opts)
end
function Library:RegisterIcon(name, spec)
	self.Icons:Register(name, spec)
end

----------------------------------------------------------------------------
-- Configuration (flags -> values). Storage comes from the Adapter and can be replaced.
----------------------------------------------------------------------------
function Library:SaveConfig(name)
	return self.Config:Save(name)
end
function Library:LoadConfig(name)
	return self.Config:Load(name)
end
function Library:DeleteConfig(name)
	return self.Config:Delete(name)
end
function Library:ListConfigs()
	return self.Config:List()
end
function Library:ResetConfig()
	self.Config:Reset()
end
function Library:ExportConfig()
	return self.Config:Export()
end
function Library:ImportConfig(text)
	return self.Config:Import(text)
end
function Library:SetConfigStorage(storage)
	self.Config:SetStorage(storage)
end

function Library:Destroy()
	if self._destroyed then
		return
	end
	self._destroyed = true
	for _, w in table.clone(self.Windows) do
		w:Destroy()
	end
	self.Notifications:Destroy()
	self.Overlay:Destroy()
	self.Theme:Destroy()
	self.Keybinds = {}
	self.Flags = {}
	self._janitor:Destroy()
end
Library.Unload = Library.Destroy

return Library

--!nonstrict
-- Showcase: builds a component gallery, a theme editor tab and a configuration tab.
-- Library:CreateShowcase(window, { Theme = true, Config = true })
local Import = ...
local Util = Import("Util")

local Showcase = {}

function Showcase.build(lib, window, opts)
	opts = opts or {}
	local gallery = window:CreateTab({ Name = "Showcase", Icon = "star", Description = "Every component", Columns = 2 })

	----------------------------------------------------------------------
	-- Buttons & toggles
	----------------------------------------------------------------------
	local btns = gallery:CreateSubTab({ Name = "Buttons & Toggles" })
	local b = btns:CreateSection({ Name = "Buttons", Description = "Styles, icons, loading" })
	b:CreateButton({ Name = "Standard button", Description = "A plain action", Callback = function()
		lib:Notify({ Title = "Clicked", Content = "Standard button", Type = "Info" })
	end })
	b:CreateButton({ Name = "Primary button", Style = "Primary", Icon = "bolt", Callback = function()
		lib:Notify({ Title = "Primary", Type = "Success", Duration = 2 })
	end })
	b:CreateButton({ Name = "Destructive button", Style = "Destructive", Icon = "warning", Callback = function()
		lib:Notify({ Title = "Danger", Content = "Destructive action ran", Type = "Error" })
	end })
	b:CreateButton({ Name = "Loading button", Description = "Spins while its callback runs", Style = "Primary", AutoLoading = true, Callback = function()
		task.wait(2)
		lib:Notify({ Title = "Finished", Type = "Success", Duration = 2 })
	end })
	b:CreateButtonGroup({ Buttons = {
		{ Icon = "home", Callback = function() lib:Notify({ Title = "Home", Duration = 1.5 }) end },
		{ Icon = "settings", Callback = function() lib:Notify({ Title = "Settings", Duration = 1.5 }) end },
		{ Name = "Secondary" },
		{ Name = "Delete", Style = "Destructive", Icon = "close" },
	} })

	local t = btns:CreateSection({ Name = "Toggles", Description = "Three visual styles" })
	local sw = t:CreateToggle({ Name = "Switch style", Description = "Default animated switch", Default = true, Flag = "showcase.switch", Callback = function(v)
		print("[showcase] switch:", v)
	end })
	t:CreateToggle({ Name = "Checkbox style", Style = "Checkbox", Default = false, Flag = "showcase.checkbox" })
	t:CreateToggle({ Name = "Circle style", Style = "Circle", Default = true, Flag = "showcase.circle" })
	local disabled = t:CreateToggle({ Name = "Disabled toggle", Default = true })
	disabled:SetDisabled(true)
	t:CreateButton({ Name = "Flip the switch from code", Callback = function()
		sw:SetValue(not sw:GetValue())
	end })

	----------------------------------------------------------------------
	-- Sliders & inputs
	----------------------------------------------------------------------
	local inputs = gallery:CreateSubTab({ Name = "Sliders & Inputs" })
	local s = inputs:CreateSection({ Name = "Sliders" })
	s:CreateSlider({ Name = "Integer slider", Min = 0, Max = 100, Default = 50, Increment = 1, Flag = "showcase.int" })
	s:CreateSlider({ Name = "Decimal slider", Description = "Increment 0.05", Min = 0, Max = 1, Default = 0.25, Increment = 0.05, Flag = "showcase.dec" })
	s:CreateSlider({ Name = "Walk speed", Min = 8, Max = 120, Default = 16, Increment = 2, Suffix = " st/s", Flag = "showcase.speed" })
	local ti = inputs:CreateSection({ Name = "Text inputs" })
	ti:CreateTextInput({ Name = "Single line", Placeholder = "Type here", Flag = "showcase.text", Callback = function(v)
		lib:Notify({ Title = "Text committed", Content = v, Duration = 2 })
	end })
	ti:CreateTextInput({ Name = "Numeric (10 - 500)", Numeric = true, Min = 10, Max = 500, Default = 100, Flag = "showcase.number", NotifyInvalid = true })
	ti:CreateTextInput({ Name = "Validated (letters only)", Placeholder = "abc", Validate = function(text)
		return text:match("^%a*$") ~= nil, "Letters only"
	end, NotifyInvalid = true })
	ti:CreateTextInput({ Name = "Multiline", Multiline = true, Placeholder = "Several lines...", Flag = "showcase.multiline" })
	ti:CreateTextInput({ Placeholder = "Input without a label" })

	----------------------------------------------------------------------
	-- Selection
	----------------------------------------------------------------------
	local sel = gallery:CreateSubTab({ Name = "Selection" })
	local d = sel:CreateSection({ Name = "Dropdowns" })
	d:CreateDropdown({ Name = "Single select", Options = { "One", "Two", "Three" }, Default = "One", Flag = "showcase.single" })
	d:CreateDropdown({ Name = "Multi select", Multi = true, Options = { "Red", "Green", "Blue", "Gold", "Teal" }, Default = { "Red", "Blue" }, Flag = "showcase.multi" })
	local many = {}
	for i = 1, 40 do
		many[i] = "Option " .. i
	end
	d:CreateDropdown({ Name = "Searchable + scroll", Searchable = true, Options = many, Default = "Option 7", Flag = "showcase.search" })
	local dyn = d:CreateDropdown({ Name = "Dynamic options", Options = { "Alpha", "Beta" }, Flag = "showcase.dynamic" })
	local n = 0
	d:CreateButton({ Name = "Add an option", Callback = function()
		n += 1
		local list = dyn:GetOptions()
		table.insert(list, "Added " .. n)
		dyn:SetOptions(list, true)
	end })
	local c = sel:CreateSection({ Name = "Color & keys" })
	local picker = c:CreateColorPicker({ Name = "Accent color", Description = "Wheel-free HSV square, RGB, HEX, alpha", Default = Color3.fromRGB(130, 90, 255), Flag = "showcase.color", Callback = function(color, alpha)
		print(("[showcase] color %s alpha %.2f"):format(Util.toHex(color), 1 - alpha))
	end })
	c:CreateButton({ Name = "Apply to theme accent", Callback = function()
		lib:SetThemeValue("Accent", picker:GetValue())
	end })
	c:CreateKeybind({ Name = "Toggle key (Toggle mode)", Default = Enum.KeyCode.F, Mode = "Toggle", Flag = "showcase.keyToggle", Callback = function(active)
		lib:Notify({ Title = "Toggle key", Content = active and "ON" or "OFF", Duration = 1.5 })
	end })
	c:CreateKeybind({ Name = "Hold key (Hold mode)", Default = Enum.KeyCode.G, Mode = "Hold", Flag = "showcase.keyHold", Callback = function(active)
		print("[showcase] hold:", active)
	end })
	local menuKey = c:CreateKeybind({ Name = "Toggle menu", Description = "Right-click a key for modes", Default = window.ToggleKey or Enum.KeyCode.RightShift, Flag = "showcase.menuKey" })
	menuKey.Changed:Connect(function(key)
		window:SetToggleKey(key)
	end)

	----------------------------------------------------------------------
	-- Display
	----------------------------------------------------------------------
	local disp = gallery:CreateSubTab({ Name = "Display" })
	local l = disp:CreateSection({ Name = "Text & status" })
	l:CreateLabel({ Text = "Header label", Style = "Header" })
	l:CreateLabel({ Text = "A dim label for secondary information.", Style = "Dim" })
	l:CreateParagraph({ Title = "Paragraph", Content = "Paragraphs wrap automatically and size themselves to their content, which makes them useful for help text and changelogs." })
	l:CreateDivider({ Text = "Divider with text" })
	l:CreateBadge({ Name = "Badge", Text = "NEW", Type = "Success" })
	l:CreateBadge({ Name = "Badge", Text = "BETA", Type = "Warning" })
	l:CreateStatus({ Name = "Server", Status = "Online", Type = "Success" })
	l:CreateStatus({ Name = "Updater", Status = "Degraded", Type = "Warning" })
	local p = disp:CreateSection({ Name = "Progress & cards" })
	local bar = p:CreateProgressBar({ Name = "Progress bar", Default = 35 })
	p:CreateProgressBar({ Name = "Indeterminate", Color = "Info" }):SetIndeterminate(true)
	p:CreateButton({ Name = "Animate progress", Callback = function()
		for i = 0, 100, 10 do
			bar:SetValue(i)
			task.wait(0.15)
		end
	end })
	p:CreateCard({ Title = "Clickable card", Content = "Cards combine an icon, title and text. This one runs a callback.", Icon = "star", Accent = true, Callback = function()
		lib:Notify({ Title = "Card clicked", Type = "Info" })
	end })
	local ex = disp:CreateSection({ Name = "Nested & expandable" })
	local inner = ex:CreateExpandable({ Name = "Expandable section" })
	inner:CreateToggle({ Name = "Toggle inside" })
	inner:CreateSlider({ Name = "Slider inside" })
	local deeper = inner:CreateSection({ Name = "Nested section" })
	deeper:CreateLabel({ Text = "Sections nest as deep as you need." })

	----------------------------------------------------------------------
	-- Overlays
	----------------------------------------------------------------------
	local ov = gallery:CreateSubTab({ Name = "Overlays" })
	local nsec = ov:CreateSection({ Name = "Notifications" })
	for _, kind in { "Info", "Success", "Warning", "Error" } do
		nsec:CreateButton({ Name = kind .. " notification", Callback = function()
			lib:Notify({ Title = kind, Content = "This is a " .. kind:lower() .. " notification with a description.", Type = kind })
		end })
	end
	nsec:CreateButton({ Name = "Persistent notification", Callback = function()
		lib:Notify({ Title = "Persistent", Content = "Click to dismiss.", Type = "Custom", Duration = 0, Icon = "star" })
	end })
	nsec:CreateDropdown({ Name = "Position", Options = { "TopLeft", "TopCenter", "TopRight", "BottomLeft", "BottomCenter", "BottomRight" }, Default = "BottomRight", Callback = function(pos)
		lib:SetNotificationPosition(pos)
		lib:Notify({ Title = "Moved", Content = pos, Duration = 2 })
	end })
	local dsec = ov:CreateSection({ Name = "Dialogs & menus" })
	dsec:CreateButton({ Name = "Confirmation dialog", Callback = function()
		lib:Confirm({ Title = "Delete everything?", Content = "This cannot be undone.", ConfirmText = "Delete", Destructive = true, Callback = function(yes)
			lib:Notify({ Title = yes and "Deleted" or "Cancelled", Type = yes and "Error" or "Info", Duration = 2 })
		end })
	end })
	local ctxBtn = dsec:CreateButton({ Name = "Right-click or long-press me", Description = "Opens a context menu" })
	ctxBtn:AttachContextMenu({
		{ Name = "Copy", Icon = "list", Callback = function() lib:Notify({ Title = "Copy", Duration = 1.5 }) end },
		{ Name = "Rename", Callback = function() lib:Notify({ Title = "Rename", Duration = 1.5 }) end },
		{ Separator = true },
		{ Name = "Disabled item", Disabled = true },
		{ Name = "Delete", Danger = true, Callback = function() lib:Notify({ Title = "Delete", Type = "Error", Duration = 1.5 }) end },
	})
	local themes = dsec:CreateDropdown({ Name = "Switch theme", Options = lib:GetThemes(), Default = lib:GetTheme(), Callback = function(name)
		if name then
			lib:SetTheme(name)
		end
	end })
	gallery:CreateSearchBar({ Placeholder = "Filter components in this tab..." })

	----------------------------------------------------------------------
	-- Theme + Config tabs
	----------------------------------------------------------------------
	local result = { Gallery = gallery }
	if opts.Theme ~= false then
		local tt = window:CreateTab({ Name = "Theme", Icon = "palette", Description = "Live theme editor", Columns = 2 })
		lib:CreateThemeEditor(tt)
		result.Theme = tt
	end
	if opts.Config ~= false then
		local ct = window:CreateTab({ Name = "Config", Icon = "settings", Description = "Save, load, share", Columns = 2 })
		local name = "default"
		local cs = ct:CreateSection({ Name = "Profiles", Side = "Left", Description = "Storage: " .. tostring(lib.Adapter.Capabilities.Storage) })
		cs:CreateTextInput({ Name = "Config name", Default = name, Placeholder = "default", MaxLength = 32, Callback = function(v)
			name = v
		end })
		local list = cs:CreateDropdown({ Name = "Saved configs", Options = lib:ListConfigs() })
		local function refresh()
			list:SetOptions(lib:ListConfigs(), false, true)
		end
		cs:CreateButtonGroup({ Buttons = {
			{ Name = "Save", Style = "Primary", Callback = function()
				local ok, err = lib:SaveConfig(name)
				lib:Notify({ Title = ok and "Saved" or "Save failed", Content = ok and name or err, Type = ok and "Success" or "Error" })
				refresh()
			end },
			{ Name = "Load", Callback = function()
				local ok, info = lib:LoadConfig(list:GetValue() or name)
				lib:Notify({ Title = ok and "Loaded" or "Load failed", Content = ok and (info.Applied .. " settings applied") or info, Type = ok and "Success" or "Error" })
			end },
			{ Name = "Delete", Style = "Destructive", Callback = function()
				lib:DeleteConfig(list:GetValue() or name)
				refresh()
			end },
		} })
		cs:CreateButton({ Name = "Reset all to defaults", Callback = function()
			lib:ResetConfig()
			lib:Notify({ Title = "Reset", Content = "Every flagged component returned to its default.", Type = "Info" })
		end })
		local xs = ct:CreateSection({ Name = "Import / export", Side = "Right", Description = "Share configs as JSON text" })
		local box = xs:CreateTextInput({ Name = "Config JSON", Multiline = true, Placeholder = "Paste a config here to import", Height = 110 })
		xs:CreateButtonGroup({ Buttons = {
			{ Name = "Export", Callback = function()
				local json = lib:ExportConfig()
				box:SetValue(json, true)
				local copied = lib.Adapter.SetClipboard(json)
				lib:Notify({ Title = "Exported", Content = copied and "Copied to clipboard" or "Shown in the box (no clipboard)", Type = "Success" })
			end },
			{ Name = "Import", Callback = function()
				local ok, info = lib:ImportConfig(box:GetText())
				lib:Notify({ Title = ok and "Imported" or "Import failed", Content = ok and (info.Applied .. " settings applied") or info, Type = ok and "Success" or "Error" })
			end },
		} })
		xs:CreateButton({ Name = "Unload UI", Style = "Destructive", Callback = function()
			lib:Confirm({ Title = "Unload?", Content = "Destroys every window and connection.", Destructive = true, ConfirmText = "Unload", Callback = function(yes)
				if yes then
					lib:Destroy()
				end
			end })
		end })
		result.Config = ct
	end
	return result
end

return Showcase

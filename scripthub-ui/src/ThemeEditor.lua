--!nonstrict
-- ThemeEditor: builds preset selector, per-token color pickers, shape/typography controls and a live preview
-- into any Tab. All controls are ordinary components, so the preview is the real UI.
local Import = ...
local Util = Import("Util")
local Theme = Import("Theme")

local ThemeEditor = {}

local LABELS = {
	Background = "Window background", Panel = "Panels & sidebar", Surface = "Component background",
	SurfaceHover = "Hover state", SurfaceActive = "Active / pressed state", Border = "Borders",
	Accent = "Accent", AccentText = "Text on accent", Text = "Primary text", TextDim = "Secondary text",
	Success = "Success", Warning = "Warning", Error = "Error", Info = "Info",
}

function ThemeEditor.build(lib, tab)
	local theme = lib.Theme
	local syncing = false
	local pickers = {}

	local presetSec = tab:CreateSection({ Name = "Theme", Description = "Pick a preset or edit any color below", Side = "Left" })
	local presets = presetSec:CreateDropdown({
		Name = "Preset", Options = theme:List(), Default = theme.Name,
		Callback = function(name)
			if not syncing and name then
				theme:Set(name)
			end
		end,
	})
	presetSec:CreateButtonGroup({
		Buttons = {
			{ Name = "Copy theme", Icon = "list", Callback = function()
				local ok = lib.Adapter.SetClipboard(game:GetService("HttpService"):JSONEncode(theme:Export()))
				lib:Notify({
					Title = ok and "Theme copied" or "Clipboard unavailable", Type = ok and "Success" or "Warning",
					Content = ok and "Paste it into a config import box." or "This runtime exposes no clipboard function.",
				})
			end },
			{ Name = "Reset", Callback = function()
				theme:Reset()
			end },
		},
	})

	local shape = tab:CreateSection({ Name = "Shape & Typography", Side = "Left" })
	local radius = shape:CreateSlider({
		Name = "Corner radius", Min = 0, Max = 16, Default = theme.Values.Radius, Increment = 1,
		Callback = function(v)
			if not syncing then
				theme:SetValue("Radius", v)
			end
		end,
	})
	local textSize = shape:CreateSlider({
		Name = "Text size", Min = 11, Max = 18, Default = theme.Values.TextSize, Increment = 1,
		Callback = function(v)
			if not syncing then
				theme:SetValue("TextSize", v)
			end
		end,
	})
	local transparency = shape:CreateSlider({
		Name = "Window transparency", Min = 0, Max = 0.6, Default = theme.Values.Transparency, Increment = 0.05,
		Callback = function(v)
			if not syncing then
				theme:SetValue("Transparency", v)
			end
		end,
	})
	local font = shape:CreateDropdown({
		Name = "Font", Options = Theme.Fonts, Default = theme.Values.Font,
		Callback = function(name)
			if not syncing and name then
				theme:SetValue("Font", name)
			end
		end,
	})

	local colors = tab:CreateSection({ Name = "Colors", Side = "Right" })
	for _, token in Theme.Palette do
		pickers[token] = colors:CreateColorPicker({
			Name = LABELS[token] or token, Default = theme.Values[token], Alpha = false,
			Callback = function(c)
				if not syncing then
					theme:SetValue(token, c)
				end
			end,
		})
	end

	local preview = tab:CreateSection({ Name = "Live preview", Description = "These are real components", Side = "Right" })
	preview:CreateButton({ Name = "Primary button", Description = "Uses the accent color", Style = "Primary" })
	preview:CreateButton({ Name = "Secondary button" })
	preview:CreateButton({ Name = "Destructive button", Style = "Destructive" })
	preview:CreateToggle({ Name = "Toggle", Default = true })
	preview:CreateSlider({ Name = "Slider", Default = 60 })
	preview:CreateProgressBar({ Name = "Progress", Default = 70 })
	preview:CreateBadge({ Name = "Badge", Text = "PREVIEW", Type = "Accent" })

	local function sync()
		syncing = true
		presets:SetOptions(theme:List(), true, true)
		presets:SetValue(theme.Name, true)
		radius:SetValue(theme.Values.Radius, true)
		textSize:SetValue(theme.Values.TextSize, true)
		transparency:SetValue(theme.Values.Transparency, true)
		font:SetValue(theme.Values.Font, true)
		for token, p in pickers do
			p:SetValue(theme.Values[token], true)
		end
		syncing = false
	end
	local conn = theme.Changed:Connect(sync)
	presetSec._janitor:Add(conn)
	return { Presets = presets, Pickers = pickers, Radius = radius, TextSize = textSize, Font = font }
end

return ThemeEditor

--!nonstrict
-- Example: minimal hub using the public API, plus the full showcase.
-- Load the bundle however your runtime allows (see README "Installation").
local Library = loadstring(game:HttpGet("https://YOUR-HOST/dist/Library.lua"))()

local Hub = Library.new({
	Name = "My Script Hub",
	Theme = "Midnight",
	Size = UDim2.fromOffset(650, 450),
	ToggleKey = Enum.KeyCode.RightShift,
	NotificationPosition = "BottomRight",
	-- Adapter = { Parent = game:GetService("CoreGui") },   -- optional: choose where the ScreenGui lives
})

local Window = Hub:CreateWindow({ Subtitle = "v1.0", TabSearch = false })

local MainTab = Window:CreateTab({ Name = "Main", Icon = "home", Description = "General controls" })
local Section = MainTab:CreateSection({ Name = "General" })

Section:CreateButton({
	Name = "Example Button",
	Description = "An example button",
	Callback = function()
		print("Clicked")
	end,
})

Section:CreateToggle({
	Name = "Example Toggle",
	Default = false,
	Flag = "example.toggle",
	Callback = function(value)
		print(value)
	end,
})

Section:CreateSlider({
	Name = "Example Slider",
	Min = 0,
	Max = 100,
	Default = 50,
	Increment = 1,
	Flag = "example.slider",
	Callback = function(value)
		print(value)
	end,
})

Section:CreateDropdown({
	Name = "Example Dropdown",
	Options = { "One", "Two", "Three" },
	Default = "One",
	Flag = "example.dropdown",
	Callback = function(value)
		print(value)
	end,
})

Section:CreateColorPicker({
	Name = "Accent Color",
	Default = Color3.fromRGB(130, 90, 255),
	Flag = "example.color",
	Callback = function(color, transparency)
		print(color, transparency)
		Hub:SetThemeValue("Accent", color)
	end,
})

local menuKey = Section:CreateKeybind({
	Name = "Toggle Menu",
	Default = Enum.KeyCode.RightShift,
	Mode = "Toggle",
	Flag = "example.menuKey",
	Callback = function()
		print("Activated")
	end,
})
-- keep the window's own toggle key in sync with the keybind component
menuKey.Changed:Connect(function(key)
	Window:SetToggleKey(key)
end)

-- Programmatic control: every component exposes the same methods
local toggle = Hub.Flags["example.toggle"]
toggle:SetValue(true) -- fires Callback
print(toggle:GetValue())
toggle:SetVisible(true)
toggle:SetDisabled(false)

-- Gallery of every component + theme editor + config tabs
Hub:CreateShowcase(Window)

-- Persistence: optional, storage comes from the adapter (file API if present, memory otherwise)
-- Hub:LoadConfig("default")

Hub:Notify({ Title = "Loaded", Content = "Press RightShift to toggle the menu.", Type = "Success" })

-- Later: Hub:Destroy()  -- disconnects everything and removes the ScreenGui

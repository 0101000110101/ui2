# API Reference

Conventions: methods use `:`; all `Create*` methods take an options table (a bare string is accepted as a name).
Every component accepts `Flag` (config key), `Visible`, `Disabled`, `FireInitial` (run the callback once after creation)
and `Callback`. Invalid option types raise an error naming the component and field.

## Library

```lua
local Hub = Library.new(options)
```

| Option | Default | Notes |
|---|---|---|
| `Name` | `"Script Hub"` | default window title |
| `Theme` | `"Dark"` | `Dark, Light, Midnight, AMOLED, Purple, Custom` or a registered theme |
| `Size` | `650x450` | default window size (offset) |
| `ToggleKey` | `RightShift` | window show/hide key; `nil` disables |
| `Animations` | `true` | |
| `NotificationPosition` | `"BottomRight"` | `TopLeft/TopCenter/TopRight/BottomLeft/BottomCenter/BottomRight` |
| `MaxNotifications` | `6` | oldest is closed first |
| `Resizable`, `CloseBehavior`, `TabSearch`, `MobileButton`, `Logo`, `Subtitle` | | defaults for windows |
| `Adapter` | | see README |

| Method | Description |
|---|---|
| `CreateWindow(opts?)` | returns Window; opts override the library options (`Title`, `Subtitle`, `Logo`, `Size`, `Position`, `MinSize`, `MaxSize`, `ToggleKey`, `Resizable`, `CloseBehavior` = `"Hide" \| "Destroy" \| "Confirm"`, `TabSearch`, `MobileButton`, `CursorIcons = { Resize = assetId }`) |
| `Notify(opts)` | `Title, Content, Type (Info/Success/Warning/Error/Custom), Icon, Duration (0 = persistent), Color, Callback`; returns `{ Close() }` |
| `SetNotificationPosition(pos)` | |
| `Confirm(opts)` | `Title, Content, ConfirmText, CancelText, Destructive, HideCancel, Callback(confirmed)` |
| `ConfirmAsync(opts)` | yields, returns boolean |
| `ContextMenu(items, { Position })` | items: `{ Name, Icon, Callback, Disabled, Danger }` or `{ Separator = true }` |
| `SetTheme(name)`, `GetTheme()`, `GetThemes()` | |
| `RegisterTheme(name, tokens)` | missing tokens fall back to Dark |
| `SetThemeValue(token, value)` | switches to `Custom` |
| `CreateThemeEditor(tab)`, `CreateShowcase(window, { Theme, Config })` | |
| `RegisterIcon(name, { Image, RectOffset, RectSize })` | |
| `SaveConfig(name)`, `LoadConfig(name)`, `DeleteConfig(name)`, `ListConfigs()`, `ResetConfig()`, `ExportConfig()`, `ImportConfig(json)`, `SetConfigStorage(storage)` | `Save/Load/Import` return `ok, err_or_report` (report: `{ Applied, Skipped }`) |
| `SetAnimations(bool)` | |
| `Destroy()` / `Unload()` | |
| `Flags[flag]` | the component registered under `flag` |

Theme tokens: `Background Panel Surface SurfaceHover SurfaceActive Border Accent AccentText Text TextDim Success Warning Error Info`
(Color3) and `Radius TextSize Transparency` (number), `Font FontBold FontMono` (Enum.Font names).

## Window

`CreateTab(opts)`, `CreateTabHeader(text)`, `GetTab(name)`, `SelectTab(tab|name)`, `SetTitle`, `SetSubtitle`, `SetToggleKey(key)`,
`SetSize(w, h)`, `GetSize()`, `Show()`, `Hide()`, `Toggle()`, `IsVisible()`, `Minimize()`, `Restore()`, `ToggleMinimize()`,
`IsMinimized()`, `Close()`, `Destroy()`. Signals: `Shown`, `Hidden`, `Resized(w, h)`, `Closed(behavior)`, `Changed(tab)`.

## Tab

`CreateTab({ Name, Icon, Description, Columns = 1|2, Visible })`.
`CreateSection(opts)`, `CreateSubTab({ Name, Columns })` (returns a View with `CreateSection`; tab-level sections created before the first
subtab become a "General" chip), `CreateSearchBar({ Placeholder, Callback })` (filters every section in the tab), `SetVisible(bool)`, `Select()`, `SetName(text)`, `Destroy()`.

## Section

`CreateSection({ Name, Description, Side = "Left"|"Right", Collapsible, Collapsed, Visible })` on a Tab/View;
on a Section it nests. `CreateExpandable(opts)` = nested collapsible section.
`SetCollapsed/Collapse/Expand/IsCollapsed`, `SetName`, `SetVisible`, `GetComponents`, `Destroy`.

## Components

Shared methods (all components): `SetVisible(bool)`, `GetVisible()`, `SetDisabled(bool)`, `GetDisabled()`, `SetName(text)`, `Destroy()`,
`AttachContextMenu(items)`, signal `Changed`. Value components also have `SetValue(v, silent?)` / `GetValue()` (`silent = true` skips callbacks).

| Component | Options | Value / extras |
|---|---|---|
| `CreateButton` | `Name, Description, Style (Primary/Secondary/Destructive), Icon, AutoLoading, Callback()` | `SetLoading(bool)`, `IsLoading()`, `SetStyle(name)`, `SetDescription(text)`; `AutoLoading` shows a spinner until the callback returns |
| `CreateButtonGroup` | `Buttons = { { Name?, Icon?, Style?, Callback, Disabled } }`, `Height` | `.Buttons[i]:SetText/SetDisabled`; omit `Name` for icon-only |
| `CreateToggle` | `Name, Description, Default, Style (Switch/Checkbox/Circle), Callback(bool)` | boolean; `Toggle()` |
| `CreateSlider` | `Name, Description, Min, Max, Default, Increment, Suffix, Decimals, ShowInput, Callback(number)` | number; `SetRange(min, max)` |
| `CreateDropdown` | `Name, Options, Default, Multi, Searchable, MaxVisible, Placeholder, Callback(value)` | single: string/nil; multi: array in option order; `SetOptions(list, keepSelection?, silent?)`, `GetOptions()`, `Open()`, `Close()` |
| `CreateColorPicker` | `Name, Default, Transparency, Alpha, Presets, Callback(color, transparency)` | `Color3`; `SetTransparency/GetTransparency` (0 = opaque), `SetHSV/GetHSV` |
| `CreateKeybind` | `Name, Default, Mode (Toggle/Hold/Press), Conflict (Warn/Block/Replace/Allow), Callback(active, key), OnBindChanged(key)` | EnumItem/nil; `SetMode/GetMode`, `GetState/SetState`, `GetKeyName()`; signals `Changed(key)`, `Activated(active)`; click to rebind, `Esc` cancels, `Backspace` clears, right-click for modes |
| `CreateTextInput` | `Name, Default, Placeholder, Multiline, Height, Numeric, Min, Max, MaxLength, Validate(text) -> bool[, msg], Live, NotifyInvalid, Callback(value)` | string or number; `GetText()`, `Focus()`, `SetPlaceholder` |
| `CreateLabel` | `Text, Style (Normal/Dim/Header)` | `SetValue(text)` |
| `CreateParagraph` | `Title, Content, RichText` | `SetValue(text)`, `SetTitle` |
| `CreateDivider` | `Text?` | |
| `CreateSearchBar` | `Placeholder, Callback(text)` | filters the owning section (or tab via `Tab:CreateSearchBar`) |
| `CreateProgressBar` | `Name, Min, Max, Default, Color, Suffix` | number; `SetIndeterminate(bool)`, `SetColor(name)` |
| `CreateBadge` | `Name, Text, Type` | `SetValue(text, type?)` |
| `CreateStatus` | `Name, Status, Type, Pulse` | `SetValue(text, type?)`, `SetPulse(bool)` |
| `CreateCard` | `Title, Content, Icon, Accent, Callback` | `SetValue(content, title?)` |

Types for `Type`/`Color`: `Accent, Success, Warning, Error, Info, Neutral`.

## Config format

```json
{ "version": 1, "flags": { "example.toggle": true, "example.color": { "color": {"__t":"Color3","r":0.5,"g":0.35,"b":1}, "transparency": 0 } }, "extras": { "theme": { "Name": "Midnight", "Values": { } } } }
```

Unknown flags are ignored, malformed values are skipped and reported in `Skipped`, newer `version` values are rejected.

## Icon names

Vector: `close minimize plus check search chevron-down chevron-up chevron-left chevron-right dot`.
Glyph: `home settings star heart info warning error success user list menu keyboard bolt target eye palette code folder cube bell play lock flag sword globe wrench`.
Anything starting with `rbxasset`, a number, or a name registered with `RegisterIcon` becomes an image.

## Not included

No game-modifying features (aimbot, ESP, etc.) and no GUI-hiding or anti-detection helpers: the GUI parents to `PlayerGui` unless you pass `Adapter.Parent`.

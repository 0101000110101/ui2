# ScriptHub UI Library

A modular Luau UI framework for Roblox with a script-hub look: sidebar tabs, row-based controls with
descriptions, a full theme engine, a configuration manager, notifications and a component showcase.

> **Status: not yet run in Roblox.** The sources pass `tools/lint.py` (block/bracket balance and a few
> Roblox pitfalls) and the bundle builds, but no Luau runtime or Studio was available when this was written.
> Expect to fix a few runtime errors on first launch. See "Verification checklist" below.

## 1. Reference image analysis

| Image | What it contributes |
|---|---|
| 6 (green "Name \| Version" hub) | **Primary layout**: title bar with logo + minimize/close and a 1px accent line, narrow left sidebar with an accent indicator bar on the active tab, content as a stack of rows (title + description on the left, control on the right), top search bar, slider with boxed value, boxed keybind, accent-filled title row |
| 1 (DMS settings) | Card surfaces (panel > row layering), pill chips for subtabs, accent-filled active state, 1px borders, soft radii, inline conflict warnings on keybinds, Cancel/Add dialog buttons |
| 2, 3 (Linoria-style) | Dense section boxes, mono-font values, color picker anatomy: saturation/value square + hue strip + alpha strip + R/G/B boxes + HEX box + preset swatches, profile/config panels |
| 4 (minimal) | Flat dark rows, subtle gray sliders/toggles, restrained hover states |
| 5 (Iris/ImGui) | Live theme editor with per-color inputs (basis for the theme editor tab), stacked windows |
| 7 (aim/ESP menu) | Bottom tab strip idea (not used), key labels like `MB2`, side preview panel idea (the theme editor's live preview) |

Combined design system (all values are theme tokens, so every one is editable):

- **Layering**: `Background` (window) < `Panel` (sidebar, section cards) < `Surface` (rows/controls) < `SurfaceHover` < `SurfaceActive`.
- **Row**: 38px (54px with description), 12px side padding, 1px `Border`, radius = theme radius - 2.
- **Typography**: Gotham 13px body, GothamBold titles, `Code` mono for values/keys (all themeable).
- **Motion**: 0.1-0.16s state tweens, 0.22s window open (fade + 10px slide), toast slide-in, no bounce except toasts.
- **Accent usage**: title underline, active tab indicator, filled switches/sliders, focus rings, primary buttons.

Deviations from the brief, on purpose: the color picker is the **square HSV picker shown in images 2 and 3**, not a
circular wheel (a wheel needs a texture asset or `EditableImage`; the square needs neither). Icons are drawn from
Frames or glyphs because no icon asset IDs could be verified; register real sprites with `Library:RegisterIcon`.

## 2. Architecture

```
src/
  Util.lua           Janitor, Signal, instance builder, tween, number/color helpers, drag helper
  Adapter.lua        ONLY place touching runtime-specific APIs (file API, clipboard, HttpGet, cursor, GUI parent)
  Icons.lua          vector + glyph + registered image icons
  Theme.lua          tokens, presets, live bindings, import/export
  Config.lua         flags -> values, validation, JSON export/import, storage adapter (no Instances)
  Kit.lua            shared row/button/text builders and the component base (SetVisible, SetDisabled, Destroy, ...)
  Overlay.lua        popup layer, context menu, confirmation dialog
  Notifications.lua  toast stack
  Button/Toggle/Slider/Dropdown/ColorPicker/Keybind/TextInput/Misc.lua   components
  Section.lua        Section (nested, collapsible) and View (column layout)
  Window.lua         Window and Tab (subtabs, tab search, page transitions)
  ThemeEditor.lua    theme editor tab builder
  Showcase.lua       component gallery + theme + config tabs
  Init.lua           public Library API
tools/bundle.py      builds dist/Library.lua (single entry point)
tools/lint.py        structural lint
examples/Example.lua usage
```

Modules are plain chunks that start with `local Import = ...`; the bundler wraps each in a function with a lazy
module cache, so the result is **one file with no ModuleScript hierarchy**. Every component is built with the same
helpers, so spacing, borders, hover/press states and the method set are identical across controls.

Key decisions:

- **Theme bindings**: each themed instance registers a property map (`token` or `function(theme)`). `Theme:Set` or any
  editor change re-evaluates all of them, so existing components update in place. State-dependent colors (hover, on/off)
  are functions over component state and are re-evaluated with `Theme:Update` (tweened).
- **Cleanup**: every component owns a Janitor; `component:Destroy()` is idempotent, unregisters its flag, disconnects its
  connections and destroys its instances. `Library:Destroy()` tears down windows, popups, notifications and the ScreenGui.
- **Deferred-safe**: nothing relies on handler ordering. User callbacks run in their own protected thread (`task.spawn`),
  so a yielding or erroring callback cannot stall the UI.
- **Persistence is separate**: `Config` knows nothing about Instances; components register `{get, set, default}`.

## 3. Installation

**Single file (recommended).** Host `dist/Library.lua` anywhere you can `HttpGet`, then:

```lua
local Library = loadstring(game:HttpGet("https://YOUR-HOST/dist/Library.lua"))()
```

**Inline.** Paste the contents of `dist/Library.lua` into a script that returns the same value
(it already ends with `return __import("Init")`). It also works as a Studio `ModuleScript` required from a `LocalScript`.

**Rebuild** after editing `src/`: `python3 tools/bundle.py && python3 tools/lint.py`.

### Runtime adapter

Everything environment-specific lives in `Adapter.lua` and can be overridden:

```lua
Library.new({
  Adapter = {
    Parent = game:GetService("CoreGui"),        -- default: LocalPlayer.PlayerGui
    Storage = myStorage,                         -- { read(key), write(key, text), delete(key), list() }
    Folder = "MyHub",                            -- folder for the built-in file storage
    SetClipboard = function(text) ... end,
    HttpGet = function(url) ... end,
    SetCursor = function(assetId) ... end,
  },
})
```

Storage is feature-detected: `writefile`/`readfile`/`isfile` (+ `makefolder`/`listfiles`/`delfile`) if present,
otherwise in-memory. No filesystem API is assumed.

## 4. Verification checklist (do this on first run)

Run the showcase and check:

1. Window opens, drags by the title bar, resizes from the bottom-right grip, minimizes/restores, closes (hides) and reopens with `RightShift`.
2. Each tab switches; subtab chips switch; tab search (`TabSearch = true`) filters.
3. Toggles (3 styles), sliders (drag, type a value), dropdowns (single, multi, search, dynamic), keybinds (click to rebind, `Esc` cancels, `Backspace` clears, right-click for modes).
4. Color picker: drag square/hue/alpha, type RGB/HEX, click presets; confirm `GetValue()` returns the expected `Color3`.
5. **Pointer position in the color picker square**: if the knob lands ~30-60px off vertically, adjust `Util.pointer` (GUI inset handling).
6. Theme switching updates every visible component; theme editor edits update live.
7. Config tab: save, change settings, load, reset, export, import.
8. Notifications at all six positions; confirm dialog; context menu (right-click or long-press).
9. `Library:Destroy()` leaves no ScreenGui and no stray connections (check the Developer Console memory tab over repeated create/destroy cycles).
10. On a touch device: sliders and the color picker drag without scrolling the page.

Known unknowns: glyph icons depend on font fallback for symbols; `CanvasGroup` text can look softer than plain frames
during fades; `Mouse.Icon`-based cursors need asset IDs you supply via `CursorIcons`.

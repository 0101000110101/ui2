--!nonstrict
-- Util: Janitor (cleanup), Signal, instance builder, tweens, number/color helpers, pointer drag.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

local Util = {}

----------------------------------------------------------------------------
-- Safe callbacks: each user callback runs in its own thread, errors are warned.
----------------------------------------------------------------------------
function Util.safeCall(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	local args = table.pack(...)
	task.spawn(function()
		local ok, err = xpcall(fn, function(e)
			return debug.traceback(tostring(e), 2)
		end, table.unpack(args, 1, args.n))
		if not ok then
			warn("[Library] callback error: " .. tostring(err))
		end
	end)
end

----------------------------------------------------------------------------
-- Janitor
----------------------------------------------------------------------------
local Janitor = {}
Janitor.__index = Janitor

local function clean(item)
	local kind = typeof(item)
	if kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "function" then
		item()
	elseif kind == "thread" then
		pcall(task.cancel, item)
	elseif kind == "table" then
		if type(item.Destroy) == "function" then
			item:Destroy()
		elseif type(item.Disconnect) == "function" then
			item:Disconnect()
		end
	end
end

function Janitor.new()
	return setmetatable({ _items = {}, _dead = false }, Janitor)
end

function Janitor:Add(item)
	if self._dead then
		clean(item)
		return item
	end
	self._items[#self._items + 1] = item
	return item
end

function Janitor:Connect(signal, fn)
	return self:Add(signal:Connect(fn))
end

function Janitor:Remove(item)
	local i = table.find(self._items, item)
	if i then
		table.remove(self._items, i)
	end
end

function Janitor:Clean()
	local items = self._items
	self._items = {}
	for i = #items, 1, -1 do
		local ok, err = pcall(clean, items[i])
		if not ok then
			warn("[Library] cleanup error: " .. tostring(err))
		end
	end
end

function Janitor:Destroy()
	if self._dead then
		return
	end
	self._dead = true
	self:Clean()
end

Util.Janitor = Janitor

----------------------------------------------------------------------------
-- Signal (synchronous list of handlers; handlers run via safeCall)
----------------------------------------------------------------------------
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _h = {} }, Signal)
end

function Signal:Connect(fn)
	local signal = self
	local handler = { fn = fn, dead = false }
	table.insert(self._h, handler)
	local conn = { Connected = true }
	function conn.Disconnect(c)
		if not c.Connected then
			return
		end
		c.Connected = false
		handler.dead = true
		local i = table.find(signal._h, handler)
		if i then
			table.remove(signal._h, i)
		end
	end
	return conn
end

function Signal:Once(fn)
	local conn
	conn = self:Connect(function(...)
		conn:Disconnect()
		fn(...)
	end)
	return conn
end

function Signal:Wait()
	local co = coroutine.running()
	self:Once(function(...)
		task.spawn(co, ...)
	end)
	return coroutine.yield()
end

function Signal:Fire(...)
	for _, h in table.clone(self._h) do
		if not h.dead then
			Util.safeCall(h.fn, ...)
		end
	end
end

function Signal:Destroy()
	for _, h in self._h do
		h.dead = true
	end
	self._h = {}
end

Util.Signal = Signal

----------------------------------------------------------------------------
-- Tables
----------------------------------------------------------------------------
function Util.copy(t)
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = Util.copy(v)
	end
	return out
end

function Util.merge(base, extra)
	local out = Util.copy(base)
	for k, v in extra do
		out[k] = v
	end
	return out
end

----------------------------------------------------------------------------
-- Instances and tweens
----------------------------------------------------------------------------
function Util.make(class, props, children)
	local inst = Instance.new(class)
	local parent
	if props then
		for k, v in props do
			if k == "Parent" then
				parent = v
			else
				inst[k] = v
			end
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	inst.Parent = parent
	return inst
end

function Util.tween(inst, props, duration, style, dir)
	if not duration or duration <= 0 then
		for k, v in props do
			inst[k] = v
		end
		return nil
	end
	local tween = TweenService:Create(
		inst,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tween:Play()
	return tween
end

function Util.textSize(text, size, font, width)
	return TextService:GetTextSize(text, size, font, Vector2.new(width or 10000, 10000))
end

----------------------------------------------------------------------------
-- Numbers and colors
----------------------------------------------------------------------------
function Util.decimals(step)
	local s = (string.format("%.8f", step):gsub("0+$", ""))
	local frac = s:match("%.(%d*)")
	return frac and #frac or 0
end

function Util.snap(v, step, min)
	if not step or step <= 0 then
		return v
	end
	min = min or 0
	local snapped = math.floor((v - min) / step + 0.5) * step + min
	local m = 10 ^ Util.decimals(step)
	return math.floor(snapped * m + 0.5) / m
end

function Util.fmt(v, decimals)
	return string.format("%." .. tostring(decimals or 0) .. "f", v)
end

function Util.toHex(c)
	return string.format("#%02X%02X%02X", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

function Util.fromHex(s)
	if type(s) ~= "string" then
		return nil
	end
	s = (s:gsub("^#", ""):gsub("%s", ""))
	if #s == 3 then
		s = (s:gsub(".", "%0%0"))
	end
	if not s:match("^%x%x%x%x%x%x$") then
		return nil
	end
	return Color3.fromRGB(tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16))
end

----------------------------------------------------------------------------
-- Pointer helpers
-- input.Position is relative to the area below the GUI inset; a ScreenGui with
-- IgnoreGuiInset = true uses raw screen space, so the inset is added back.
----------------------------------------------------------------------------
function Util.pointer(input, gui)
	local inset = Vector2.zero
	if gui and gui.IgnoreGuiInset then
		inset = GuiService:GetGuiInset()
	end
	return Vector2.new(input.Position.X, input.Position.Y) + inset
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
Util.isPress = isPress

-- Binds a mouse/touch drag. cb = { Began, Moved, Ended, Scroll (ScrollingFrame locked while dragging) }
function Util.bindDrag(janitor, handle, cb)
	local active = nil
	janitor:Connect(handle.InputBegan, function(input)
		if active or not isPress(input) then
			return
		end
		active = input
		if cb.Scroll then
			cb.Scroll.ScrollingEnabled = false
		end
		if cb.Began then
			cb.Began(input)
		end
	end)
	janitor:Connect(UserInputService.InputChanged, function(input)
		if not active then
			return
		end
		local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if (mouse or input == active) and cb.Moved then
			cb.Moved(input)
		end
	end)
	janitor:Connect(UserInputService.InputEnded, function(input)
		if not active then
			return
		end
		local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1
		if mouse or input == active then
			active = nil
			if cb.Scroll then
				cb.Scroll.ScrollingEnabled = true
			end
			if cb.Ended then
				cb.Ended(input)
			end
		end
	end)
end

return Util

--!nonstrict
--!nolint UnknownGlobal
-- Adapter: the ONLY place that touches runtime-specific globals (file API, clipboard, HttpGet, cursor).
-- Everything is optional and feature-detected. Pass overrides through Library.new({ Adapter = {...} }):
--   Parent   Instance | () -> Instance   where the ScreenGui is parented (default: LocalPlayer.PlayerGui)
--   Storage  { read(key)->string?, write(key, text)->boolean, delete(key), list()->{string} }
--   Folder   folder name used by the file-based storage (default "ScriptHubLibrary")
--   SetClipboard (text)->boolean, HttpGet (url)->string, SetCursor (assetId)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Adapter = {}

local function runtimeEnv()
	local ok, env = pcall(function()
		return getgenv()
	end)
	if ok and type(env) == "table" then
		return env
	end
	return _G
end

local function memoryStorage()
	local files = {}
	return {
		Kind = "Memory",
		read = function(key)
			return files[key]
		end,
		write = function(key, text)
			files[key] = text
			return true
		end,
		delete = function(key)
			files[key] = nil
			return true
		end,
		list = function()
			local out = {}
			for k in files do
				out[#out + 1] = k
			end
			table.sort(out)
			return out
		end,
	}
end

function Adapter.new(overrides)
	overrides = overrides or {}
	local env = runtimeEnv()
	local function fn(name)
		local f = env[name]
		return type(f) == "function" and f or nil
	end

	local self = { Capabilities = {} }

	function self.GetParent()
		local p = overrides.Parent
		if type(p) == "function" then
			p = p()
		end
		if typeof(p) == "Instance" then
			return p
		end
		local lp = Players.LocalPlayer
		if lp then
			local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
			if pg then
				return pg
			end
		end
		error("[Library] no GUI parent available. Pass Adapter = { Parent = <Instance> } to Library.new.", 2)
	end

	-- Storage -------------------------------------------------------------
	local storage = overrides.Storage
	if not storage then
		local write, read, isfile = fn("writefile"), fn("readfile"), fn("isfile")
		local mkdir, isdir, listfiles, delfile = fn("makefolder"), fn("isfolder"), fn("listfiles"), fn("delfile")
		if write and read and isfile then
			local folder = overrides.Folder or "ScriptHubLibrary"
			if mkdir and isdir and not isdir(folder) then
				pcall(mkdir, folder)
			end
			local function path(key)
				return folder .. "/" .. key .. ".json"
			end
			storage = {
				Kind = "File",
				read = function(key)
					local ok, text = pcall(function()
						if isfile(path(key)) then
							return read(path(key))
						end
						return nil
					end)
					return ok and text or nil
				end,
				write = function(key, text)
					return (pcall(write, path(key), text))
				end,
				delete = function(key)
					if delfile then
						return (pcall(delfile, path(key)))
					end
					return false
				end,
				list = function()
					local out = {}
					if listfiles then
						local ok, files = pcall(listfiles, folder)
						if ok and type(files) == "table" then
							for _, f in files do
								local name = tostring(f):match("([^/\\]+)%.json$")
								if name then
									out[#out + 1] = name
								end
							end
						end
					end
					table.sort(out)
					return out
				end,
			}
		else
			storage = memoryStorage()
		end
	end
	self.Storage = storage
	self.Capabilities.Storage = storage.Kind or "Custom"

	-- Clipboard -----------------------------------------------------------
	local clip = overrides.SetClipboard or fn("setclipboard") or fn("toclipboard") or fn("set_clipboard")
	self.Capabilities.Clipboard = clip ~= nil
	function self.SetClipboard(text)
		if clip then
			return (pcall(clip, text))
		end
		return false
	end

	-- HTTP ----------------------------------------------------------------
	function self.HttpGet(url)
		if overrides.HttpGet then
			return overrides.HttpGet(url)
		end
		return game:HttpGet(url)
	end

	-- Cursor --------------------------------------------------------------
	function self.SetCursor(icon)
		if overrides.SetCursor then
			return overrides.SetCursor(icon)
		end
		local lp = Players.LocalPlayer
		local mouse = lp and lp:GetMouse()
		if mouse then
			pcall(function()
				mouse.Icon = icon or ""
			end)
		end
	end

	self.IsTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	return self
end

return Adapter

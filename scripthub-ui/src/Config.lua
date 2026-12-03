--!nonstrict
-- Config: persistence kept separate from the UI. Components register a { get, set, default } handle
-- under a flag; this module never touches Instances. Storage is an injected adapter:
--   { read(key) -> string?, write(key, text) -> boolean, delete(key), list() -> {string} }
local Import = ...
local Util = Import("Util")
local HttpService = game:GetService("HttpService")

local Config = {}
Config.__index = Config
Config.FormatVersion = 1

local MAX_DEPTH = 6

local function encode(v, depth)
	depth = depth or 0
	if depth > MAX_DEPTH then
		error("value nested too deeply")
	end
	local t = typeof(v)
	if v == nil then
		return { __t = "Nil" }
	elseif t == "string" or t == "boolean" then
		return v
	elseif t == "number" then
		if v ~= v or v == math.huge or v == -math.huge then
			error("non-finite number")
		end
		return v
	elseif t == "Color3" then
		return { __t = "Color3", r = v.R, g = v.G, b = v.B }
	elseif t == "EnumItem" then
		return { __t = "Enum", e = tostring(v.EnumType), n = v.Name }
	elseif t == "table" then
		local out = {}
		if #v > 0 or next(v) == nil then
			for i, x in v do
				out[i] = encode(x, depth + 1)
			end
		else
			for k, x in v do
				if type(k) ~= "string" then
					error("table keys must be strings")
				end
				out[k] = encode(x, depth + 1)
			end
		end
		return out
	end
	error("unsupported type " .. t)
end

local function decode(v, depth)
	depth = depth or 0
	if depth > MAX_DEPTH then
		error("value nested too deeply")
	end
	if type(v) ~= "table" then
		return v
	end
	local tag = v.__t
	if tag == "Nil" then
		return nil
	elseif tag == "Color3" then
		if type(v.r) ~= "number" or type(v.g) ~= "number" or type(v.b) ~= "number" then
			error("malformed Color3")
		end
		return Color3.new(math.clamp(v.r, 0, 1), math.clamp(v.g, 0, 1), math.clamp(v.b, 0, 1))
	elseif tag == "Enum" then
		local enumType = (Enum :: any)[tostring(v.e)]
		local item = enumType and enumType[tostring(v.n)]
		if not item then
			error("unknown enum item")
		end
		return item
	end
	local out = {}
	for k, x in v do
		out[k] = decode(x, depth + 1)
	end
	return out
end

function Config.new(storage)
	local files = {}
	local memory = storage
		or {
			read = function(k)
				return files[k]
			end,
			write = function(k, s)
				files[k] = s
				return true
			end,
			delete = function(k)
				files[k] = nil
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
	return setmetatable({ Storage = memory, Extras = {}, _flags = {} }, Config)
end

function Config:SetStorage(storage)
	assert(type(storage) == "table" and storage.read and storage.write, "Config:SetStorage needs { read, write, list, delete }")
	self.Storage = storage
end

function Config:Register(flag, handle)
	assert(type(flag) == "string" and type(handle.get) == "function" and type(handle.set) == "function", "bad config handle")
	self._flags[flag] = handle
end

function Config:Unregister(flag)
	self._flags[flag] = nil
end

-- Extras are non-component state, e.g. the theme: { get = () -> table, set = (table), reset = () }
function Config:RegisterExtra(name, handle)
	self.Extras[name] = handle
end

function Config:Validate(data)
	if type(data) ~= "table" then
		return false, "config must be a table"
	end
	if type(data.version) ~= "number" or data.version > Config.FormatVersion then
		return false, "unsupported config version"
	end
	if type(data.flags) ~= "table" then
		return false, "missing flags table"
	end
	for k in data.flags do
		if type(k) ~= "string" or #k > 128 then
			return false, "invalid flag name"
		end
	end
	return true
end

function Config:Serialize()
	local data = { version = Config.FormatVersion, flags = {}, extras = {} }
	for flag, h in self._flags do
		local ok, value = pcall(h.get)
		if ok then
			local ok2, enc = pcall(encode, value)
			if ok2 then
				data.flags[flag] = enc
			else
				warn(("[Library] flag %q is not serializable: %s"):format(flag, tostring(enc)))
			end
		end
	end
	for name, h in self.Extras do
		local ok, value = pcall(h.get)
		if ok then
			data.extras[name] = value
		end
	end
	return data
end

function Config:Apply(data)
	local ok, err = self:Validate(data)
	if not ok then
		return false, err
	end
	local report = { Applied = 0, Skipped = {} }
	if type(data.extras) == "table" then
		for name, value in data.extras do
			local h = self.Extras[name]
			if h then
				pcall(h.set, value)
			end
		end
	end
	for flag, raw in data.flags do
		local h = self._flags[flag]
		if h then
			local okd, value = pcall(decode, raw)
			local oks = okd and pcall(h.set, value)
			if oks then
				report.Applied += 1
			else
				table.insert(report.Skipped, flag)
			end
		end
	end
	return true, report
end

function Config:Reset()
	for _, h in self._flags do
		pcall(h.set, h.default)
	end
	for _, h in self.Extras do
		if h.reset then
			pcall(h.reset)
		end
	end
end

local function validName(name)
	return type(name) == "string" and #name > 0 and #name <= 48 and name:match("^[%w%-_ ]+$") ~= nil
end

function Config:Export()
	return HttpService:JSONEncode(self:Serialize())
end

function Config:Import(text)
	if type(text) ~= "string" or #text == 0 then
		return false, "empty config"
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, text)
	if not ok then
		return false, "invalid JSON"
	end
	return self:Apply(data)
end

function Config:Save(name)
	if not validName(name) then
		return false, "invalid config name (letters, numbers, space, - and _ only)"
	end
	local ok = self.Storage.write(name, self:Export())
	return ok == true or ok == nil, ok == false and "storage write failed" or nil
end

function Config:Load(name)
	if not validName(name) then
		return false, "invalid config name"
	end
	local text = self.Storage.read(name)
	if not text then
		return false, "config not found"
	end
	return self:Import(text)
end

function Config:Delete(name)
	if not validName(name) then
		return false, "invalid config name"
	end
	self.Storage.delete(name)
	return true
end

function Config:List()
	return self.Storage.list()
end

return Config

-- Lune's JSON decoder erases nulls and the distinction between {} and [].
-- Keep those shapes for schema checks. serde validates the original JSON first.
local serde = require("@lune/serde")
local OPC = require("./opc")

return function(raw)
	assert(#raw <= 8 * 1024 * 1024, "file exceeds 8 MiB")
	assert(utf8.len(raw) and raw:sub(1, 3) ~= "\239\187\191", "expected UTF-8 without BOM")
	serde.decode("json", raw)
	local pos = 1
	local function peek()
		pos = raw:find("%S", pos) or (#raw + 1)
		return raw:sub(pos, pos)
	end
	local function value(depth, role)
		assert(depth <= 64, "JSON nesting exceeds 64")
		local ch = peek()
		local start = pos
		pos += 1
		if ch == "{" or ch == "[" then
			assert(depth < 64, "JSON nesting exceeds 64")
			local object = ch == "{"
			local out = setmetatable({}, if object then OPC.object else OPC.array)
			local stop = if object then "}" else "]"
			while peek() ~= stop do
				if object then
					local key = value(depth + 1)
					assert(out[key] == nil, "duplicate object member")
					peek()
					pos += 1 -- colon
					out[key] = value(depth + 1, if role == "document" and key == "cards" then "catalog" else nil)
				else
					table.insert(out, value(depth + 1, if role == "document" or role == "catalog" then "card" else nil))
				end
				if peek() == "," then pos += 1 end
			end
			pos += 1
			if object and (role == "card" or (role == "document" and out.cards == nil)) then assert(pos - start <= 16384, "card exceeds 16 KiB") end
			return out
		elseif ch == '"' then
			while raw:sub(pos, pos) ~= '"' do
				if raw:sub(pos, pos) == "\\" then pos += 1 end
				pos += 1
			end
			pos += 1
		else
			pos = raw:find("[%s,%]%}]", pos) or (#raw + 1)
		end
		local scalar = serde.decode("json", raw:sub(start, pos - 1))
		return if scalar == nil then OPC.null else scalar
	end
	return value(0, "document")
end

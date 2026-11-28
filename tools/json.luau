-- Lune's JSON decoder erases nulls and the distinction between {} and [].
-- Keep those shapes for schema checks. serde validates the original JSON first.
local serde = require("@lune/serde")
local OPC = require("./opc")

return function(raw)
	serde.decode("json", raw)
	local pos = 1
	local function peek()
		pos = raw:find("%S", pos) or (#raw + 1)
		return raw:sub(pos, pos)
	end
	local function value()
		local ch = peek()
		local start = pos
		pos += 1
		if ch == "{" or ch == "[" then
			local object = ch == "{"
			local out = setmetatable({}, if object then OPC.object else OPC.array)
			local stop = if object then "}" else "]"
			while peek() ~= stop do
				if object then
					local key = value()
					peek()
					pos += 1 -- colon
					out[key] = value()
				else
					table.insert(out, value())
				end
				if peek() == "," then pos += 1 end
			end
			pos += 1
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
	return value()
end

-- Preserve nulls and the distinction between {} and [] across Lune and Roblox.
local OPC
local decode
if script then
	OPC = require(script.Parent.OPC)
	local http = game:GetService("HttpService")
	decode = function(raw)
		-- Wrapping also gives JSONDecode an array when the input is a scalar.
		return http:JSONDecode("[" .. raw .. "]")[1]
	end
else
	OPC = require("./opc")
	local serde = require("@lune/serde")
	decode = function(raw)
		return serde.decode("json", raw)
	end
end

return function(raw)
	local pos = 1
	local function peek()
		pos = raw:find("[^ \t\r\n]", pos) or (#raw + 1)
		return raw:sub(pos, pos)
	end
	local function value(depth)
		assert(depth <= 64, "JSON nesting exceeds 64 levels")
		local ch = peek()
		local start = pos
		pos += 1
		if ch == "{" or ch == "[" then
			local object = ch == "{"
			local out = setmetatable({}, if object then OPC.object else OPC.array)
			local stop = if object then "}" else "]"
			if peek() == stop then
				pos += 1
				return out
			end
			while true do
				if object then
					assert(peek() == '"', "expected a quoted object key")
					local key = value(depth + 1)
					assert(peek() == ":", "expected a colon")
					pos += 1 -- colon
					out[key] = value(depth + 1)
				else
					table.insert(out, value(depth + 1))
				end
				local nextChar = peek()
				if nextChar == stop then break end
				assert(nextChar == ",", "expected a comma or closing " .. stop)
				pos += 1
			end
			pos += 1
			return out
		elseif ch == '"' then
			while raw:sub(pos, pos) ~= '"' do
				assert(pos <= #raw, "unterminated string")
				if raw:sub(pos, pos) == "\\" then pos += 1 end
				pos += 1
			end
			pos += 1
		else
			pos = raw:find("[ \t\r\n,%]%}]", pos) or (#raw + 1)
		end
		local token = raw:sub(start, pos - 1)
		assert(#token > 0, "expected a JSON value")
		if ch ~= '"' and token ~= "true" and token ~= "false" and token ~= "null" then
			local mantissa, exponent = token:match("^(.-)[eE]([+-]?%d+)$")
			local number = exponent and mantissa or token
			local integer = number:match("^(-?%d+)%.%d+$") or number:match("^(-?%d+)$")
			assert(integer and not integer:match("^-?0%d"), "invalid JSON value")
		end
		local scalar = decode(token)
		return if scalar == nil then OPC.null else scalar
	end
	local result = value(0)
	assert(peek() == "", "unexpected text after JSON value")
	return result
end

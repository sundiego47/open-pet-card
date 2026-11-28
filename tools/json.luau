-- Strict bounded UTF-8 decoder for Roblox and Lune. Offsets are byte positions.
local OPC = if script then require(script.Parent.opc) else require("./opc")
local escapes = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

return function(raw)
	assert(type(raw) == "string" and #raw <= 8 * 1024 * 1024, "document exceeds 8 MiB")
	assert(utf8.len(raw), "invalid UTF-8")
	local pos = 1
	local function whitespace()
		pos = raw:match("^[ \t\r\n]*()", pos)
	end
	local function take(expected)
		assert(raw:sub(pos, pos) == expected, "expected " .. expected)
		pos += 1
	end
	local function hex4()
		local digits = raw:sub(pos, pos + 3)
		assert(digits:match("^%x%x%x%x$"), "invalid Unicode escape")
		pos += 4
		return tonumber(digits, 16)
	end
	local function stringValue()
		take('"')
		local parts = {}
		while true do
			local special = raw:find('[%z\1-\31"\\]', pos)
			assert(special, "unterminated string")
			table.insert(parts, raw:sub(pos, special - 1))
			pos = special + 1
			local ch = raw:sub(special, special)
			if ch == '"' then return table.concat(parts) end
			assert(ch == "\\", "control character in string")
			local esc = raw:sub(pos, pos)
			pos += 1
			if esc == "u" then
				local cp = hex4()
				if cp >= 0xd800 and cp <= 0xdbff then
					take("\\")
					take("u")
					local low = hex4()
					assert(low >= 0xdc00 and low <= 0xdfff, "invalid surrogate pair")
					cp = 0x10000 + (cp - 0xd800) * 1024 + low - 0xdc00
				end
				assert(cp < 0xd800 or cp > 0xdfff, "unpaired surrogate")
				table.insert(parts, utf8.char(cp))
			else
				assert(escapes[esc], "invalid escape")
				table.insert(parts, escapes[esc])
			end
		end
	end
	local function value(depth, role)
		whitespace()
		local start = pos
		local ch = raw:sub(pos, pos)
		if ch == "{" or ch == "[" then
			assert(depth < 64, "JSON nesting exceeds 64")
			pos += 1
			local object = ch == "{"
			local out = setmetatable({}, if object then OPC.object else OPC.array)
			local stop = if object then "}" else "]"
			whitespace()
			if raw:sub(pos, pos) ~= stop then
				while true do
					if object then
						local key = stringValue()
						assert(out[key] == nil, "duplicate object member")
						whitespace()
						take(":")
						out[key] = value(depth + 1, if role == "document" and key == "cards" then "catalog" else nil)
					else
						table.insert(out, value(depth + 1, if role == "document" or role == "catalog" then "card" else nil))
					end
					whitespace()
					if raw:sub(pos, pos) == stop then break end
					take(",")
					whitespace()
				end
			end
			take(stop)
			if object and (role == "card" or (role == "document" and out.cards == nil)) then
				assert(pos - start <= 16384, "object exceeds 16 KiB")
			end
			return out
		elseif ch == '"' then return stringValue() end
		for literal, result in { ["true"] = true, ["false"] = false, ["null"] = OPC.null } do
			if raw:sub(pos, pos + #literal - 1) == literal then pos += #literal return result end
		end
		local int = raw:match("^-?[1-9][0-9]*", pos) or raw:match("^-?0", pos)
		assert(int, "expected JSON value")
		pos += #int
		local fraction = raw:match("^%.[0-9]+", pos) or ""
		pos += #fraction
		local exponent = raw:match("^[eE][+%-]?[0-9]+", pos) or ""
		pos += #exponent
		local n = tonumber(raw:sub(start, pos - 1))
		assert(n and math.abs(n) < math.huge, "number out of range")
		if n % 1 == 0 then
			assert(math.abs(n) < 2^53, "integer exceeds interoperable precision")
			-- A fractional token can round to an integer (including zero) in binary64.
			local digits = (int:gsub("^-", "") .. fraction:sub(2)):gsub("^0+", "")
			if digits ~= "" then
				local significant = digits:gsub("0+$", "")
				local shift = (tonumber(exponent:sub(2)) or 0) - #fraction:sub(2) + #digits - #significant
				local exact = string.format("%.0f", math.abs(n))
				assert(shift >= 0 and #significant + shift == #exact and exact:sub(1, #significant) == significant
					and not exact:sub(#significant + 1):find("[^0]"), "number rounded to an integer")
			end
		end
		return n
	end
	local data = value(0, "document")
	whitespace()
	assert(pos > #raw, "trailing data")
	return data
end

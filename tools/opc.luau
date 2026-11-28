-- Open Pet Card (OPC) v0.1: the rules, in one place. SPEC.md is the prose; this is what tools/check.luau runs.
-- Plain Luau, no Roblox types: a card is just a JSON-shaped table. Usable from Lune or inside a Roblox game.
local OPC = {}

OPC.array, OPC.object = {}, {}
OPC.null = newproxy()
OPC.VERSION = "0.1"
OPC.API_VERSION = "1.0.0"
OPC.BODIES = { "quad", "upright", "bird", "snake", "lizard", "turtle", "frog", "fish", "crab", "sloth", "other" }
OPC.RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }
OPC.SLOTS = { "head", "face", "neck", "back", "body", "paws" }
OPC.ACQUIRE = { "free", "earned", "event", "softCurrency", "robux" }
OPC.PORTABLE = { "none", "cosmetic" }
OPC.PROOFS = { "none", "badge", "ugc", "token", "wearable" }
-- top-level fields a v0.1 writer may use (extension data belongs under "x")
OPC.FIELDS = { "opc", "id", "name", "title", "species", "body", "rarity", "blurb", "origin", "colors", "dyeSlots", "size",
	"wear", "moves", "habitat", "behaviour", "pack", "model", "acquire", "portable", "proof", "source", "x" }
-- field order when writing a card, so exports diff cleanly
OPC.ORDER = {
	card = OPC.FIELDS,
	colors = { "coat", "accent", "extra" },
	size = { "length", "unit" },
	move = { "id", "kind", "name", "base", "icon", "group", "order", "rarity", "legendary", "show" },
	model = { "rig", "asset" },
	proof = { "kind", "badges", "assetId", "issuer" },
	badge = { "universe", "badge" },
	source = { "creator", "game", "universes" },
}

local function isArray(v: any): boolean
	if type(v) ~= "table" or getmetatable(v) == OPC.object then
		return false
	end
	local n = 0
	for k in v do
		if type(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > #v then
			return false
		end
		n += 1
	end
	return n == #v
end

local function isObject(v)
	if type(v) ~= "table" or getmetatable(v) == OPC.array then return false end
	for k in v do
		if type(k) ~= "string" then return false end
	end
	return true
end
OPC.isArray = isArray
-- This evaluator implements the keywords used by the bundled 2020-12 schema.
-- Each regex is anchored to the entire string. Translate the few ECMA-only forms.
local schema = if script then require(script.Parent.schema) else require("./schema")
local defs = schema["$defs"]
OPC.COMMON = defs.common.enum
local function matches(value, pattern)
	local body = pattern:sub(1, -#"(?![\\s\\S])" - 1) -- strip the final negative lookahead
	if body:find("coat|accent", 1, true) then
		return value == "coat" or value == "accent" or value:match("^extra[1-8]$") ~= nil
	elseif body:find("]*)?", 1, true) then
		return value:match("^https://[A-Za-z0-9.%-]+$") or value:match("^https://[A-Za-z0-9.%-]+/[A-Za-z0-9._~/%-]*$")
	end
	body = body:gsub("(%b[])%{(%d+)%}", function(class, n) return class:rep(tonumber(n)) end)
	local parts, pos = {}, 1
	while pos <= #body do
		local class = body:match("^%b[]", pos)
		if class then table.insert(parts, class) pos += #class
		else
			local ch = body:sub(pos, pos)
			table.insert(parts, if ch == "-" then "%-" else ch)
			pos += 1
		end
	end
	return value:match(table.concat(parts) .. "$") ~= nil
end

local function validate(rule, value, path)
	local function fail(message) return path .. " " .. message end
	if rule == false then return fail("is forbidden") end
	if rule["$ref"] then return validate(defs[rule["$ref"]:match("([^/]+)$")], value, path) end
	local kind = rule.type
	if kind == "object" then
		if not isObject(value) then return fail("must be an object") end
	elseif kind == "array" then
		if not isArray(value) then return fail("must be an array") end
	elseif kind == "integer" then
		if type(value) ~= "number" or value % 1 ~= 0 then return fail("must be an integer") end
	elseif kind and type(value) ~= kind then return fail("must be " .. kind) end
	if rule.const ~= nil and value ~= rule.const then return fail("unexpected value") end
	if rule.enum and not table.find(rule.enum, value) then return fail("unknown value") end
	if rule["not"] and not validate(rule["not"], value, path) then return fail("is reserved") end
	if rule.oneOf then
		local count = 0
		for _, choice in rule.oneOf do
			if not validate(choice, value, path) then count += 1 end
		end
		if count ~= 1 then return fail("does not match a recognized proof shape") end
	end
	if type(value) == "string" then
		local length = utf8.len(value)
		if not length or length < (rule.minLength or 0) or length > (rule.maxLength or math.huge)
			or (rule.pattern and not matches(value, rule.pattern)) then return fail("invalid text") end
	elseif type(value) == "number" then
		if value ~= value or math.abs(value) == math.huge or value < (rule.minimum or -math.huge)
			or value > (rule.maximum or math.huge) or (rule.exclusiveMinimum and value <= rule.exclusiveMinimum) then
			return fail("number outside range")
		end
	end
	if rule.required then
		for _, key in rule.required do
			if value[key] == nil then return fail("requires " .. key) end
		end
	end
	if rule.properties or rule.additionalProperties ~= nil then
		local n = 0
		for key, child in value do
			n += 1
			if rule.propertyNames and validate(rule.propertyNames, key, path) then return fail("invalid member name") end
			local sub = rule.properties and rule.properties[key]
			if sub == nil then sub = rule.additionalProperties end
			if sub ~= nil then
				local err = validate(sub, child, path .. "." .. key)
				if err then return err end
			end
		end
		if rule.maxProperties and n > rule.maxProperties then return fail("too many members") end
	end
	if rule.items then
		if #value < (rule.minItems or 0) or #value > (rule.maxItems or math.huge) then return fail("wrong list length") end
		local seen = {}
		for index, child in value do
			local err = validate(rule.items, child, path .. "[" .. index .. "]")
			if err then return err end
			if rule.uniqueItems and seen[child] then return fail("duplicate item") end
			seen[child] = true
		end
	end
	for _, sub in rule.allOf or {} do
		local err = validate(sub, value, path)
		if err then return err end
	end
	if rule["if"] then
		local branch = if validate(rule["if"], value, path) then rule["else"] else rule["then"]
		if branch then return validate(branch, value, path) end
	end
	return nil
end

local points = {
	follow = {"ground"}, swim = {"ground"}, hover = {"ground"}, backpack = {"back"},
	shoulder = {"shoulderL","shoulderR"}, perch = {"headTop","shoulderL","shoulderR"}, hand = {"handL","handR"}
}
local function dateValid(value)
	local y,m,d,h,min,sec = value:match("^(%d+)%-(%d+)%-(%d+)T(%d+):(%d+):(%d+)Z$")
	y,m,d,h,min,sec = tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(min),tonumber(sec)
	local leap = y%4 == 0 and (y%100 ~= 0 or y%400 == 0)
	local days = {31, if leap then 29 else 28,31,30,31,30,31,31,30,31,30,31}
	return y > 0 and days[m] and d >= 1 and d <= days[m] and h < 24 and min < 60 and sec < 60
end

local function checkShow(show, colors, bad)
	local previous = {}
	for _, frame in show.frames or {} do
		if frame.atMs <= (previous[frame.bone] or -1) or frame.atMs > show.durationMs then bad("frames must advance per bone within show") end
		previous[frame.bone] = frame.atMs
	end
	for _, cue in show.cues do
		if cue.atMs + cue.forMs > show.durationMs then bad("cue exceeds duration") end
		local index = tonumber(cue.color:match("^extra([1-8])$"))
		if not (colors[cue.color] or (index and colors.extra and colors.extra[index])) then bad("missing palette color") end
	end
end

function OPC.check(c)
	local err = validate(schema, c, "card")
	if err then return { err } end
	local errors = {}
	local function bad(msg) table.insert(errors, msg) end
	local origin = c.origin
	if c.id:match("^([^/]+)") ~= c.source.creator then bad("namespace mismatch") end
	if origin.game ~= c.source.game or (c.source.universes and not table.find(c.source.universes, origin.universe)) then bad("origin/source mismatch") end
	if origin.home ~= "https://www.roblox.com/games/" .. string.format("%.0f", origin.place) then bad("home/place mismatch") end
	if not dateValid(origin.createdAt) then bad("invalid UTC date") end
	if origin.parent and origin.parent.id == c.id then bad("self parent") end
	local hosts = {}
	for _, override in origin.overrides or {} do
		if hosts[override.host] then bad("duplicate override host") end
		hosts[override.host] = true
	end
	for _, pair in c.proof.badges or {} do
		if not table.find(c.source.universes or {origin.universe}, pair.universe) then bad("unknown awarding edition") end
	end
	local ids = {}
	for _, move in c.moves or {} do
		if ids[move.id] then bad("duplicate move id") end
		ids[move.id] = true
		if move.show then checkShow(move.show, c.colors, bad) end
	end
	if c.behaviour then
		local carry = c.behaviour.carry
		if not table.find(points[carry.mode], carry.point) then bad("incompatible attachment") end
		for _, reaction in c.behaviour.reactions do checkShow(reaction.show, c.colors, bad) end
	end
	return errors
end

function OPC.checkPackShape(data)
	return validate(defs.packDocument, data, "pack")
end

-- every problem with a whole catalog (the cards, plus ids that collide)
function OPC.checkAll(cards: { any }): { string }
	if not isArray(cards) then return { "catalog must be an array" } end
	local out, ids = {}, {}
	for i, c in cards do
		local label = if type(c) == "table" and type(c.id) == "string" then c.id else `card {i}`
		for _, msg in OPC.check(c) do
			table.insert(out, `{label}: {msg}`)
		end
		if type(c) == "table" and type(c.id) == "string" then
			if ids[c.id] then
				table.insert(out, `{c.id}: id used twice (cards {ids[c.id]} and {i})`)
			end
			ids[c.id] = i
		end
	end
	return out
end

-- Normalize the CLI document forms before applying catalog-wide uniqueness.
function OPC.document(data)
	if isObject(data) and data.cards ~= nil then
		for key in data do
			if key ~= "cards" then return nil, { "catalog envelope only permits cards" } end
		end
		if not isArray(data.cards) then return nil, { "cards must be an array" } end
		data = data.cards
	end
	local cards = if isArray(data) then data else { data }
	return cards, OPC.checkAll(cards)
end

-- Server adapter. Configure trust from a reviewed issuer catalog and Roblox
-- awarding-universe metadata. The lookup closure captures the current player.
function OPC.canVisitBadge(card, trust, hasBadge): boolean
	if #OPC.check(card) > 0 or card.portable ~= "cosmetic" or card.proof.kind ~= "badge" then return false end
	if type(trust) ~= "table" or type(trust.card) ~= "table" or type(hasBadge) ~= "function"
		or type(trust.badges) ~= "table" or OPC.encode(card) ~= OPC.encode(trust.card) then return false end
	for _, pair in card.proof.badges do
		if trust.badges[pair.badge] ~= pair.universe then return false end
	end
	for _, pair in card.proof.badges do
		local ok, owned = pcall(hasBadge, pair.badge)
		if not ok or type(owned) ~= "boolean" then return false end
		if owned then return true end
	end
	return false
end

-- The host observes the currently worn accessory on the server and pins Roblox creator metadata.
function OPC.canWear(card, trust, worn)
	if #OPC.check(card) > 0 or card.portable ~= "cosmetic" or card.proof.kind ~= "wearable"
		or type(trust) ~= "table" or type(trust.card) ~= "table" or OPC.encode(card) ~= OPC.encode(trust.card)
		or type(trust.creators) ~= "table" or type(worn) ~= "table" then return false end
	for _, asset in card.proof.assets do
		local owner = trust.creators[asset]
		if not owner or owner.kind ~= card.origin.creator.kind or owner.id ~= card.origin.creator.id then return false end
	end
	for _, asset in card.proof.assets do
		if worn[asset] == true then return true end
	end
	return false
end

function OPC.playerSubject(player)
	local ok, user = pcall(function() return player.User end)
	if ok then return user end
	return player.UserId
end

---------------------------------------------------------------- JSON with stable key order
local function esc(s: string): string
	s = string.gsub(s, '[%c"\\]', function(ch)
		local map = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
		return map[ch] or string.format("\\u%04x", string.byte(ch))
	end)
	return '"' .. s .. '"'
end

local function num(n: number): string
	if n % 1 == 0 and math.abs(n) < 2 ^ 53 then
		return string.format("%d", n)
	end
	assert(n == n and math.abs(n) < math.huge, "JSON number must be finite")
	local short = tostring(n)
	return if tonumber(short) == n then short else string.format("%.17g", n)
end

-- order: which key list (OPC.ORDER) orders this object's keys; children pick theirs by key name
local CHILD = { x = "x", colors = "colors", size = "size", moves = "move", model = "model", proof = "proof", badges = "badge", source = "source" }
local function encode(v: any, ind: string, order: string?): string
	local t = type(v)
	if t == "string" then
		return esc(v)
	elseif t == "number" then
		return num(v)
	elseif t == "boolean" then
		return tostring(v)
	elseif v == nil or v == OPC.null then
		return "null"
	end
	local inner = ind .. "  "
	if isArray(v) and (getmetatable(v) == OPC.array or (order ~= "x" and order ~= "extension")) then
		if #v == 0 then
			return "[]"
		end
		local simple = true
		for _, x in v do
			if type(x) == "table" then
				simple = false
			end
		end
		local parts = {}
		for _, x in v do
			table.insert(parts, encode(x, inner, order))
		end
		if simple then
			return "[" .. table.concat(parts, ", ") .. "]"
		end
		return "[\n" .. inner .. table.concat(parts, ",\n" .. inner) .. "\n" .. ind .. "]"
	end
	local keys, seen = {}, {}
	for _, k in (order and OPC.ORDER[order]) or {} do
		if v[k] ~= nil then
			table.insert(keys, k)
			seen[k] = true
		end
	end
	local rest = {}
	for k in v do
		if not seen[k] then
			table.insert(rest, tostring(k))
		end
	end
	table.sort(rest)
	for _, k in rest do
		table.insert(keys, k)
	end
	local parts = {}
	for _, k in keys do
		table.insert(parts, esc(k) .. ": " .. encode(v[k], inner, if getmetatable(v) == OPC.object and order == nil then nil elseif order == "x" then "extension" else CHILD[k]))
	end
	if #parts == 0 then
		return "{}"
	end
	return "{\n" .. inner .. table.concat(parts, ",\n" .. inner) .. "\n" .. ind .. "}"
end

function OPC.encode(v: any, order: string?): string
	return encode(v, "", order)
end

return OPC

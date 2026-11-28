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
OPC.PROOFS = { "none", "badge", "ugc", "token" }
-- top-level fields a v0.1 writer may use (extension data belongs under "x")
OPC.FIELDS = { "opc", "id", "name", "title", "species", "body", "rarity", "blurb", "origin", "colors", "dyeSlots", "size",
	"wear", "moves", "persona", "model", "acquire", "portable", "proof", "source", "x" }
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

local ID = "^[a-z0-9][a-z0-9%-]*/[a-z0-9][a-z0-9%-]*$"
local HEX = "^#%x%x%x%x%x%x$"

local function platformId(v)
	return type(v) == "number" and v >= 1 and v <= 9007199254740991 and v % 1 == 0
end

local function has(list: { string }, v: any): boolean
	return type(v) == "string" and table.find(list, v) ~= nil
end

local function str(v: any, max: number): boolean
	return type(v) == "string" and (utf8.len(v) or 0) > 0 and utf8.len(v) <= max
end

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
local proofFields = { none = { "kind" }, badge = { "kind", "badges" }, ugc = { "kind", "assetId" }, token = { "kind", "issuer" } }

OPC.COMMON = { "sit", "beg", "lie", "rollover", "spin", "flip", "playbow", "jump", "speak", "wave", "dance", "sleep" }
local cueKinds = { "glow", "aura", "trail", "burst", "sparkle", "ribbon", "prop", "light" }
local events = { "greet", "nap", "stargaze", "afterMove" }

local function integer(v, low, high)
	return type(v) == "number" and v % 1 == 0 and v >= low and v <= high
end

local function checkShow(show, colors, bad, keys)
	if not isObject(show) then bad("show must be an object") return end
	keys(show, { "durationMs", "scope", "sound", "cues" }, "show")
	if not integer(show.durationMs, 1, 8000) then bad("durationMs outside 1..8000") return end
	if show.scope ~= nil and not has({ "self", "area", "world" }, show.scope) then bad("invalid scope") end
	if show.sound ~= nil and not platformId(show.sound) then bad("invalid sound id") end
	if not isArray(show.cues) or #show.cues > 8 then bad("expected at most eight cues") return end
	for _, cue in show.cues do
		if not isObject(cue) then bad("cue must be an object") continue end
		keys(cue, { "kind", "color", "atMs", "forMs" }, "cue")
		if not has(cueKinds, cue.kind) then bad("unknown cue kind") end
		if not integer(cue.atMs, 0, 7999) or not integer(cue.forMs, 1, 8000)
			or cue.atMs + cue.forMs > show.durationMs then bad("cue outside timeline") end
		local palette = if isObject(colors) then colors else {}
		local key = cue.color
		local index = if type(key) == "string" then tonumber(key:match("^extra([1-8])$")) else nil
		if not (((key == "coat" or key == "accent") and palette[key])
			or (index and isArray(palette.extra) and palette.extra[index])) then bad("cue needs a defined palette color") end
	end
end

-- every problem with one card, as plain sentences ({} = valid)
function OPC.check(c: any): { string }
	local e = {}
	local function bad(msg: string)
		table.insert(e, msg)
	end
	local function keys(obj, allowed, path)
		if type(obj) == "table" then
			for k in obj do
				if not table.find(allowed, k) then bad(`unknown field {path}.{tostring(k)}`) end
			end
		end
	end
	if not isObject(c) then
		return { "a card must be an object" }
	end
	if c.opc ~= OPC.VERSION then
		bad(`opc must be "{OPC.VERSION}" (got {tostring(c.opc)})`)
	end
	if type(c.id) ~= "string" or not string.match(c.id, ID) or #c.id > 80 then
		bad(`id must be "creator/pet" in lowercase letters, digits and dashes (got {tostring(c.id)})`)
	end
	if not str(c.name, 40) then
		bad("name is required (1-40 characters)")
	end
	if c.title ~= nil and not str(c.title, 80) then
		bad("title must be 1-80 characters")
	end
	if not str(c.species, 40) then
		bad("species is required (1-40 characters)")
	end
	if not has(OPC.BODIES, c.body) then
		bad(`body must be one of {table.concat(OPC.BODIES, ", ")}`)
	end
	if c.rarity ~= nil and not has(OPC.RARITIES, c.rarity) then
		bad(`rarity must be one of {table.concat(OPC.RARITIES, ", ")}`)
	end
	if c.blurb ~= nil and (type(c.blurb) ~= "string" or (utf8.len(c.blurb) or math.huge) > 300) then
		bad("blurb must be text up to 300 characters")
	end
	if c.origin ~= nil and not str(c.origin, 60) then
		bad("origin must be 1-60 characters")
	end
	for _, field in { "colors", "size", "model", "source" } do
		keys(c[field], OPC.ORDER[field], field)
	end
	-- colors
	if type(c.colors) ~= "table" or type(c.colors.coat) ~= "string" or not string.match(c.colors.coat, HEX) then
		bad('colors.coat is required, as "#rrggbb"')
	elseif c.colors.accent ~= nil and (type(c.colors.accent) ~= "string" or not string.match(c.colors.accent, HEX)) then
		bad('colors.accent must be "#rrggbb"')
	elseif c.colors.extra ~= nil then
		if not isArray(c.colors.extra) or #c.colors.extra > 8 then
			bad("colors.extra must be a list of up to 8 colors")
		else
			for _, h in c.colors.extra do
				if type(h) ~= "string" or not string.match(h, HEX) then
					bad('colors.extra entries must be "#rrggbb"')
					break
				end
			end
		end
	end
	if c.dyeSlots ~= nil then
		if not isArray(c.dyeSlots) then
			bad("dyeSlots must be a list")
		else
			local seen = {}
			for _, d in c.dyeSlots do
				if seen[d] then bad("duplicate dye slot") end
				seen[d] = true
				if d ~= "coat" and d ~= "accent" then
					bad('dyeSlots may only name "coat" or "accent"')
					break
				end
			end
		end
	end
	if c.size ~= nil then
		if type(c.size) ~= "table" or type(c.size.length) ~= "number" or not (c.size.length > 0 and c.size.length <= 100) then
			bad("size.length must be a number of studs above 0 and at most 100")
		elseif c.size.unit ~= nil and c.size.unit ~= "studs" then
			bad('size.unit must be "studs"')
		end
	end
	-- wear: a set of slots, no repeats
	if not isArray(c.wear) then
		bad("wear is required: a list of slots (empty if it wears nothing)")
	else
		local seen = {}
		for _, s in c.wear do
			if not has(OPC.SLOTS, s) then
				bad(`wear slot "{tostring(s)}" isn't one of {table.concat(OPC.SLOTS, ", ")}`)
			elseif seen[s] then
				bad(`wear slot "{s}" is listed twice`)
			end
			seen[s] = true
		end
	end
	-- Signature IDs are scoped to a card. Common IDs have shared meanings.
	if c.moves ~= nil then
		if not isArray(c.moves) or #c.moves > 16 then
			bad("moves must be a list of up to 16")
		else
			local seen = {}
			for _, m in c.moves do
				if not isObject(m) then bad("move must be an object") continue end
				keys(m, OPC.ORDER.move, "move")
				if not str(m.id, 64) or not m.id:match("^[a-z0-9_%-]+$") or seen[m.id] then bad("invalid or repeated move id")
				else seen[m.id] = true end
				if not str(m.name, 40) then bad("invalid move name") end
				if m.kind == "signature" then
					if has(OPC.COMMON, m.id) or not has(OPC.COMMON, m.base) then bad("signature needs its own id and common base") end
				elseif m.kind ~= "common" or not has(OPC.COMMON, m.id) or m.base ~= nil then bad("invalid common move") end
				if m.group ~= nil and not str(m.group, 24) then bad("invalid move group") end
				if m.order ~= nil and not integer(m.order, 0, 255) then bad("invalid move order") end
				if m.icon ~= nil and (type(m.icon) ~= "string" or (utf8.len(m.icon) or math.huge) > 16) then bad("invalid icon") end
				if m.legendary ~= nil and type(m.legendary) ~= "boolean" then bad("invalid legendary flag") end
				if m.rarity ~= nil and not has(OPC.RARITIES, m.rarity) then bad("invalid move rarity") end
				if m.show ~= nil then checkShow(m.show, c.colors, bad, keys) end
			end
		end
	end
	if c.persona ~= nil then
		if isObject(c.persona) then
			keys(c.persona, events, "persona")
			for _, show in c.persona do checkShow(show, c.colors, bad, keys) end
		else bad("persona must be an object") end
	end
	if c.model ~= nil then
		if type(c.model) ~= "table" or type(c.model.rig) ~= "string" or not string.match(c.model.rig, "^opc%-[a-z]+%-%d+$") then
			bad('model.rig must name a rig template like "opc-quad-0"')
		elseif c.model.asset ~= nil and (not platformId(c.model.asset)) then
			bad("model.asset must be a Roblox asset id (a whole number)")
		end
	end
	-- how you get it, whether it may leave its game, and how another game checks you own it
	if not has(OPC.ACQUIRE, c.acquire) then
		bad(`acquire must be one of {table.concat(OPC.ACQUIRE, ", ")}`)
	end
	if not has(OPC.PORTABLE, c.portable) then
		bad(`portable must be one of {table.concat(OPC.PORTABLE, ", ")}`)
	end
	-- OPC portability policy: anything bought, directly or with a currency
	-- that Robux can buy, never leaves its own game
	if (c.acquire == "robux" or c.acquire == "softCurrency") and c.portable ~= "none" then
		bad(`a pet bought with {c.acquire} must be portable "none": paid pets never move between games`)
	end
	local p = c.proof
	if type(p) ~= "table" or not has(OPC.PROOFS, p.kind) then
		bad(`proof.kind must be one of {table.concat(OPC.PROOFS, ", ")}`)
	else
		keys(p, proofFields[p.kind], "proof")
		if p.kind == "badge" then
			if not isArray(p.badges) or #p.badges == 0 or #p.badges > 8 then
				bad("a badge proof needs 1–8 { universe, badge } entries")
			else
				for i, b in p.badges do
					keys(b, OPC.ORDER.badge, `proof.badges[{i}]`)
					if type(b) ~= "table" or not platformId(b.badge) or not platformId(b.universe) then
						bad(`proof.badges[{i}] needs exact positive universe and badge ids`)
					elseif type(c.source) ~= "table" or not isArray(c.source.universes) or not table.find(c.source.universes, b.universe) then
						bad("badge awarding universe must appear in source.universes")
					end
				end
			end
		elseif p.kind == "ugc" then
			if not platformId(p.assetId) then
				bad("a ugc proof needs assetId (a whole number)")
			end
		elseif p.kind == "token" then
			if not str(p.issuer, 256) or not (p.issuer:match("^https://[A-Za-z0-9.%-]+$") or p.issuer:match("^https://[A-Za-z0-9.%-]+/[A-Za-z0-9._~/%-]*$")) then
				bad("a token proof needs issuer (an https:// address)")
			end
		end
		-- a pet that may travel has to be checkable from another game, unless everyone starts with it
		if c.portable == "cosmetic" and p.kind == "none" and c.acquire ~= "free" then
			bad('a portable pet needs a proof (badge, ugc or token) unless every player gets it free')
		end
	end
	local s = c.source
	if type(s) ~= "table" or not str(s.creator, 40) or not s.creator:match("^[a-z0-9][a-z0-9%-]*$") or not str(s.game, 80) then
		bad("source needs creator and game")
	elseif type(c.id) == "string" and string.match(c.id, "^([^/]+)/") ~= s.creator then
		bad(`the id's prefix must match source.creator ("{s.creator}")`)
	elseif s.universes ~= nil and (not isArray(s.universes) or #s.universes > 8) then
		bad("source.universes must be a list of universe ids")
	end
	if type(s) == "table" and isArray(s.universes) then
		local seen = {}
		for _, id in s.universes do
			if seen[id] then bad("duplicate source universe") end
			seen[id] = true
			if not platformId(id) then bad("invalid source universe id") end
		end
	end
	if isObject(c.x) then
		for namespace, v in c.x do
			if #namespace > 40 or not namespace:match("^[a-z0-9][a-z0-9%-]*$") then bad("invalid extension namespace") end
			if not isObject(v) then bad("x entries must be objects") end
		end
	elseif c.x ~= nil then
		bad('x must be an object keyed by creator, e.g. { "pennyfriends": { ... } }')
	end
	for k in c do
		if type(k) ~= "string" or not table.find(OPC.FIELDS, k) then
			bad(`unknown field "{tostring(k)}": put your own data under x.<creator>`)
		end
	end
	return e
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
	if type(trust) ~= "table" or trust.id ~= card.id or trust.acquire ~= card.acquire
		or type(trust.badges) ~= "table" or type(hasBadge) ~= "function" then return false end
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

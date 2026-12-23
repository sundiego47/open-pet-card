-- Open Pet Card (OPC) v0.3: the rules, in one place. SPEC.md is the prose; this is what tools/check.luau runs.
-- Plain Luau, no Roblox types: a card is just a JSON-shaped table. Usable from Lune or inside a Roblox game.
local OPC = {}

OPC.array, OPC.object = {}, {}
OPC.null = newproxy()
OPC.VERSION = "0.3" -- what we write
OPC.VERSIONS = { "0.1", "0.2", "0.3" } -- what we read: 0.2 added a rig, 0.3 more rigs and which bones may be missing, so older cards are still good
OPC.BODIES = { "quad", "upright", "bird", "snake", "lizard", "turtle", "frog", "fish", "crab", "sloth", "other" }
OPC.RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }
OPC.SLOTS = { "head", "face", "neck", "back", "body", "paws" }
OPC.ACQUIRE = { "free", "earned", "event", "softCurrency", "robux" }
OPC.PORTABLE = { "none", "cosmetic" }
OPC.PROOFS = { "none", "badge", "ugc", "token" }
-- top-level fields a writer may use (readers ignore anything else; writers put their own data under "x")
OPC.FIELDS = { "opc", "id", "name", "title", "species", "body", "rarity", "blurb", "origin", "colors", "dyeSlots", "size",
	"wear", "moves", "model", "acquire", "portable", "proof", "source", "x" }
-- field order when writing a card, so exports diff cleanly
OPC.ORDER = {
	card = OPC.FIELDS,
	colors = { "coat", "accent", "extra" },
	size = { "length", "unit" },
	move = { "id", "name", "icon", "legendary" },
	model = { "rig", "asset" },
	proof = { "kind", "badges", "assetId", "issuer" },
	badge = { "universe", "badge" },
	source = { "creator", "game", "universes" },
}

local ID = "^[a-z0-9][a-z0-9%-]*/[a-z0-9][a-z0-9%-]*$"
local HEX = "^#%x%x%x%x%x%x$"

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
		if type(k) ~= "number" then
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
	if not has(OPC.VERSIONS, c.opc) then
		bad(`opc must be "{table.concat(OPC.VERSIONS, '" or "')}" (got {tostring(c.opc)})`)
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
		if type(c.size) ~= "table" or type(c.size.length) ~= "number" or c.size.length <= 0 or c.size.length > 100 then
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
	-- moves: names only, never code
	if c.moves ~= nil then
		if not isArray(c.moves) or #c.moves > 16 then
			bad("moves must be a list of up to 16")
		else
			local seen = {}
			for i, m in c.moves do
				keys(m, OPC.ORDER.move, `moves[{i}]`)
				if type(m) == "table" and m.icon ~= nil and type(m.icon) ~= "string" then bad("move icon must be text") end
				if type(m) ~= "table" or type(m.id) ~= "string" or not string.match(m.id, "^[a-z0-9_%-]+$") or not str(m.name, 40) then
					bad(`moves[{i}] needs an id (lowercase, digits, _ or -) and a name`)
				elseif seen[m.id] then
					bad(`move "{m.id}" is listed twice`)
				else
					seen[m.id] = true
					if m.legendary ~= nil and type(m.legendary) ~= "boolean" then
						bad(`moves[{i}].legendary must be true or false`)
					end
				end
			end
		end
	end
	if c.model ~= nil then
		if type(c.model) ~= "table" or type(c.model.rig) ~= "string" or not string.match(c.model.rig, "^opc%-[a-z]+%-%d+$") then
			bad('model.rig must name a rig template like "opc-quad-0"')
		elseif c.model.asset ~= nil and (type(c.model.asset) ~= "number" or c.model.asset <= 0 or c.model.asset % 1 ~= 0) then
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
	-- the rule that keeps everyone inside Roblox's paid-item policy: anything bought, directly or with a currency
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
			if not isArray(p.badges) or #p.badges == 0 then
				bad("a badge proof needs at least one { universe, badge }")
			else
				for i, b in p.badges do
					keys(b, OPC.ORDER.badge, `proof.badges[{i}]`)
					if type(b) ~= "table" or type(b.badge) ~= "number" or b.badge <= 0 or b.badge % 1 ~= 0
						or type(b.universe) ~= "number" or b.universe <= 0 or b.universe % 1 ~= 0 then
						bad(`proof.badges[{i}] needs whole-number universe and badge ids`)
					end
				end
			end
		elseif p.kind == "ugc" then
			if type(p.assetId) ~= "number" or p.assetId <= 0 or p.assetId % 1 ~= 0 then
				bad("a ugc proof needs assetId (a whole number)")
			end
		elseif p.kind == "token" then
			if type(p.issuer) ~= "string" or not string.match(p.issuer, "^https://") then
				bad("a token proof needs issuer (an https:// address)")
			end
		end
		-- a pet that may travel has to be checkable from another game, unless everyone starts with it
		if c.portable == "cosmetic" and p.kind == "none" and c.acquire ~= "free" then
			bad('a portable pet needs a proof (badge, ugc or token) unless every player gets it free')
		end
	end
	local s = c.source
	if type(s) ~= "table" or not str(s.creator, 40) or not str(s.game, 80) then
		bad("source needs creator and game")
	elseif type(c.id) == "string" and string.match(c.id, "^([^/]+)/") ~= s.creator then
		bad(`the id's prefix must match source.creator ("{s.creator}")`)
	elseif s.universes ~= nil and not isArray(s.universes) then
		bad("source.universes must be a list of universe ids")
	end
	if type(s) == "table" and isArray(s.universes) then
		for _, id in s.universes do
			if type(id) ~= "number" or id <= 0 or id % 1 ~= 0 then bad("invalid source universe id") end
		end
	end
	if isObject(c.x) then
		for _, v in c.x do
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

---------------------------------------------------------------- the rigs (SPEC.md §6)
-- What bones a body on each rig has. needs: always there. may: there when the animal has the part (Roblox drops a bone
-- that no point of the mesh hangs on: a guinea pig arrives without ears or tail). bone -> its parent, or a list when it
-- can hang on either ("" = the top). "Tail#" and "Seg#" count up: each hangs on the one before.
local LEGS = { LegFL = "Body", LegFR = "Body", LegBL = "Body", LegBR = "Body" }
local TAILS = { Tail = "Body", ["Tail#"] = "Tail" }
local EYES = { EyeL = "Head", EyeR = "Head", Chin = "Head" }
local LIDS = { LidUpL = "Head", LidUpR = "Head", LidLoL = "Head", LidLoR = "Head" }
local TONGUE = { Tongue1 = "Chin", Tongue2 = "Tongue1", Tongue3 = "Tongue2" }
local TRIM = { BrowL = "Head", BrowR = "Head", LipL = "Head", LipR = "Head", Nose = "Head" }
local NECKED = { Body = "", Neck = "Body", Head = "Neck" }
local PLAIN = { Body = "", Head = "Body" }
local LONG = { Root = "", Hips = "Root", Spine = "Hips", Chest = "Spine", Neck = "Chest", Head = "Neck",
	ForeUpL = "Chest", ForeLoL = "ForeUpL", ForePawL = "ForeLoL", ForeUpR = "Chest", ForeLoR = "ForeUpR", ForePawR = "ForeLoR",
	HindUpL = "Hips", HindLoL = "HindUpL", HindPawL = "HindLoL", HindUpR = "Hips", HindLoR = "HindUpR", HindPawR = "HindLoR" }
local LONG_MAY = { Jaw = "Head", EarL = "Head", EarR = "Head", Tail1 = "Hips", ["Tail#"] = "Tail1" }
local function join(...: any): { [string]: any }
	local out = {}
	for _, t in { ... } do
		for k, v in t do
			out[k] = v
		end
	end
	return out
end
local function pairsOf(list: { [string]: string }): { [string]: string } -- "Fin" -> FinL, FinR
	local out = {}
	for k, v in list do
		out[k .. "L"], out[k .. "R"] = v, v
	end
	return out
end
local SEA_ARMS = {}
for _, side in { "L", "R" } do
	for i = 1, 4 do
		SEA_ARMS[`Arm{side}{i}`], SEA_ARMS[`Tip{side}{i}`] = "Body", `Arm{side}{i}`
	end
	for i = 1, 3 do
		SEA_ARMS[`Gill{side}{i}`] = "Head"
	end
end
OPC.RIGS = {
	["opc-quad-0"] = { needs = LONG, may = LONG_MAY },
	["opc-quad-1"] = { needs = join(LONG, EYES, LIDS, TONGUE, { Chin = { "Jaw", "Head" } }), may = join(LONG_MAY, TRIM) },
	["opc-quad-2"] = { needs = join(NECKED, LEGS, EYES, LIDS, TONGUE), may = join(TAILS, TRIM, { Ear_L = "Head", Ear_R = "Head" }) },
	["opc-sloth-1"] = { needs = join(PLAIN, LEGS, EYES, LIDS, TONGUE), may = TRIM },
	["opc-bird-1"] = { needs = join({ Body = "", Head = { "Body", "Neck3" } }, { LegBL = "Body", LegBR = "Body" }, EYES, LIDS, TONGUE), may = join(TRIM, { WingL = "Body", WingR = "Body", Tail = "Body" },
		{ AnkleL = "LegBL", AnkleR = "LegBR", ToeL = "AnkleL", ToeR = "AnkleR", Neck = "Body", Neck2 = "Neck", Neck3 = "Neck2" }) }, -- (a wader: legs that fold, a long neck that bends)
	["opc-lizard-1"] = { needs = join(NECKED, LEGS, EYES, TONGUE, { LidUpL = { "Head", "EyeL" }, LidUpR = { "Head", "EyeR" }, LidLoL = { "Head", "EyeL" }, LidLoR = { "Head", "EyeR" } }),
		may = join(TAILS, { Throat = "Chin" }) },
	["opc-turtle-1"] = { needs = join(NECKED, LEGS, EYES, LIDS, TONGUE), may = join(TAILS, { Throat = "Chin" }) },
	["opc-frog-1"] = { needs = join(PLAIN, LEGS, EYES, LIDS, TONGUE), may = { KneeL = "LegBL", KneeR = "LegBR", AnkleL = "KneeL", AnkleR = "KneeR", Throat = "Chin" } },
	["opc-snake-1"] = { needs = join(EYES, TONGUE, { Body = "", Seg1 = "Body", ["Seg#"] = "Seg1", Head = "Seg1" }), may = {} },
	["opc-fish-1"] = { needs = join(PLAIN, EYES), may = join(LIDS, { LipL = "Head", LipR = "Head", Nose = "Head", Tail = "Body", Dorsal = "Body", Mantle = "Body",
		FinL = { "Body", "PuffL" }, FinR = { "Body", "PuffR" }, PuffT = "Body", PuffB = "Body", SpikeT = "PuffT", SpikeB = "PuffB", SpikeL = "PuffL", SpikeR = "PuffR",
		PadFL = "Body", PadFR = "Body", PadBL = "Body", PadBR = "Body" }, pairsOf({ Gill = "Head", Puff = "Body" }), SEA_ARMS) },
	["opc-crab-1"] = { needs = join(PLAIN, pairsOf({ Claw = "Body", LegF = "Body", Stalk = "Head" }), { EyeL = "StalkL", EyeR = "StalkR", Chin = "Head" }),
		may = join(pairsOf({ Feel = "Head", Ant = "Head", Moth = "Head" }), { PincerL = "ClawL", PincerR = "ClawR" }) },
} :: { [string]: { needs: { [string]: any }, may: { [string]: any } } }

-- every way a body's bones (name -> parent's name, "" at the top) differ from a rig's ({} = it's on that rig)
function OPC.checkBones(rig: string, bones: { [string]: string }): { string }
	local R, e = OPC.RIGS[rig], {}
	if not R then
		return { `no rig called {rig}` }
	end
	for name in R.needs do
		if not string.find(name, "#", 1, true) and not bones[name] then
			table.insert(e, `{rig} needs a bone called {name}`)
		end
	end
	for name, parent in bones do
		local want = R.needs[name] or R.may[name]
		local stem, n = string.match(name, "^(%a+)(%d+)$")
		if not want and stem and (R.needs[stem .. "#"] or R.may[stem .. "#"]) then
			local first = R.needs[stem .. "#"] or R.may[stem .. "#"]
			want = if tonumber(n) == 2 then first else `{stem}{(tonumber(n) :: number) - 1}`
		end
		if not want then
			table.insert(e, `{rig} has no bone called {name}`)
		elseif parent ~= want and not (type(want) == "table" and table.find(want, parent)) then
			table.insert(e, `{name} hangs on {if parent == "" then "nothing" else parent}, {rig} says {if type(want) == "table" then table.concat(want, " or ") else want}`)
		end
	end
	table.sort(e)
	return e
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
	return (string.gsub(string.format("%.4f", n), "%.?0+$", ""))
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
	elseif v == nil then
		return "null"
	end
	local inner = ind .. "  "
	if isArray(v) and order ~= "x" and order ~= "extension" then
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
		table.insert(parts, esc(k) .. ": " .. encode(v[k], inner, if order == "x" then "extension" else CHILD[k]))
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

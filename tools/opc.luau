-- Open Pet Card (OPC) v0.1: the rules, in one place. SPEC.md is the prose; this is what tools/check.luau runs.
-- Plain Luau, no Roblox types: a card is just a JSON-shaped table. Usable from Lune or inside a Roblox game.
local OPC = {}

OPC.array, OPC.object = {}, {}
OPC.null = newproxy()
OPC.VERSION = "0.1"
OPC.API_VERSION = "1.1.0"
OPC.BODIES = { "quad", "upright", "bird", "snake", "lizard", "turtle", "frog", "fish", "crab", "sloth", "other" }
OPC.RARITIES = { "common", "uncommon", "rare", "epic", "legendary" }
OPC.SLOTS = { "head", "face", "neck", "back", "body", "paws", "saddle", "feet", "hands", "wings", "tail", "horns", "pouch" }
OPC.LEGACY_SLOTS = { "head", "face", "neck", "back", "body", "paws" }
OPC.ACQUIRE = { "free", "earned", "event", "softCurrency", "robux" }
OPC.PORTABLE = { "none", "cosmetic" }
OPC.PROOFS = { "none", "badge", "ugc", "token", "wearable" }
-- top-level fields a v0.1 writer may use (extension data belongs under "x")
OPC.FIELDS = { "opc", "id", "name", "title", "species", "body", "rarity", "blurb", "origin", "colors", "dyeSlots", "size",
	"wear", "moves", "habitat", "behaviour", "pack", "model", "anatomy", "treats", "voice", "acquire", "portable", "proof",
	"source", "x" }
-- field order when writing a card, so exports diff cleanly
OPC.ORDER = {
	card = OPC.FIELDS,
	colors = { "coat", "accent", "extra" },
	size = { "length", "unit" },
	move = { "id", "kind", "name", "base", "icon", "group", "order", "rarity", "legendary", "show" },
	model = { "rig", "addons", "asset" },
	anatomy = { "plan", "mouth", "head", "tail", "feet", "wings", "covering", "extras", "custom" },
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
	if rule.anyOf then
		local matched = false
		for _, choice in rule.anyOf do
			if not validate(choice, value, path) then matched = true break end
		end
		if not matched then return fail("matches no allowed form") end
	end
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
	follow = {"ground"}, swim = {"ground"}, hover = {"ground"}, backpack = {"back"}, bowl = {"ground","back","handL","handR"},
	shoulder = {"shoulderL","shoulderR"}, perch = {"headTop","shoulderL","shoulderR"}, hand = {"handL","handR"}
}
local function dateValid(value)
	local y,m,d,h,min,sec = value:match("^(%d+)%-(%d+)%-(%d+)T(%d+):(%d+):(%d+)Z$")
	y,m,d,h,min,sec = tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(min),tonumber(sec)
	local leap = y%4 == 0 and (y%100 ~= 0 or y%400 == 0)
	local days = {31, if leap then 29 else 28,31,30,31,30,31,31,30,31,30,31}
	return y > 0 and days[m] and d >= 1 and d <= days[m] and h < 24 and min < 60 and sec < 60
end

---------------------------------------------------------------- anatomy defaults (spec §5.4)
-- Every anatomy member is optional. A missing member takes the default derived from body, so a minimal card stays tiny.
local MOUTH = {
	snout = { kind = "snout", length = "medium", tongue = "normal", teeth = "small", whiskers = false, wattle = false, jowls = false },
	muzzle = { kind = "muzzle", length = "short", tongue = "normal", teeth = "small", whiskers = true, wattle = false, jowls = false },
	beak = { kind = "beak", beak = "short", tongue = "none", teeth = "none", whiskers = false, wattle = false, jowls = false },
	bill = { kind = "bill", beak = "wide", tongue = "none", teeth = "none", whiskers = false, wattle = false, jowls = false },
	trunk = { kind = "trunk", length = "long", tongue = "normal", teeth = "small", whiskers = false, wattle = false, jowls = false },
	mandibles = { kind = "mandibles", tongue = "none", teeth = "none", whiskers = false, wattle = false, jowls = false },
	mouth = { kind = "mouth", tongue = "none", teeth = "none", whiskers = false, wattle = false, jowls = false },
}
-- tail kind -> default bone count and length (neutral body lengths)
local TAIL = {
	none = { 0, 0 }, stub = { 1, 0.1 }, small = { 2, 0.25 }, medium = { 2, 0.45 }, long = { 4, 0.8 }, fluffy = { 2, 0.6 },
	curled = { 3, 0.35 }, prehensile = { 6, 1 }, fan = { 2, 0.5 }, flat = { 2, 0.4 }, club = { 3, 0.8 }, rattle = { 4, 0.8 },
	plume = { 3, 0.8 }, thick = { 4, 0.8 }, fin = { 2, 0.3 },
}
local WINGS = {
	none = "none", feathered = "fly", membrane = "fly", insect = "fly", flipper = "none", tiny = "none",
}
local PLAN_FEET = { quad = { "paws", "paws" }, biped = { "paws", "paws" }, none = { "none", "none" } }
local HEAD = { ears = "pointy", horns = "none", antlers = "none", crest = "none", comb = false, mane = "none", frill = false,
	antennae = "none", nose = "wet" }
-- body -> { plan, mouth kind, mouth overrides, head overrides, tail kind, fore, hind, wings, covering, length, extras }
local BODY = {
	quad = { "quad", "snout", {}, {}, "medium", "paws", "paws", "none", "fur", "short", {} },
	upright = { "biped", "snout", { length = "short" }, { ears = "rounded" }, "medium", "paws", "paws", "none", "fur", "short", {} },
	bird = { "biped", "beak", {}, { ears = "none", nose = "nares" }, "fan", "none", "talons", "feathered", "feathers", nil, {} },
	snake = { "none", "snout", { length = "short", tongue = "forked" }, { ears = "none", nose = "slit" }, "long", "none", "none", "none", "scales", nil, {} },
	lizard = { "quad", "snout", { tongue = "forked" }, { ears = "none", nose = "slit" }, "long", "claws", "claws", "none", "scales", nil, {} },
	turtle = { "quad", "beak", {}, { ears = "none", nose = "slit" }, "stub", "claws", "claws", "none", "shell", nil, { "shell" } },
	frog = { "quad", "mouth", { tongue = "long" }, { ears = "none", nose = "slit", eyes = { size = "big" } }, "none", "webbed", "webbed", "none", "skin", nil, {} },
	fish = { "none", "mouth", {}, { ears = "none", nose = "none" }, "fin", "none", "none", "none", "scales", nil, {} },
	crab = { "quad", "mandibles", {}, { ears = "none", nose = "none", eyes = { stalks = true } }, "none", "claws", "claws", "none", "shell", nil, { "shell" } },
	sloth = { "biped", "snout", { length = "flat" }, { ears = "tiny" }, "stub", "claws", "claws", "none", "fur", "long", {} },
}
BODY.other = BODY.quad

local function overlay(base, top)
	local out = table.clone(base)
	for k, v in top or {} do out[k] = v end
	return out
end

-- Resolved anatomy: every member filled. Pure function of body and the card's anatomy object.
function OPC.anatomy(card)
	local b = BODY[card.body] or BODY.quad
	local a = card.anatomy or {}
	local plan = a.plan or b[1]
	local mouthIn = a.mouth or {}
	local mouth = if mouthIn.kind and mouthIn.kind ~= b[2] then MOUTH[mouthIn.kind] else overlay(MOUTH[b[2]], b[3])
	mouth = overlay(mouth, mouthIn)
	local head = overlay(overlay(HEAD, b[4]), a.head)
	head.eyes = overlay(overlay({ count = 2, size = "normal", stalks = false }, b[4].eyes), (a.head or {}).eyes)
	local tailIn = a.tail or {}
	local tailKind = tailIn.kind or b[5]
	local tail = { kind = tailKind, bones = tailIn.bones or TAIL[tailKind][1], length = tailIn.length or TAIL[tailKind][2] }
	local feetBase = if plan == b[1] then { b[6], b[7] } else PLAN_FEET[plan]
	local feet = { fore = (a.feet or {}).fore or feetBase[1], hind = (a.feet or {}).hind or feetBase[2] }
	local wingsIn = a.wings or {}
	local wingKind = wingsIn.kind or b[8]
	local wings = { kind = wingKind, flight = wingsIn.flight or WINGS[wingKind], feathers = wingsIn.feathers or 0 }
	local covIn = a.covering or {}
	local covKind = covIn.kind or b[9]
	local covering = {
		kind = covKind,
		length = covIn.length or (if covKind == b[9] then b[10] elseif covKind == "fur" then "short" elseif covKind == "wool" then "curly" else nil),
		patterns = table.clone(covIn.patterns or {}),
	}
	local extras = {}
	for _, e in a.extras or b[11] do extras[e] = true end
	return { plan = plan, mouth = mouth, head = head, tail = tail, feet = feet, wings = wings, covering = covering,
		extras = extras, custom = table.clone(a.custom or {}) }
end

local function hasTail(r) return r.tail.kind ~= "none" and r.tail.kind ~= "stub" end
local function hasShell(r) return r.covering.kind == "shell" or r.extras.shell == true end
-- slot -> whether the resolved anatomy offers it (legacy head/face/neck/back/body are always offered)
local OFFER = {
	head = function() return true end, face = function() return true end, neck = function() return true end,
	back = function() return true end, body = function() return true end,
	paws = function(r) return r.plan == "quad" end,
	saddle = function(r) return r.plan == "quad" end,
	feet = function(r) return r.plan == "biped" and r.feet.hind ~= "none" end,
	hands = function(r) return r.plan == "biped" and r.feet.fore ~= "none" end,
	wings = function(r) return r.wings.kind ~= "none" end,
	tail = hasTail,
	horns = function(r) return r.head.horns ~= "none" or r.head.antlers ~= "none" end,
	pouch = function(r) return r.extras.pouch == true end,
}
function OPC.slots(card)
	local r, out = OPC.anatomy(card), {}
	for _, slot in OPC.SLOTS do
		if OFFER[slot](r) then table.insert(out, slot) end
	end
	return out
end

local CHANNEL = {
	coat = true, accent = true, belly = true, eyes = function(r) return r.head.eyes.count > 0 end,
	muzzle = function(r) return r.mouth.kind == "snout" or r.mouth.kind == "muzzle" or r.mouth.kind == "trunk" end,
	nose = function(r) return r.head.nose ~= "none" end,
	ears = function(r) return r.head.ears ~= "none" end,
	mane = function(r) return r.head.mane ~= "none" end,
	crest = function(r) return r.head.crest ~= "none" or r.head.comb end,
	horns = OFFER.horns,
	beak = function(r) return r.mouth.kind == "beak" or r.mouth.kind == "bill" end,
	wing = OFFER.wings,
	tail = function(r) return r.tail.kind ~= "none" end,
	tailTip = hasTail,
	feet = function(r) return r.feet.fore ~= "none" or r.feet.hind ~= "none" end,
	shell = hasShell,
	pattern = function(r) return #r.covering.patterns > 0 end,
	glow = function(r) return r.extras.glow == true end,
}
local function channelOk(r, name)
	local rule = CHANNEL[name]
	return rule == true or (type(rule) == "function" and rule(r))
end

local BODY_SOUND = {
	footstep = function(r) return r.plan ~= "none" end,
	wingFlap = OFFER.wings,
	tailThump = hasTail,
	splash = function() return true end,
	shellClack = hasShell,
	rattle = function(r) return r.tail.kind == "rattle" end,
	shake = function(r) local k = r.covering.kind return k == "fur" or k == "feathers" or k == "wool" or k == "quills" end,
}

-- default eat animation for a treat, chosen by mouth (§4.3)
function OPC.eatStyle(card, treat)
	if treat and treat.eat then return treat.eat end
	local m = OPC.anatomy(card).mouth
	if m.kind == "trunk" then return "trunk"
	elseif m.kind == "beak" or m.kind == "bill" then return "peck"
	elseif m.tongue == "long" or m.tongue == "forked" then return "lick"
	elseif m.kind == "snout" or m.kind == "muzzle" then return "chomp"
	elseif m.kind == "mandibles" then return "nibble"
	end
	return "gulp"
end

local DIET = { quad = "omnivore", crab = "omnivore", other = "omnivore", upright = "herbivore", turtle = "herbivore",
	bird = "seed", snake = "carnivore", lizard = "insectivore", frog = "insectivore", fish = "pellet", sloth = "leaf" }
-- the pet's diet tags (§4.3)
function OPC.diet(card)
	if card.treats and card.treats.diet then return table.clone(card.treats.diet) end
	return { DIET[card.body] or "omnivore" }
end

-- default local voice family, chosen by features (§4.4)
function OPC.voiceKind(card)
	if card.voice and card.voice.kind then return card.voice.kind end
	local r = OPC.anatomy(card)
	local m = r.mouth
	if m.tongue == "forked" then return "hiss"
	elseif m.kind == "trunk" then return "trumpet"
	elseif m.kind == "beak" then return if hasShell(r) then "hiss" else "chirp"
	elseif m.kind == "bill" then return "quack"
	elseif m.kind == "muzzle" then return "meow"
	elseif m.kind == "snout" then return if m.length == "flat" or m.length == "short" then "snort" else "bark"
	elseif m.kind == "mandibles" then return "click"
	end
	return if m.tongue == "long" then "croak" else "bubble"
end

local CORE_EVENTS = { playerIdle = true, playerJumps = true, playerSits = true, playerEmotes = true, petNearby = true,
	day = true, night = true, entersWater = true, afterMove = true }
OPC.CORE_EVENTS = CORE_EVENTS
local function prefixed(name) return type(name) == "string" and name:find(":", 1, true) ~= nil end
OPC.isPrefixed = prefixed
local KNOWN_RIG_PLAN = { ["opc-quad-0"] = "quad", ["opc-biped-0"] = "biped" }

local function checkAnatomy(c, bad)
	local r = OPC.anatomy(c)
	local a = c.anatomy
	if a then
		local m = a.mouth or {}
		local mk = r.mouth.kind
		if m.beak and mk ~= "beak" and mk ~= "bill" then bad("beak shape needs a beak or bill mouth") end
		if m.length and mk ~= "snout" and mk ~= "muzzle" and mk ~= "trunk" then bad("mouth length needs a snout, muzzle or trunk") end
		if r.tail.kind == "none" and r.tail.bones > 0 then bad("a missing tail has no tail bones") end
		if r.tail.kind ~= "none" and r.tail.bones == 0 then bad("a tail needs at least one bone") end
		if r.wings.kind == "none" and (r.wings.flight ~= "none" or r.wings.feathers > 0) then bad("flight or feathers without wings") end
		if (r.wings.kind == "flipper" or r.wings.kind == "tiny") and r.wings.flight ~= "none" then bad("flippers and tiny wings cannot fly") end
		if r.wings.feathers > 0 and r.wings.kind ~= "feathered" then bad("feather bones need feathered wings") end
		if r.plan == "quad" and (r.feet.fore == "none" or r.feet.hind == "none") then bad("a quad plan needs four feet") end
		if r.plan == "biped" and r.feet.hind == "none" then bad("a biped plan needs two feet") end
		if r.covering.length and r.covering.kind ~= "fur" and r.covering.kind ~= "wool" then bad("covering length is for fur or wool") end
		local seen = {}
		for _, f in r.custom do
			if seen[f.id] then bad("duplicate custom feature") end
			seen[f.id] = true
		end
	end
	-- wear slots: legacy slots stay valid on legacy cards; new slots always need their rig or feature
	for _, slot in c.wear do
		local legacy = table.find(OPC.LEGACY_SLOTS, slot) ~= nil
		if not OFFER[slot](r) and (not legacy or a ~= nil) then bad("slot " .. slot .. " without its feature") end
	end
	for _, name in c.dyeSlots or {} do
		if not channelOk(r, name) then bad("dye channel " .. name .. " without its feature") end
	end
	for name in (c.colors.parts or {}) do
		if not channelOk(r, name) then bad("colour part " .. name .. " without its feature") end
	end
	local model = c.model
	if model then
		local plan = KNOWN_RIG_PLAN[model.rig]
		if plan and a ~= nil and plan ~= r.plan then bad("rig " .. model.rig .. " does not match plan " .. r.plan) end
		for _, addon in model.addons or {} do
			if addon == "opc-wing-0" and (r.wings.kind == "none" or not plan) then bad("opc-wing-0 needs wings on opc-quad-0 or opc-biped-0") end
		end
	end
	local carry = c.behaviour and c.behaviour.carry
	if carry then
		local v = carry.vessel
		if v and (v.idle == "swim" or v.idle == "float") and v.water ~= true then bad("swimming needs a vessel with water") end
		if a and r.plan == "none" and carry.mode == "follow" then bad("a legless pet travels in a vessel, not on foot") end
	end
	if a and r.plan == "none" and c.behaviour then
		for _, reaction in c.behaviour.reactions do
			if reaction.during == "follow" then bad("a legless pet never dismounts to follow on foot") end
		end
	end
	return r
end

local function checkCue(cue, bad)
	if prefixed(cue.kind) and not cue.fallback then bad("custom cue needs a core fallback") end
	if not prefixed(cue.kind) and cue.fallback then bad("core cue cannot declare a fallback") end
end

local function checkTreatsVoice(c, r, colors, bad)
	local treats = c.treats
	if treats then
		local ids = {}
		for _, t in treats.items or {} do
			if ids[t.id] then bad("duplicate treat id") end
			ids[t.id] = true
			if t.reaction and t.move then bad("treat names a reaction or a move, not both") end
			if t.reaction and not (c.behaviour and c.behaviour.reactions[t.reaction]) then bad("treat reaction not declared") end
			if t.move then
				local found = false
				for _, move in c.moves or {} do
					if move.id == t.move then found = true end
				end
				if not found then bad("treat move not declared") end
			end
			if t.color then
				local index = tonumber(t.color:match("^extra([1-8])$"))
				if not (colors[t.color] or (index and colors.extra and colors.extra[index])) then bad("missing palette color") end
			end
		end
	end
	local voice = c.voice
	if voice then
		local function entry(e)
			if e.pitch and e.pitch[1] > e.pitch[2] then bad("voice pitch range is reversed") end
		end
		for _, e in voice.events or {} do entry(e) end
		for name, e in voice.body or {} do
			entry(e)
			if not BODY_SOUND[name](r) then bad("body sound " .. name .. " without its feature") end
		end
		if voice.kind == "silent" and voice.events and next(voice.events) then bad("a silent voice declares no events") end
	end
end

local function checkShow(show, colors, bad)
	local previous = {}
	for _, frame in show.frames or {} do
		if frame.atMs <= (previous[frame.bone] or -1) or frame.atMs > show.durationMs then bad("frames must advance per bone within show") end
		previous[frame.bone] = frame.atMs
	end
	for _, cue in show.cues do
		checkCue(cue, bad)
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
		for event, reaction in c.behaviour.reactions do
			checkShow(reaction.show, c.colors, bad)
			if reaction.fallback and not prefixed(event) then bad("only a prefixed custom event declares a fallback") end
		end
	end
	local resolved = checkAnatomy(c, bad)
	checkTreatsVoice(c, resolved, c.colors, bad)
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
local CHILD = { x = "x", colors = "colors", size = "size", moves = "move", model = "model", proof = "proof", badges = "badge", source = "source",
	anatomy = "anatomy" }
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

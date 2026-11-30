-- From the repository root: lune run tools/vectors.luau
local fs = require("@lune/fs")
local OPC = require("./opc")
local decode = require("./json")
local schemaText = fs.readFile("spec/0.1/pet-card.schema.json")
assert(fs.readFile("schema/pet-card.schema.json") == schemaText, "discovery schema drift")
assert(fs.readFile("tools/schema.luau"):find(schemaText, 1, true), "embedded schema drift")
local count = 0
for _, group in { "valid", "invalid" } do
	for _, name in fs.readDir("vectors/" .. group) do
		if not name:match("%.json$") then continue end
		local raw = fs.readFile("vectors/" .. group .. "/" .. name)
		local ok, data = pcall(decode, raw)
		local passed = false
		if ok then
			local _, errors = OPC.document(data)
			passed = #errors == 0
			if passed then
				local again = decode(OPC.encode(data))
				assert(OPC.encode(again) == OPC.encode(data), "round trip: " .. name)
			end
		end
		assert(passed == (group == "valid"), group .. "/" .. name)
		count += 1
	end
end
local card = decode(fs.readFile("vectors/valid/badge.json"))
local trust = { card = card, badges = { [123] = 1 } }
assert(OPC.canVisitBadge(card, trust, function(id) return id == 123 end))
for _, lookup in { function() error("unavailable") end, function() return false end, function() return "yes" end } do
	assert(not OPC.canVisitBadge(card, trust, lookup))
end
trust.badges[123] = 2
assert(not OPC.canVisitBadge(card, trust, function() error("unexpected lookup") end))
local raw = fs.readFile("vectors/valid/minimal.json")
assert(not pcall(decode, raw:gsub('猫🐈', string.rep("x", 16384))))
assert(not pcall(decode, string.rep("[", 65) .. string.rep("]", 65)))
print(count, "wire vectors and API assertions passed")

local Packs = require("./packs")
local serde = require("@lune/serde")
local rawPack = fs.readFile("vectors/packs/demo.json")
local remote = decode(fs.readFile("vectors/valid/remote.json"))
local now, calls, response = 0, 0, rawPack
local resolve = Packs.new(function(url)
	assert(url == remote.pack.url)
	calls += 1
	return response
end, function(bytes) return serde.hash("sha256", bytes) end, function() return now end)
local plan, source = resolve(remote, 1234, "world", remote.pack)
assert(source == "remote" and plan.moves[2].show.scope == "area" and #OPC.check(plan) == 0)
assert(#plan.moves[2].show.cues == 1, "unknown remote cue dropped")
resolve(remote, 1234, "self", remote.pack)
assert(calls == 1, "digest cached")
now, response = 31, rawPack .. " "
plan, source = resolve(remote, 1234, "self", remote.pack)
assert(source == "inline" and plan.moves[2].show.scope == "self" and calls == 2)
resolve(remote, 1, "area", {url="https://example.org/wrong", sha256=remote.pack.sha256})
assert(calls == 2)
local function remoteFallback(bytes)
	local c = table.clone(remote)
	c.pack = table.clone(remote.pack)
	c.pack.sha256 = serde.hash("sha256", bytes)
	response = bytes
	local _, from = resolve(c, 1234, "self", c.pack)
	assert(from == "inline")
end
remoteFallback(string.rep(" ", 16385))
remoteFallback('{"format":"opc-pack-1","moves":null}')
remoteFallback(rawPack:gsub('"wave"', '"sleep"', 1))
local wearable = decode(fs.readFile("vectors/valid/wearable.json"))
local owner = wearable.origin.creator
local binding = {card=wearable, creators={[1]=owner,[2]=owner}}
assert(OPC.canWear(wearable,binding,{[2]=true}))
assert(not OPC.canWear(wearable,binding,{}))
binding.creators[1] = {kind="user",id=owner.id}
assert(not OPC.canWear(wearable,binding,{[2]=true}))
assert(OPC.playerSubject({User="host subject", UserId=123}) == "host subject")
assert(OPC.playerSubject(setmetatable({UserId=123}, {__index=function() error("absent") end})) == 123)
local forged = table.clone(card)
forged.origin = table.clone(card.origin)
forged.origin.creator = {kind="user",id=owner.id}
local queries = 0
assert(not OPC.canVisitBadge(forged, {card=card,badges={[123]=1}}, function() queries += 1 return true end))
assert(queries == 0)
local cues = require("./cues")
local _, ignored = cues.ambient(nil, remote, "unknown", {events={}})
assert(ignored == "ignored")
print("Pack integrity, scope, TTL, downgrade, wearable and subject assertions passed")

-- OPC-0002: anatomy defaults, offered slots, eat and voice defaults, custom events and effects
local function load(name) return decode(fs.readFile("vectors/valid/" .. name .. ".json")) end
local minimal = decode(fs.readFile("vectors/valid/minimal.json"))
local quad = OPC.anatomy(minimal)
assert(quad.plan == "quad" and quad.mouth.kind == "snout" and quad.tail.kind == "medium" and quad.tail.bones == 2)
assert(table.concat(OPC.slots(minimal), ",") == "head,face,neck,back,body,paws,saddle,tail")
assert(OPC.eatStyle(minimal) == "chomp" and OPC.voiceKind(minimal) == "bark" and OPC.diet(minimal)[1] == "omnivore")
local bird = load("bird-beak-wings-fan")
local b = OPC.anatomy(bird)
assert(b.plan == "biped" and b.wings.kind == "feathered" and b.wings.feathers == 3 and b.feet.fore == "none")
assert(table.find(OPC.slots(bird), "wings") and table.find(OPC.slots(bird), "feet") and not table.find(OPC.slots(bird), "paws"))
assert(OPC.eatStyle(bird) == "peck" and OPC.voiceKind(bird) == "chirp")
local frog = load("tailless-frog")
assert(OPC.anatomy(frog).tail.bones == 0 and not table.find(OPC.slots(frog), "tail"))
assert(OPC.eatStyle(frog) == "lick" and OPC.voiceKind(frog) == "croak")
local fish = load("fish-in-bowl")
assert(OPC.anatomy(fish).plan == "none" and OPC.eatStyle(fish, fish.treats.items[1]) == "gulp" and OPC.voiceKind(fish) == "bubble")
assert(OPC.voiceKind(load("snake-terrarium")) == "hiss" and OPC.voiceKind(load("anatomy-catalog")) == "trumpet")
local derived = table.clone(minimal)
derived.body = "turtle"
assert(OPC.anatomy(derived).extras.shell and OPC.voiceKind(derived) == "hiss" and OPC.eatStyle(derived) == "peck")
derived.anatomy = { plan = "biped" }
assert(OPC.anatomy(derived).feet.fore == "paws", "explicit plan takes plan feet defaults")
local custom = load("custom-event-effect")
local snow = custom.behaviour.reactions["pennyfriends:snowDive"]
assert(cues.reactionFor(custom, "entersWater", { events = { entersWater = true } }) == snow)
assert(cues.reactionFor(custom, "entersWater", { events = { entersWater = true, ["pennyfriends:snowDive"] = true } }) == nil)
assert(cues.reactionFor(custom, "pennyfriends:snowDive", { events = { ["pennyfriends:snowDive"] = true } }) == snow)
assert(cues.reactionFor(custom, "night", { events = {} }) == nil)
local plan2 = Packs.new(function() error("offline") end, function() return "" end)(custom, 1, "self", nil)
assert(#plan2.behaviour.reactions["pennyfriends:snowDive"].show.cues == 1, "custom cue with core fallback kept")
print("Anatomy, slot, eat, voice and custom event assertions passed")

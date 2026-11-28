-- From the repository root: lune run tools/vectors.luau
local fs = require("@lune/fs")
local OPC = require("./opc")
local decode = require("./json")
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
local trust = { id = card.id, acquire = card.acquire, badges = { [123] = 1 } }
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

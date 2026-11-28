-- Checks Open Pet Card files against the v0.1 rules (SPEC.md). Takes a single card, a list of cards,
-- or { "cards": [...] }. Prints every problem and exits 1 if there are any. Anyone can run it on their own cards.
--   lune run tools/check.luau <file.json> [more.json ...]
local fs = require("@lune/fs")
local decode = require("./json")
local process = require("@lune/process")
local OPC = require("./opc")

if #process.args == 0 then
	print("usage: lune run tools/check.luau <file.json> [more.json ...]")
	process.exit(2)
end
local total, bad = 0, 0
for _, path in process.args do
	local ok, data = pcall(function() return decode(fs.readFile(path)) end)
	if not ok then
		print(`✗ {path}: not valid JSON ({data})`)
		bad += 1
		continue
	end
	if type(data) == "table" and data.cards ~= nil then
		if not OPC.isArray(data.cards) then
			print(`✗ {path}: cards must be an array`)
			bad += 1
			continue
		end
		data = data.cards
	end
	local cards = if OPC.isArray(data) then data else { data }
	local errs = OPC.checkAll(cards)
	total += #cards
	for _, e in errs do
		print(`✗ {path}: {e}`)
	end
	bad += #errs
	if #errs == 0 then
		print(`✓ {path}: {#cards} card(s) valid`)
	end
end
process.exit(if bad > 0 then 1 else 0)

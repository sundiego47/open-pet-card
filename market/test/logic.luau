-- lune run market/test/logic.luau : the pet guesser, the cards it writes, and the kiosk book
local fs, luau, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/serde")
local function load(p) return luau.load(fs.readFile(p), { debugName = p, injectGlobals = true })() end
local Pets, Rental, OPC = load("market/src/Pets.luau"), load("market/src/Rental.luau"), load("tools/opc.luau")
local n = 0
local function ok(c, what) n += 1 if not c then error("FAILED: " .. what, 2) end end

-- guessing pets
for name, t in { ["Cute Poodle Puppy Dog Backpack"] = 46, ["Shoulder Cat"] = 44, ["Baby Dragons"] = 44, ["Sleepy Capybara"] = 45, ["Duck"] = 8 } do ok(Pets.score(name, t) > 0, name) end
for name, t in { ["Cat Ears"] = 8, ["Bunny Hoodie"] = 8, ["Wolf Tail"] = 47, ["Black Shades"] = 42, ["Catalog Crown"] = 8, ["Education Badge"] = 45, ["Puppy"] = 11 } do ok(Pets.score(name, t) == 0, name .. " isn't a pet") end
ok(Pets.score("Cat with Hat", 44) > 0, "a shoulder cat with a hat")
local s = Pets.sort({ { id = 1, name = "B", pet = 0 }, { id = 2, name = "Z", pet = 5 }, { id = 3, name = "A", pet = 0 } })
ok(s[1].id == 2 and s[2].id == 3, "pets first, then by name")

-- every card it writes passes the checker
for _, i in { { id = 5, name = "Shoulder Cat", by = "Some_Dev", price = 50 }, { id = 6, name = "🐶🐶", by = "___", price = 0 }, { id = 7, name = string.rep("é", 80) .. " dog", by = "Ünï" },
	{ id = 8, name = string.rep("Very Long Puppy Name ", 6), by = string.rep("x", 60), price = 10 }, { id = 9, name = "bad\255\254bytes cat", by = "a" } } do
	local c = Pets.card(i, "#aabbcc")
	local bad = OPC.check(c)
	ok(#bad == 0, i.name .. ": " .. table.concat(bad, "; "))
	ok(c.proof.assetId == i.id, "proof names the item")
	ok(#OPC.check(serde.decode("json", OPC.encode(c, "card"))) == 0, "it survives a trip through JSON")
end

-- the registry: every card valid, look and place ids sane
local reg = serde.decode("json", fs.readFile("market/registry.json"))
ok(#reg.pets >= 8 and #reg.shelf >= 1 and #reg.games <= 2, "registry has something in it")
for _, p in reg.pets do ok(#OPC.check(p.card) == 0, p.card.id) end

-- kiosks: a draft is only ever its owner's
local D, t = 86400, 1000000
local book = Rental.stock({}, 7, "Ann", { 11, 12 }, 2, t)
ok(#Rental.open(book, t) == 0, "a draft isn't open")
book = Rental.show(book, 7, true, t)
ok(#Rental.open(book, t) == 0, "nor when nobody paid")
local fresh
book, fresh = Rental.pay(book, 7, "Ann", "r1", t)
ok(fresh and #Rental.open(book, t) == 1 and Rental.open(book, t)[1].hue == 2, "paying opens it")
book, fresh = Rental.pay(book, 7, "Ann", "r1", t)
ok(not fresh and book["7"].till == t + 7 * D, "the same receipt counts once")
book = Rental.pay(book, 7, "Ann", "r2", t + D)
ok(book["7"].till == t + 14 * D, "a second week adds to the first")
book = Rental.stock(book, 7, "Ann", { 99 }, 1, t)
ok(Rental.open(book, t)[1].items[1] == 11, "editing the draft leaves the open kiosk alone")
book = Rental.show(book, 7, true, t)
ok(Rental.open(book, t)[1].items[1] == 99, "until it's opened again")
book = Rental.show(book, 7, false, t)
ok(#Rental.open(book, t) == 0 and book["7"].till == t + 14 * D, "only me hides it, paid days stay")
book = Rental.show(book, 7, true, t)
ok(#Rental.open(book, t + 14 * D) == 0, "it ends")
book = Rental.pay({}, 8, "Bo", "r9", t)
ok(#Rental.open(book, t) == 0, "paid with nothing on it: not open")
book = Rental.stock(book, 8, "Bo", { 1, 2, 3, 4, 5 }, 77, t)
ok(#book["8"].draft.items == 3 and book["8"].draft.hue == 1, "three pets, a real colour")
ok(Rental.prune(book, t + 30 * D)["8"] ~= nil and Rental.prune(book, t + 90 * D)["8"] == nil, "old ones go")
ok(#OPC.encode({}, "card") > 0, "encode")
-- turns: 20 open kiosks each get the same time
local many = {}
for i = 1, 20 do many[tostring(i)] = { name = "x", till = t + D, live = true, items = { i }, hue = 1 } end
local count = {}
for k = 0, 4 do for _, r in Rental.upNow(Rental.open(many, t), k * Rental.TURN) do count[r.user] = (count[r.user] or 0) + 1 end end
for i = 1, 20 do ok(count[i] == 2, "equal turns " .. i) end

-- galleries
local G = load("market/src/Gallery.luau")
local g = G.clean(nil, "Ann")
ok(g.name == "Ann" and #g.items == 0 and g.theme == 1 and not g.claimed, "a new gallery")
g = G.clean({ name = 5, title = {}, theme = 8, layout = 99, paws = -3, gave = 0 / 0, items = { { id = 1.5 }, { id = 12 }, "x", { card = {} }, { card = { name = "Bo", colors = { coat = "#aabbcc" } } } }, place = "x", claimed = true }, "Ann")
ok(g.name == "Ann" and g.title == "" and g.theme == 1 and g.layout == 1 and g.paws == 0 and g.gave == 0 and #g.items == 2 and g.place == nil and g.claimed, "a broken record is made safe")
local lots = {} for i = 1, 30 do lots[i] = { id = i } end
ok(#G.clean({ items = lots }, "A").items == G.ITEMS, "never more than fits")
ok(G.unlocked({ gave = 0, paws = 0 }, 1) and not G.unlocked({ gave = 2 }, 5) and G.unlocked({ gave = 3 }, 5) and not G.unlocked({ paws = 24 }, 8) and G.unlocked({ paws = 25 }, 8), "looks open with paws")
ok(not G.unlocked({}, 0) and not G.unlocked({}, 99) and not G.unlocked({}, "1") and not G.unlocked({}, nil), "no such look")
local merged = G.merge({ paws = 9, gave = 1, title = "old" }, { paws = 2, gave = 4, title = "new", items = {}, claimed = true })
ok(merged.paws == 9 and merged.gave == 4 and merged.title == "new", "paws given meanwhile aren't lost")
ok(G.merge(nil, { items = {} }).paws == 0, "first save")
ok(table.concat(G.remember({ 3, 7, 4 }, 7), ",") == "7,3,4", "newest first, once")
ok(#G.remember(table.create(100, 1), 2) == G.RECENT, "a short memory")
ok(G.week(4 * 86400) == 0 and G.week(11 * 86400 - 1) == 0 and G.week(11 * 86400) == 1, "weeks turn over on Monday") -- 5 Jan 1970 was a Monday
ok(G.placeIn("https://www.roblox.com/games/111227315077762/Open-Pet-Market") == 111227315077762 and G.placeIn(" 95879349497439 ") == 95879349497439 and G.placeIn("roblox.com/games/start?placeId=77&x=1") == 77, "links and numbers")
ok(G.placeIn("https://example.com") == nil and G.placeIn({}) == nil and G.placeIn("games/0") == nil and G.placeIn(string.rep("9", 40)) == nil, "not a link")
local function kinds(f) local t = {} for i = 1, G.UNITS do t[i] = string.sub(f[i].kind, 1, 1) end return table.concat(t) end
ok(kinds(G.fill({}, {}, 4)) == "ffhhhhffffff", "an empty server: two to claim, then ours")
ok(kinds(G.fill({ [1] = 7 }, { 7, 8, 9 }, 4)) == "lffaahhhhfff", "an owner who's here isn't away too, and two stay free")
local full = {} for i = 1, 12 do full[i] = i end
ok(kinds(G.fill(full, { 99 }, 4)) == "llllllllllll", "a full server: a shop each")
local many2 = {} for i = 1, 30 do many2[i] = 100 + i end
ok(kinds(G.fill({ [2] = 5 }, many2, 4)) == "flfaaaaaaaaa", "busy galleries before ours")
local known = {} for _, p in reg.pets do known[p.look or ""] = true end
for _, h in G.HOUSE do ok(G.THEMES[h.theme] and G.LAYOUTS[h.layout] and #h.looks <= G.ITEMS, h.title) for _, l in h.looks do ok(known[l], h.title .. ": " .. l) end end
local slim = G.slim(reg.pets[1].card)
ok(slim.name and slim.body and slim.colors.coat and slim.moves == nil, "a card on a pad is small")

print("ok, " .. n .. " checks")

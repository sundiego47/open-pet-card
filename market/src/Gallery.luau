-- Galleries: a visitor's own shop on the arcade. The rules and book-keeping: what a gallery may hold, the looks and how
-- they're earned, and who stands where. Plain Luau, no Roblox types (tested in Lune).
-- a record = { name, title, theme, layout, items = { { id } | { card } }, place, placeName, paws, gave, seen, at }
local Gallery = {}

Gallery.UNITS = 12
Gallery.ITEMS = 8
Gallery.TITLE = 24
Gallery.SPARE = 2 -- shops kept free by the entrance, so there's always one to claim
Gallery.RECENT = 40 -- how many galleries we remember for when their owners are away
Gallery.GIVES = 2000 -- paws one visitor can have out

-- looks. need = { "gave" | "paws", n }: paws you've given to others, or been given. Nothing here costs Robux
Gallery.THEMES = {
	{ name = "Midnight", wall = "2E3660", wallMat = "Plaster", floor = "222638", floorMat = "Marble", trim = "9676FF" },
	{ name = "Blossom", wall = "E79DBB", wallMat = "Plaster", floor = "E9D5DC", floorMat = "Marble", trim = "FF78BE" },
	{ name = "Meadow", wall = "86B892", wallMat = "Plaster", floor = "6A9A58", floorMat = "Grass", trim = "7AFACD" },
	{ name = "Beach", wall = "7DB9D6", wallMat = "Plaster", floor = "DEC596", floorMat = "Sand", trim = "5AC8FF" },
	{ name = "Cabin", wall = "8A5F40", wallMat = "WoodPlanks", floor = "5E4230", floorMat = "WoodPlanks", trim = "FFB04A", need = { "gave", 3 } },
	{ name = "Snow", wall = "B9CFE6", wallMat = "Plaster", floor = "EEF4FA", floorMat = "Snow", trim = "B4E6FF", need = { "gave", 10 } },
	{ name = "Volcano", wall = "3A2424", wallMat = "Basalt", floor = "2A1E1E", floorMat = "Basalt", trim = "FF5A32", need = { "paws", 5 } },
	{ name = "Golden", wall = "3B3022", wallMat = "Marble", floor = "B48A44", floorMat = "Marble", trim = "FFD25A", need = { "paws", 25 } },
} :: { any }
Gallery.LAYOUTS = { "Salon", "Circle", "Catwalk" }

-- ours, for when the arcade is quiet. looks = pets from the collection (their `look` in registry.json)
Gallery.HOUSE = {
	{ title = "The Dog House", theme = 5, layout = 1, looks = { "golden", "corgi", "shiba", "pug", "husky", "dachshund" } },
	{ title = "Wild Things", theme = 3, layout = 2, looks = { "redpanda", "koala", "fennec", "otter", "sloth", "hedgehog" } },
	{ title = "Feather & Fin", theme = 4, layout = 3, looks = { "penguin", "flamingo", "axolotl", "macaw", "octopus", "owl" } },
	{ title = "The Cozy Corner", theme = 2, layout = 1, looks = { "capybara", "bunny", "calico", "lamb", "blackcat", "tortoise" } },
} :: { any }

function Gallery.new(name: string): any
	return { name = name, title = "", theme = 1, layout = 1, items = {}, paws = 0, gave = 0, seen = 0, at = 0 }
end

local function whole(n: any, from: number, to: number): boolean
	return type(n) == "number" and n % 1 == 0 and n >= from and n <= to
end

function Gallery.unlocked(rec: any, theme: any): boolean
	if not whole(theme, 1, #Gallery.THEMES) then
		return false
	end
	local need = Gallery.THEMES[theme].need
	return need == nil or (rec[need[1]] or 0) >= need[2]
end
function Gallery.needText(theme: number): string
	local need = Gallery.THEMES[theme].need
	return if not need then "" elseif need[1] == "gave" then ("Give %d paws"):format(need[2]) else ("Get %d paws"):format(need[2])
end

-- only what a gallery needs from an Open Pet Card that already passed the checker
function Gallery.slim(card: any): any
	return { id = card.id, name = card.name, species = card.species, body = card.body,
		colors = { coat = card.colors.coat, accent = card.colors.accent }, by = card.source and card.source.creator }
end

-- a saved record made safe to use, whatever is in it
function Gallery.clean(old: any, name: string): any
	local r = Gallery.new(name)
	if type(old) ~= "table" then
		return r
	end
	for _, k in { "paws", "gave", "seen", "at" } do
		r[k] = if whole(old[k], 0, 2 ^ 50) then old[k] else 0
	end
	r.name = if type(old.name) == "string" and old.name ~= "" then old.name else name
	r.title = if type(old.title) == "string" then old.title else ""
	r.theme = if Gallery.unlocked(r, old.theme) then old.theme else 1
	r.layout = if whole(old.layout, 1, #Gallery.LAYOUTS) then old.layout else 1
	r.claimed = old.claimed == true
	if whole(old.place, 1, 2 ^ 53) then
		r.place, r.placeName = old.place, if type(old.placeName) == "string" then old.placeName else "A game"
	end
	for _, i in if type(old.items) == "table" then old.items else {} do
		if #r.items >= Gallery.ITEMS then
			break
		elseif type(i) == "table" and whole(i.id, 1, 2 ^ 53) then
			table.insert(r.items, { id = i.id })
		elseif type(i) == "table" and type(i.card) == "table" and type(i.card.name) == "string" and type(i.card.colors) == "table" then
			table.insert(r.items, { card = i.card })
		end
	end
	return r
end

-- write the owner's own choices over what's stored. Paws are counted by other servers, so the stored count wins
Gallery.OWN = { "name", "title", "theme", "layout", "items", "place", "placeName", "seen", "at", "claimed", "gave" }
function Gallery.merge(stored: any, mine: any): any
	local out = if type(stored) == "table" then stored else { paws = 0 }
	for _, k in Gallery.OWN do
		out[k] = mine[k]
	end
	return out
end

-- newest first, each once
function Gallery.remember(list: any, user: number): { number }
	local out = { user }
	for _, u in if type(list) == "table" then list else {} do
		if u ~= user and #out < Gallery.RECENT then
			table.insert(out, u)
		end
	end
	return out
end

-- the number of the week a time falls in (weeks turn over on Monday, UTC)
function Gallery.week(now: number): number
	return math.floor((now - 4 * 86400) / (7 * 86400))
end

-- a place id out of whatever was pasted: a link to the game, or its number
function Gallery.placeIn(text: any): number?
	if type(text) ~= "string" or #text > 300 then
		return nil
	end
	local n = tonumber(string.match(text, "games/(%d+)") or string.match(text, "[?&]placeId=(%d+)") or string.match(text, "^%s*(%d+)%s*$"))
	return if n and whole(n, 1, 2 ^ 53) then n else nil
end

-- who gets which shop. live = { [unit] = user } keep theirs; a few by the entrance stay free; then galleries whose
-- owners are away (best first), then ours. Returns per unit: { kind = "live"|"away"|"house"|"free", of }
function Gallery.fill(live: { [number]: number }, away: { number }, house: number): { any }
	local out, here = {}, {}
	for u = 1, Gallery.UNITS do
		if live[u] then
			out[u] = { kind = "live", of = live[u] }
			here[live[u]] = true
		end
	end
	local rest = {}
	for _, u in away do
		if not here[u] then
			here[u] = true
			table.insert(rest, { kind = "away", of = u })
		end
	end
	for i = 1, house do
		table.insert(rest, { kind = "house", of = i })
	end
	local spare, n = 0, 0
	for u = 1, Gallery.UNITS do
		if out[u] then
			continue
		elseif spare < Gallery.SPARE then
			spare += 1
			out[u] = { kind = "free" }
		else
			n += 1
			out[u] = rest[n] or { kind = "free" }
		end
	end
	return out
end

return Gallery

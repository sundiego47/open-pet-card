-- What counts as a pet someone is wearing, and the Open Pet Card for it. Plain Luau, no Roblox types (tested in Lune).
local Pets = {}

-- the avatar item types a pet comes as (AssetTypeId)
Pets.TYPES = { [8] = "head", [42] = "face", [43] = "neck", [44] = "shoulder", [45] = "front", [46] = "back", [47] = "waist" } :: { [number]: string }

-- word -> { species, body }. The first word found names the species
local WORDS = {
	{ "poodle", "poodle", "quad" }, { "corgi", "corgi", "quad" }, { "shiba", "shiba", "quad" }, { "husky", "husky", "quad" }, { "pug", "pug", "quad" },
	{ "dachshund", "dachshund", "quad" }, { "puppy", "dog", "quad" }, { "pup", "dog", "quad" }, { "doggo", "dog", "quad" }, { "doggy", "dog", "quad" }, { "dog", "dog", "quad" },
	{ "kitten", "cat", "quad" }, { "kitty", "cat", "quad" }, { "cat", "cat", "quad" }, { "bunny", "rabbit", "quad" }, { "rabbit", "rabbit", "quad" },
	{ "hamster", "hamster", "quad" }, { "fox", "fox", "quad" }, { "wolf", "wolf", "quad" }, { "panda", "panda", "quad" }, { "koala", "koala", "quad" }, { "teddy", "bear", "quad" },
	{ "bear", "bear", "quad" }, { "capybara", "capybara", "quad" }, { "otter", "otter", "quad" }, { "raccoon", "raccoon", "quad" }, { "squirrel", "squirrel", "quad" },
	{ "hedgehog", "hedgehog", "quad" }, { "ferret", "ferret", "quad" }, { "mouse", "mouse", "quad" }, { "rat", "rat", "quad" }, { "pig", "pig", "quad" }, { "piglet", "pig", "quad" },
	{ "cow", "cow", "quad" }, { "lamb", "sheep", "quad" }, { "sheep", "sheep", "quad" }, { "goat", "goat", "quad" }, { "pony", "horse", "quad" }, { "horse", "horse", "quad" },
	{ "unicorn", "unicorn", "quad" }, { "lion", "lion", "quad" }, { "tiger", "tiger", "quad" }, { "elephant", "elephant", "quad" }, { "deer", "deer", "quad" }, { "reindeer", "reindeer", "quad" },
	{ "monkey", "monkey", "upright" }, { "sloth", "sloth", "sloth" }, { "parrot", "parrot", "bird" }, { "macaw", "parrot", "bird" }, { "owl", "owl", "bird" }, { "raven", "raven", "bird" },
	{ "crow", "crow", "bird" }, { "duck", "duck", "bird" }, { "duckling", "duck", "bird" }, { "chick", "chicken", "bird" }, { "chicken", "chicken", "bird" }, { "penguin", "penguin", "bird" },
	{ "eagle", "eagle", "bird" }, { "bird", "bird", "bird" }, { "phoenix", "phoenix", "bird" }, { "frog", "frog", "frog" }, { "toad", "toad", "frog" }, { "axolotl", "axolotl", "lizard" },
	{ "gecko", "gecko", "lizard" }, { "lizard", "lizard", "lizard" }, { "chameleon", "chameleon", "lizard" }, { "snake", "snake", "snake" }, { "turtle", "turtle", "turtle" },
	{ "tortoise", "tortoise", "turtle" }, { "crab", "crab", "crab" }, { "octopus", "octopus", "other" }, { "fish", "fish", "fish" }, { "shark", "shark", "fish" }, { "dolphin", "dolphin", "fish" },
	{ "dragon", "dragon", "quad" }, { "dino", "dinosaur", "upright" }, { "dinosaur", "dinosaur", "upright" }, { "bee", "bee", "other" }, { "spider", "spider", "other" }, { "slime", "slime", "other" },
	{ "alien", "alien", "upright" }, { "ghost", "ghost", "other" }, { "robot", "robot", "upright" }, { "drone", "robot", "other" }, { "plush", "plush", "other" }, { "plushie", "plush", "other" },
	{ "companion", "companion", "other" }, { "buddy", "companion", "other" }, { "pal", "companion", "other" }, { "pet", "companion", "other" },
}
-- "Cat Ears" is a costume, not a pet
local COSTUME = { "ears", "ear", "tail", "tails", "hat", "cap", "hood", "hoodie", "beanie", "mask", "headband", "headphones", "helmet", "wig", "hair", "horns", "horn",
	"antlers", "bow", "glasses", "whiskers", "suit", "costume", "wings", "scarf", "collar", "leash", "necklace", "bag", "purse", "sword", "paws" }

local function words(name: string): { string }
	local out = {}
	for w in string.gmatch(string.lower(name), "%a+") do
		table.insert(out, w)
		local one = string.match(w, "^(%a%a%a+)s$")
		if one then
			table.insert(out, one)
		end
	end
	return out
end

function Pets.kind(name: string): (string?, string?)
	local list = words(name)
	for _, row in WORDS do
		if table.find(list, row[1]) then
			return row[2], row[3]
		end
	end
	return nil, nil
end

-- how sure we are that an item is a pet: 0 = no, higher = show this one first
function Pets.score(name: string, assetType: number?): number
	if not Pets.TYPES[assetType or 0] then
		return 0
	end
	local species = Pets.kind(name)
	if not species then
		return 0
	end
	for _, w in words(name) do
		if table.find(COSTUME, w) then
			return if assetType == 44 then 1 else 0 -- "Cat in a Hat" on a shoulder is still a cat
		end
	end
	local s = if species == "companion" or species == "plush" then 2 else 3
	return if assetType == 44 then s + 2 elseif assetType == 46 or assetType == 45 then s + 1 else s
end

-- the pets first, then by name
function Pets.sort(items: { any }): { any }
	table.sort(items, function(a, b)
		if (a.pet or 0) ~= (b.pet or 0) then
			return (a.pet or 0) > (b.pet or 0)
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.id < b.id
	end)
	return items
end

local function slug(s: string, fallback: string): string
	local out = string.lower(s)
	out = string.gsub(out, "[^a-z0-9]+", "-")
	out = string.gsub(out, "^%-+", "")
	out = string.gsub(string.sub(out, 1, 36), "%-+$", "")
	return if out == "" then fallback else out
end
local function clip(s: string, n: number): string
	local len = utf8.len(s)
	if not len then
		return string.sub(string.gsub(s, "[\128-\255]", ""), 1, n)
	end
	return if len <= n then s else string.sub(s, 1, (utf8.offset(s, n + 1) :: number) - 1)
end

-- a card for an avatar pet. item: { id, name, by, price? }, coat: "#rrggbb". The proof is the item itself: any game can
-- ask Roblox whether you own it
function Pets.card(item: any, coat: string): any
	local species, body = Pets.kind(item.name)
	local creator = slug(item.by or "", "creator")
	local paid = (item.price or 0) > 0
	return {
		opc = "0.2",
		id = creator .. "/" .. slug(item.name, "pet-" .. tostring(item.id)),
		name = clip(item.name, 40),
		species = species or "pet",
		body = body or "other",
		colors = { coat = coat },
		wear = {},
		acquire = if paid then "robux" else "free",
		portable = if paid then "none" else "cosmetic",
		proof = { kind = "ugc", assetId = item.id },
		source = { creator = creator, game = "Roblox Marketplace" },
	}
end

return Pets

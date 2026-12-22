-- Galleries, the server: each visitor's shop on the arcade, saved between visits and kept open while they're away.
-- It publishes Live.Galleries (JSON); GalleryView puts it up on each device. Server.luau hands over what's shared (api).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TextService = game:GetService("TextService")

local shared = ReplicatedStorage:WaitForChild("OpenPetMarket")
local Gallery = require(shared.Gallery)
local OPC = require(shared.OPC)
local decode = require(shared.Json)

local Galleries = {}
local api: any = nil

type Home = { player: Player, rec: any?, unit: number?, given: { [string]: boolean }, dirty: boolean, saved: number, listed: boolean, new: number }
local homes: { [Player]: Home } = {}
local away: { { user: number, rec: any } } = {} -- galleries whose owners aren't here, best first
local top: { any } = {} -- the week's best, for the board
local units: { any } = Gallery.fill({}, {}, #Gallery.HOUSE)

local store: DataStore?, week: OrderedDataStore?, weekN = nil, nil, 0
pcall(function()
	store = DataStoreService:GetDataStore("Galleries_v1")
end)
local function weekStore(): OrderedDataStore?
	local n = Gallery.week(os.time())
	if n ~= weekN then
		week, weekN = nil, n
		pcall(function()
			week = DataStoreService:GetOrderedDataStore("GalleryPaws_v1", "week" .. n)
		end)
	end
	return week
end

local out = Instance.new("StringValue")
out.Name = "Galleries"
out.Value = "{}"

---------------------------------------------------------------- who stands where
local function assign()
	local live, users = {}, {}
	for _, h in homes do
		if h.unit and h.rec then
			live[h.unit] = h.player.UserId
		end
	end
	for _, a in away do
		table.insert(users, a.user)
	end
	units = Gallery.fill(live, users, #Gallery.HOUSE)
end
local function freeUnit(): number?
	for _, kind in { "free", "house", "away" } do
		for i, u in units do
			if u.kind == kind then
				return i
			end
		end
	end
	return nil
end
local function recOf(u: any): any?
	if u.kind == "live" then
		for _, h in homes do
			if h.player.UserId == u.of then
				return h.rec
			end
		end
	elseif u.kind == "away" then
		for _, a in away do
			if a.user == u.of then
				return a.rec
			end
		end
	end
	return nil
end
local function itemsOf(rec: any, want: (any) -> any): { any }
	local list = {}
	for n, i in rec.items do
		if i.card then
			table.insert(list, { n = n, card = i.card })
		else
			local info = api.infoOf(i.id)
			if info then
				local b = want(info)
				b.n = n
				table.insert(list, b)
			end
		end
	end
	return list
end

-- called inside the server's own publish, so the models we want are kept
function Galleries.publish(want: (any) -> any)
	assign()
	local list = {}
	for i, u in units do
		local rec = recOf(u)
		if u.kind == "house" then
			list[i] = { kind = "house", of = u.of }
		elseif rec then
			list[i] = { kind = u.kind, user = u.of, name = rec.name, title = rec.title, theme = rec.theme, layout = rec.layout, paws = rec.paws,
				game = rec.placeName, place = rec.place, items = itemsOf(rec, want) }
		else
			list[i] = { kind = "free" }
		end
	end
	out.Value = HttpService:JSONEncode({ units = list, top = top })
end

---------------------------------------------------------------- saving
local function save(h: Home)
	local rec = h.rec
	if not store or not rec or not h.dirty or not rec.claimed then
		return
	end
	h.dirty, h.saved = false, os.clock()
	rec.at = os.time()
	local mine = table.clone(rec)
	local ok, new = pcall(function()
		return (store :: DataStore):UpdateAsync("u_" .. h.player.UserId, function(old)
			return Gallery.merge(old, mine), { h.player.UserId }
		end)
	end)
	if not ok then
		h.dirty = true
		warn("[Galleries] save: " .. tostring(new))
		return
	end
	if type(new) == "table" and type(new.paws) == "number" then
		rec.paws = math.max(rec.paws, new.paws)
	end
	if #rec.items > 0 and not h.listed then
		h.listed = pcall(function()
			(store :: DataStore):UpdateAsync("recent", function(old)
				return Gallery.remember(old, h.player.UserId)
			end)
		end)
	end
end

local cache: { [number]: { rec: any, at: number } } = {}
local function readAway()
	local s = store
	if not s then
		return
	end
	local order, hidden, best = {}, {}, {}
	pcall(function()
		for _, u in s:GetAsync("hidden") or {} do -- galleries we've taken down
			hidden[u] = true
		end
	end)
	local w = weekStore()
	if w then
		pcall(function()
			for _, e in w:GetSortedAsync(false, 12):GetCurrentPage() do
				local user = tonumber(e.key)
				if user and not hidden[user] then
					table.insert(order, user)
					table.insert(best, { user = user, paws = e.value })
				end
			end
		end)
	end
	pcall(function()
		for _, u in s:GetAsync("recent") or {} do
			if not hidden[u] and not table.find(order, u) then
				table.insert(order, u)
			end
		end
	end)
	local list, names = {}, {}
	for i, user in order do
		if i > 24 or #list >= Gallery.UNITS + 4 then
			break
		end
		local c = cache[user]
		if not c or os.clock() - c.at > 600 then
			local ok, old = pcall(s.GetAsync, s, "u_" .. user)
			if ok then
				c = { rec = Gallery.clean(old, "A visitor"), at = os.clock() }
				cache[user] = c
			end
		end
		if c then
			names[user] = c.rec
			if #c.rec.items > 0 then
				table.insert(list, { user = user, rec = c.rec })
			end
		end
	end
	away, top = list, {}
	for _, b in best do
		local rec = names[b.user]
		if rec and #top < 5 then
			table.insert(top, { name = if rec.title ~= "" then rec.title else rec.name, paws = b.paws })
		end
	end
	api.changed()
end

---------------------------------------------------------------- coming and going
local function load(h: Home): boolean
	local p, s = h.player, store
	local old, given = nil, nil
	if s then
		local ok = pcall(function()
			old = s:GetAsync("u_" .. p.UserId)
			given = s:GetAsync("g_" .. p.UserId)
		end)
		if not ok then
			return false -- never start from an empty gallery because a read failed: it would be saved over the real one
		end
	end
	local rec = Gallery.clean(old, p.DisplayName)
	rec.name = p.DisplayName
	h.given = if type(given) == "table" then given else {}
	h.new = math.max(0, rec.paws - rec.seen)
	h.rec = rec
	return true
end
function Galleries.join(p: Player)
	if homes[p] then
		return
	end
	local h: Home = { player = p, given = {}, dirty = false, saved = 0, listed = false, new = 0 }
	homes[p] = h
	while homes[p] == h and not load(h) do
		task.wait(8)
	end
	if homes[p] ~= h then
		return
	end
	if h.rec.claimed then
		h.unit = freeUnit()
	end
	assign()
	p:SetAttribute("Gallery", h.unit or 0)
	api.changed()
end
function Galleries.leave(p: Player)
	local h = homes[p]
	homes[p] = nil
	if h then
		if h.rec and #h.rec.items > 0 then
			-- it stays open: straight into the galleries whose owners are away
			cache[p.UserId] = { rec = h.rec, at = os.clock() }
			for i, a in away do
				if a.user == p.UserId then
					table.remove(away, i)
					break
				end
			end
			table.insert(away, 1, { user = p.UserId, rec = h.rec })
		end
		save(h)
	end
end

---------------------------------------------------------------- what a device may ask for
local OPS: { [string]: (Player, any, any) -> any } = {}
Galleries.OPS = OPS

local LOADING = { why = "Your gallery is still loading. Try again in a moment." }
local function mine(h: Home): any
	local r = h.rec
	return { ok = true, unit = h.unit, title = r.title, theme = r.theme, layout = r.layout, paws = r.paws, gave = r.gave, new = h.new,
		game = r.placeName, place = r.place, items = itemsOf(r, function(i) return api.brief(i) end) }
end
local function touched(h: Home): any
	h.dirty = true
	api.changed()
	return mine(h)
end
local function own(p: Player): (Home?, any)
	local h = homes[p]
	if not h or not h.rec then
		return nil, LOADING
	elseif not h.unit then
		return nil, { why = "Claim a gallery first." }
	end
	return h, nil
end
-- text other people will read: only ever kept the way Roblox's filter gave it back
function Galleries.filter(p: Player, s: string): string?
	local ok, r = pcall(function()
		return TextService:FilterStringAsync(s, p.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		warn("[Galleries] filter: " .. tostring(r))
	end
	return if ok then r else nil
end

function OPS.gallery(p)
	local h = homes[p]
	if not h or not h.rec then
		return LOADING
	end
	local r = mine(h)
	if h.unit and h.new > 0 then
		h.new, h.rec.seen, h.dirty = 0, h.rec.paws, true
	end
	return r
end

function OPS.claim(p, _s, req)
	local h = homes[p]
	if not h or not h.rec then
		return LOADING
	end
	if not h.unit then
		assign()
		local want = req.unit
		local u = if type(want) == "number" then units[want] else nil
		h.unit = if u and u.kind == "free" then want else freeUnit()
		if not h.unit then
			return { why = "Every shop is taken right now." }
		end
		h.rec.claimed = true
		assign()
		p:SetAttribute("Gallery", h.unit)
	end
	return touched(h)
end

function OPS.hang(p, s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	local items = h.rec.items
	if #items >= Gallery.ITEMS then
		return { why = ("A gallery holds %d pets. Take one out first."):format(Gallery.ITEMS) }
	end
	for _, i in items do
		if i.id == req.id then
			return { why = "That one's already in your gallery." }
		end
	end
	local info, why = api.canShow(p, s, req.id)
	if not info then
		return { why = why }
	end
	if #items >= Gallery.ITEMS then -- the check above waited on Roblox
		return { why = "Your gallery is full." }
	end
	table.insert(items, { id = info.id })
	return touched(h)
end

function OPS.hangCard(p, _s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	if #h.rec.items >= Gallery.ITEMS then
		return { why = ("A gallery holds %d pets. Take one out first."):format(Gallery.ITEMS) }
	end
	if type(req.text) ~= "string" or #req.text > 8000 then
		return { why = "That card is too long." }
	end
	local ok, card = pcall(decode, req.text)
	if not ok or type(card) ~= "table" or #OPC.check(card) > 0 then
		return { why = "That card doesn't pass the checker yet." }
	end
	local slim = Gallery.slim(card)
	local words = Galleries.filter(p, slim.name .. "\n" .. slim.species .. "\n" .. (slim.by or ""))
	local lines = if words then string.split(words, "\n") else {}
	if not words then
		return { why = "Roblox's text filter didn't answer. Try again." }
	elseif string.find(lines[1] or "", "#", 1, true) or string.find(lines[2] or "", "#", 1, true) or #lines < 2 then
		return { why = "Roblox's text filter won't let us show that name." }
	end
	slim.name, slim.species = lines[1], lines[2]
	slim.by = if lines[3] and not string.find(lines[3], "#", 1, true) then lines[3] else nil
	slim.id = nil
	if #h.rec.items >= Gallery.ITEMS then
		return { why = "Your gallery is full." }
	end
	table.insert(h.rec.items, { card = slim })
	return touched(h)
end

function OPS.unhang(p, _s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	if type(req.n) ~= "number" or not h.rec.items[req.n] then
		return { why = "That one's gone already." }
	end
	table.remove(h.rec.items, req.n)
	return touched(h)
end
-- the first pad is the biggest
function OPS.star(p, _s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	if type(req.n) ~= "number" or not h.rec.items[req.n] then
		return { why = "That one's gone already." }
	end
	table.insert(h.rec.items, 1, table.remove(h.rec.items, req.n))
	return touched(h)
end

function OPS.look(p, _s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	if req.theme ~= nil then
		if not Gallery.unlocked(h.rec, req.theme) then
			return { why = if type(req.theme) == "number" and Gallery.THEMES[req.theme] then Gallery.needText(req.theme) .. " to open that look." else "No such look." }
		end
		h.rec.theme = req.theme
	end
	if req.layout ~= nil then
		if type(req.layout) ~= "number" or not Gallery.LAYOUTS[req.layout] then
			return { why = "No such layout." }
		end
		h.rec.layout = req.layout
	end
	return touched(h)
end

function OPS.title(p, _s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	local s = if type(req.text) == "string" and #req.text <= 200 and utf8.len(req.text) then req.text else ""
	s = string.gsub(string.gsub(s, "%s+", " "), "^ *(.-) *$", "%1")
	if (utf8.len(s) or 0) > Gallery.TITLE then
		return { why = ("Keep it to %d letters."):format(Gallery.TITLE) }
	end
	if s ~= "" then
		local f = Galleries.filter(p, s)
		if not f then
			return { why = "Roblox's text filter didn't answer. Try again." }
		elseif f ~= s then
			return { why = "Roblox's text filter won't let us show that name." }
		end
	end
	h.rec.title = s
	return touched(h)
end

-- a door to a game you made
function OPS.game(p, _s, req)
	local h, no = own(p)
	if not h then
		return no
	end
	if req.text == nil then
		h.rec.place, h.rec.placeName = nil, nil
		return touched(h)
	end
	local id = Gallery.placeIn(req.text)
	if not id then
		return { why = "Paste the link to your game's page." }
	end
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, Enum.InfoType.Asset)
	if not ok or type(info) ~= "table" or info.AssetTypeId ~= 9 then
		return { why = "We couldn't find that game." }
	end
	local by = info.Creator or {}
	if not api.made(p, { group = by.CreatorType == "Group", byId = by.CreatorTargetId or 0 }) then
		return { why = "You can only link a game you made." }
	end
	h.rec.place, h.rec.placeName = id, info.Name
	return touched(h)
end
function OPS.play(p, _s, req)
	local u = units[if type(req.unit) == "number" then req.unit else 0]
	local rec = u and recOf(u)
	local place = if u and u.kind == "house" then api.ourGame() else rec and rec.place
	if not place then
		return { why = "There's no game to visit here." }
	end
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, place, { p })
	if not ok then
		warn("[Galleries] teleport: " .. tostring(err))
		return { why = "Couldn't open that game. Try again." }
	end
	return { ok = true }
end

-- a paw for someone's gallery: once each, for good
function OPS.paw(p, _s, req)
	local h = homes[p]
	if not h or not h.rec then
		return LOADING
	end
	local u = units[if type(req.unit) == "number" then req.unit else 0]
	local rec = u and recOf(u)
	if not u or not rec then
		return { why = "Nobody's home." }
	elseif u.of == p.UserId then
		return { why = "That one's yours." }
	end
	local key = tostring(u.of)
	if h.given[key] then
		return { why = "You've already given this gallery a paw." }
	end
	local s = store
	if s then
		local fresh = false
		local ok = pcall(function()
			s:UpdateAsync("g_" .. p.UserId, function(old)
				local g = if type(old) == "table" then old else {}
				local n = 0
				for _ in g do
					n += 1
				end
				fresh = not g[key] and n < Gallery.GIVES
				if not fresh then
					return nil
				end
				g[key] = true
				return g, { p.UserId }
			end)
		end)
		if not ok then
			return { why = "That didn't go through. Try again." }
		elseif not fresh then
			h.given[key] = true
			return { why = "You've already given this gallery a paw." }
		end
		task.spawn(pcall, function()
			s:UpdateAsync("u_" .. key, function(old)
				local r = if type(old) == "table" then old else {}
				r.paws = (r.paws or 0) + 1
				return r, { u.of }
			end)
			local w = weekStore()
			if w then
				w:IncrementAsync(key, 1)
			end
		end)
	end
	h.given[key] = true
	rec.paws += 1
	h.rec.gave += 1
	h.dirty = true
	api.changed()
	return { ok = true, gave = h.rec.gave, name = rec.name }
end

---------------------------------------------------------------- go
function Galleries.start(given: any, live: Instance)
	api = given
	out.Parent = live
	task.spawn(function()
		while true do
			readAway()
			for _ = 1, 15 do
				task.wait(20)
				for _, h in homes do
					if h.dirty then
						task.spawn(save, h)
					end
				end
			end
		end
	end)
	game:BindToClose(function()
		local n = 0
		for _, h in homes do
			n += 1
			task.spawn(function()
				save(h)
				n -= 1
			end)
		end
		local t = os.clock()
		while n > 0 and os.clock() - t < 20 do
			task.wait(0.1)
		end
	end)
end
Galleries.homes, Galleries.save, Galleries.readAway = homes, save, readAway -- for the test on a real server

return Galleries

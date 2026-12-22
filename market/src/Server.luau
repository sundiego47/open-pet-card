-- Open Pet Market, the server: who shows which pet, the rented kiosks, purchases and the way out to other games.
-- It only decides and publishes: Live.State (JSON) says what stands where, Live.Items holds one model per avatar item,
-- and each player's own device puts them on the plinths (Market.client).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local shared = ReplicatedStorage:WaitForChild("OpenPetMarket")
local Plan = require(shared.Plan)
local Pets = require(shared.Pets)
local Rental = require(shared.Rental)
local OPC = require(shared.OPC)
local Galleries = require(script.Parent.Galleries)

local REGISTRY = "https://raw.githubusercontent.com/sundiego47/open-pet-card/main/market/registry.json"
local BOOK, TOPIC = "Kiosks_v1", "KiosksChanged"

local live = Instance.new("Folder")
live.Name = "Live"
local state = Instance.new("StringValue")
state.Name = "State"
state.Value = "{}"
state.Parent = live
local models = Instance.new("Folder")
models.Name = "Items"
models.Parent = live
local pets = Instance.new("StringValue")
pets.Name = "Pets"
pets.Parent = live
local call = Instance.new("RemoteFunction")
call.Name = "Call"
call.Parent = live

---------------------------------------------------------------- the registry (market/registry.json)
local baked = HttpService:JSONDecode(shared.Registry.Value)
local registry = baked
-- the collection's cards and the shelf can change without a publish; the doors to other games can't
local function readRegistry()
	if RunService:IsStudio() and not HttpService.HttpEnabled then
		return
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(HttpService:GetAsync(REGISTRY))
	end)
	if not ok or type(data) ~= "table" or type(data.pets) ~= "table" or type(data.shelf) ~= "table" then
		return
	end
	registry = { pets = data.pets, shelf = data.shelf, games = baked.games }
end
local function publishPets()
	local good = {}
	for _, p in registry.pets do
		if type(p) == "table" and type(p.card) == "table" and #good < 200 and #OPC.check(p.card) == 0 then
			table.insert(good, { card = p.card, look = p.look })
		end
	end
	pets.Value = HttpService:JSONEncode(good)
end

---------------------------------------------------------------- avatar items: what they are, and their models
type Info = { id: number, name: string, by: string, byId: number, group: boolean, price: number?, sale: boolean, kind: number, pet: number }
local infos: { [number]: { info: Info?, at: number } } = {}
local function infoOf(id: number): Info?
	local c = infos[id]
	if c and os.clock() - c.at < (if c.info then 600 else 20) then
		return c.info
	end
	local ok, p = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, Enum.InfoType.Asset)
	local info: Info? = nil
	if ok and type(p) == "table" and type(p.Name) == "string" then
		local by = p.Creator or {}
		info = { id = id, name = p.Name, by = by.Name or "?", byId = by.CreatorTargetId or 0, group = by.CreatorType == "Group",
			price = p.PriceInRobux, sale = p.IsForSale == true, kind = p.AssetTypeId or 0, pet = Pets.score(p.Name, p.AssetTypeId) }
	end
	infos[id] = { info = info, at = os.clock() }
	return info
end
-- what a device needs to know about an item
local function brief(i: Info): any
	return { id = i.id, name = i.name, by = i.by, price = if i.sale then i.price or 0 else nil, sale = i.sale, pet = i.pet }
end

local ACCESSORY = { [8] = Enum.AccessoryType.Hat, [42] = Enum.AccessoryType.Face, [43] = Enum.AccessoryType.Neck, [44] = Enum.AccessoryType.Shoulder,
	[45] = Enum.AccessoryType.Front, [46] = Enum.AccessoryType.Back, [47] = Enum.AccessoryType.Waist }
local making: { [number]: boolean } = {}
-- the item as a small anchored model in Live.Items. Roblox puts it on a blank avatar for us; we take it off again
local function modelOf(id: number)
	if making[id] or models:FindFirstChild(tostring(id)) then
		return
	end
	local info = infoOf(id)
	local kind = info and ACCESSORY[info.kind]
	if not info or not kind then
		return
	end
	making[id] = true
	local ok, err = pcall(function()
		local d = Instance.new("HumanoidDescription")
		d:SetAccessories({ { AssetId = id, AccessoryType = kind, IsLayered = false } }, true)
		local body = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		local acc = body:FindFirstChildWhichIsA("Accessory")
		local handle = acc and acc:FindFirstChild("Handle")
		assert(handle and handle:IsA("BasePart"), "no accessory came back")
		local sits = handle:FindFirstChildWhichIsA("Attachment")
		local m = Instance.new("Model")
		m.Name = tostring(id)
		for _, c in handle:GetDescendants() do
			if c:IsA("JointInstance") or c:IsA("WeldConstraint") or c:IsA("Attachment") or c:IsA("LuaSourceContainer") or c:IsA("Sound") then
				c:Destroy()
			end
		end
		handle.Anchored, handle.CanCollide, handle.CanTouch, handle.CanQuery = true, false, false, false
		-- stand it the way it sits on an avatar (up is up, -Z is where the avatar looks), whatever way its mesh was made
		handle.CFrame = if sits then sits.CFrame:Inverse().Rotation else CFrame.identity
		handle.PivotOffset = CFrame.identity
		handle.Parent = m
		m.WorldPivot = CFrame.new(handle.Position)
		m:SetAttribute("Back", info.kind == 46) -- made to be seen from behind
		m.Parent = models
		body:Destroy()
	end)
	making[id] = nil
	if not ok then
		warn(("[Market] item %d: %s"):format(id, tostring(err)))
	end
end

---------------------------------------------------------------- visitors
type Seat = { player: Player, slot: number, worn: { Info }, show: Info?, draft: { Info } }
local seats: { [Player]: Seat } = {}

local open: { any } = {} -- the rented kiosks
local function publish()
	local out = { visitors = {}, kiosks = {}, shelf = {}, games = registry.games }
	local used: { [string]: boolean } = {}
	local function want(i: Info): any
		used[tostring(i.id)] = true
		task.spawn(modelOf, i.id)
		return brief(i)
	end
	for _, s in seats do
		table.insert(out.visitors, { slot = s.slot, user = s.player.UserId, name = s.player.DisplayName, item = if s.show then want(s.show) else nil })
		for _, i in s.draft do
			want(i) -- the model is here for them; only their own device is told about it (OPS.kiosk)
		end
	end
	for i, k in Rental.upNow(open, os.time()) do
		local items = {}
		for _, id in k.items do
			local info = infoOf(id)
			if info and info.sale then
				table.insert(items, want(info))
			end
		end
		if #items > 0 then
			table.insert(out.kiosks, { slot = i, user = k.user, name = k.name, hue = k.hue, items = items })
		end
	end
	for i, id in registry.shelf do
		local info = if i <= #Plan.store and type(id) == "number" then infoOf(id) else nil
		if info then
			table.insert(out.shelf, want(info))
		end
	end
	Galleries.publish(want)
	state.Value = HttpService:JSONEncode(out)
	for _, m in models:GetChildren() do
		if not used[m.Name] then
			m:Destroy()
		end
	end
end
local dirty = false
local function changed()
	if dirty then
		return
	end
	dirty = true
	task.delay(0.3, function()
		dirty = false
		publish()
	end)
end

local function readWorn(s: Seat)
	local ch = s.player.Character or s.player.CharacterAdded:Wait()
	local hum = ch:WaitForChild("Humanoid", 15)
	if not s.player:HasAppearanceLoaded() then
		local t = os.clock()
		repeat
			task.wait(0.2)
		until s.player:HasAppearanceLoaded() or os.clock() - t > 20 or not s.player.Parent
	end
	local ok, list = pcall(function()
		return (hum :: Humanoid):GetAppliedDescription():GetAccessories(true) -- true = the rigid ones too: that's what pets are
	end)
	local worn = {}
	for _, a in if ok then list else {} do
		if a.IsLayered then
			continue
		end
		local info = infoOf(a.AssetId)
		if info and ACCESSORY[info.kind] then
			table.insert(worn, info)
		end
	end
	s.worn = Pets.sort(worn)
	-- a pet you walk in with goes straight on your plinth
	if not s.show and s.worn[1] and s.worn[1].pet > 0 then
		s.show = s.worn[1]
	end
end

local function join(p: Player)
	if seats[p] then
		return
	end
	local taken = {}
	for _, s in seats do
		taken[s.slot] = true
	end
	local slot = 1
	while taken[slot] do
		slot += 1
	end
	local s: Seat = { player = p, slot = slot, worn = {}, show = nil, draft = {} }
	seats[p] = s
	changed()
	task.spawn(function()
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, p)
		p:SetAttribute("Ads", ok and policy.AreAdsAllowed == true)
	end)
	task.spawn(Galleries.join, p)
	readWorn(s)
	if seats[p] == s then
		p:SetAttribute("Ready", true)
		changed()
	end
end

---------------------------------------------------------------- kiosks
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore(BOOK)
end)
local function readBook()
	if not store then
		return
	end
	local ok, book = pcall(store.GetAsync, store, "book")
	if ok then
		open = Rental.open(book or {}, os.time())
		changed()
	end
end
local function writeBook(fn: (any) -> any): (boolean, any)
	if not store then
		return false, nil
	end
	local ok, book = pcall(function()
		return (store :: DataStore):UpdateAsync("book", function(old)
			return fn(Rental.prune(old or {}, os.time()))
		end)
	end)
	if ok then
		open = Rental.open(book or {}, os.time())
		changed()
		task.spawn(pcall, MessagingService.PublishAsync, MessagingService, TOPIC, "")
	else
		warn("[Market] kiosks: " .. tostring(book))
	end
	return ok, book
end
local function onReceipt(receipt: any): Enum.ProductPurchaseDecision
	if Rental.PRODUCT == 0 or receipt.ProductId ~= Rental.PRODUCT then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local p = Players:GetPlayerByUserId(receipt.PlayerId)
	local ok = writeBook(function(book)
		local r = book[tostring(receipt.PlayerId)]
		return (Rental.pay(book, receipt.PlayerId, if p then p.DisplayName else r and r.name or "Creator", receipt.PurchaseId, os.time()))
	end)
	return if ok then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
end
MarketplaceService.ProcessReceipt = onReceipt

-- only your own creations: yours, or your group's when you own it
local function made(p: Player, i: Info): boolean
	if not i.group then
		return i.byId == p.UserId
	end
	local ok, rank = pcall(p.GetRankInGroupAsync, p, i.byId)
	return ok and rank == 255
end

-- may this visitor put this item on show? Something they're wearing, own or made
local function canShow(p: Player, s: Seat, id: any): (Info?, string?)
	if type(id) ~= "number" or id % 1 ~= 0 or id <= 0 then
		return nil, "That isn't an item."
	end
	local info = infoOf(id)
	if not info or not ACCESSORY[info.kind] then
		return nil, "Only avatar accessories fit on a plinth."
	end
	for _, w in s.worn do
		if w.id == id then
			return info, nil
		end
	end
	local ok, owns = pcall(MarketplaceService.PlayerOwnsAssetAsync, MarketplaceService, p, id)
	if (ok and owns == true) or made(p, info) then
		return info, nil
	end
	return nil, "You don't own that one yet."
end

---------------------------------------------------------------- what a device may ask for
local OPS: { [string]: (Player, Seat, any) -> any } = {}

function OPS.mine(_p, s)
	local out = {}
	for _, i in s.worn do
		table.insert(out, brief(i))
	end
	return { items = out, showing = if s.show then s.show.id else nil }
end

-- put a pet on your plinth: something you're wearing, or something you own
function OPS.show(p, s, req)
	if req.id == nil then
		s.show = nil
		changed()
		return { ok = true }
	end
	local info, why = canShow(p, s, req.id)
	if not info then
		return { why = why }
	end
	s.show = info
	changed()
	return { ok = true }
end

-- your kiosk: the draft only you see, whether everyone sees it, and how long is paid for
local function kioskOf(s: Seat, r: any): any
	local d = r and r.draft or { items = {}, hue = 1 }
	local items = {}
	s.draft = {}
	for _, id in d.items do
		local info = infoOf(id)
		if info then
			table.insert(s.draft, info)
			table.insert(items, brief(info))
		end
	end
	changed()
	return { ok = true, till = r and r.till or 0, live = r ~= nil and r.live == true and (r.till or 0) > os.time(), items = items, hue = d.hue }
end
function OPS.kiosk(p, s)
	if not store then
		return kioskOf(s, nil)
	end
	local ok, book = pcall(store.GetAsync, store, "book")
	if not ok then
		return { why = "Couldn't read your kiosk. Try again in a minute." }
	end
	return kioskOf(s, book and book[tostring(p.UserId)])
end

-- save the draft. everyone = true also opens it to everyone (paying first if no time is left); false = only you again
function OPS.stock(p, s, req)
	if type(req.items) ~= "table" or #req.items == 0 or #req.items > Rental.ITEMS then
		return { why = ("Pick 1 to %d of your pets."):format(Rental.ITEMS) }
	end
	local items = {}
	for _, id in req.items do
		local info = if type(id) == "number" and id % 1 == 0 and id > 0 then infoOf(id) else nil
		if not info or not ACCESSORY[info.kind] then
			return { why = "Kiosks sell avatar accessories." }
		elseif not made(p, info) then
			return { why = info.name .. " isn't one of your creations." }
		elseif req.everyone == true and not info.sale then
			return { why = info.name .. " isn't on sale yet. Put it on sale, or keep the kiosk to yourself." }
		elseif not table.find(items, info.id) then
			table.insert(items, info.id)
		end
	end
	local ok, book = writeBook(function(b)
		b = Rental.stock(b, p.UserId, p.DisplayName, items, if type(req.hue) == "number" then req.hue else 1, os.time())
		if type(req.everyone) == "boolean" then
			b = Rental.show(b, p.UserId, req.everyone, os.time())
		end
		return b
	end)
	if not ok then
		return { why = "Couldn't save your kiosk. Try again in a minute." }
	end
	local out = kioskOf(s, book[tostring(p.UserId)])
	if (req.everyone == true and not out.live) or req.more == true then
		if Rental.PRODUCT == 0 then
			out.note = "Kiosks aren't for rent yet. Yours is saved, just for you."
		else
			out.note = "Finish in the Roblox window."
			MarketplaceService:PromptProductPurchase(p, Rental.PRODUCT)
		end
	end
	return out
end

function OPS.visit(p, _s, req)
	local g = registry.games[tonumber(req.i) or 0]
	if not g then
		return { why = "That door is closed." }
	end
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, g.placeId, { p })
	if not ok then
		warn("[Market] teleport: " .. tostring(err))
		return { why = "Couldn't open that door. Try again." }
	end
	return { ok = true }
end

for name, f in Galleries.OPS do
	OPS[name] = f
end

local busy: { [Player]: boolean } = {}
local last: { [Player]: number } = {}
local function handle(p: Player, op: any, req: any): any
	local f, s = OPS[op], seats[p]
	if not f or not s then
		return { why = "Still loading. Try again in a moment." }
	end
	if busy[p] or os.clock() - (last[p] or 0) < 0.25 then
		return { why = "One moment." }
	end
	busy[p], last[p] = true, os.clock()
	local ok, res = pcall(f, p, s, if type(req) == "table" then req else {})
	busy[p] = nil
	if not ok then
		warn("[Market] " .. tostring(op) .. ": " .. tostring(res))
		return { why = "Something went wrong. Try again." }
	end
	return res
end
call.OnServerInvoke = handle

---------------------------------------------------------------- go
Galleries.start({ infoOf = infoOf, brief = brief, made = made, canShow = canShow, changed = changed, ourGame = function() return registry.games[1] and registry.games[1].placeId end }, live)
live.Parent = shared
publishPets()
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p)
	seats[p], busy[p], last[p] = nil, nil, nil
	task.spawn(Galleries.leave, p)
	changed()
end)
for _, p in Players:GetPlayers() do
	task.spawn(join, p)
end
changed()
task.spawn(pcall, MessagingService.SubscribeAsync, MessagingService, TOPIC, function()
	task.wait(math.random() * 4)
	readBook()
end)
task.spawn(function()
	readRegistry()
	publishPets()
	readBook()
	local n = 0
	while true do
		task.wait(60)
		n += 1
		if n % 10 == 0 then
			readRegistry()
			publishPets()
			readBook()
		else
			changed() -- kiosks take turns
		end
	end
end)

return { handle = handle, join = join, publish = publish, onReceipt = onReceipt } -- for market/test

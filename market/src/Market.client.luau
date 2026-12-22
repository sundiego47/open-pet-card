-- Open Pet Market, on each device: puts the pets on the plinths, moves the ones near you, and draws the panels.
local AvatarEditorService = game:GetService("AvatarEditorService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("OpenPetMarket")
local Plan = require(shared:WaitForChild("Plan"))
local Pets = require(shared:WaitForChild("Pets"))
local Rental = require(shared:WaitForChild("Rental"))
local OPC = require(shared:WaitForChild("OPC"))
local decode = require(shared:WaitForChild("Json"))
local Stage = require(shared:WaitForChild("Stage"))
local live = shared:WaitForChild("Live")
local call = live:WaitForChild("Call") :: RemoteFunction
local models = live:WaitForChild("Items")
local room = workspace:WaitForChild("Market")

local INK, CREAM, MINT, PINK, MUTED = Plan.INK, Plan.CREAM, Plan.MINT, Plan.PINK, Plan.MUTED
local PANEL, RAISED = Color3.fromRGB(20, 26, 46), Color3.fromRGB(42, 50, 80)

local function ask(op: string, req: any?): any
	local ok, res = pcall(call.InvokeServer, call, op, req)
	return if ok and type(res) == "table" then res else { why = "No answer. Try again." }
end

---------------------------------------------------------------- small UI kit
local function make(class: string, props: any, parent: Instance?): any
	local g = Instance.new(class)
	for k, v in props do
		g[k] = v
	end
	g.Parent = parent
	return g
end
local function round(g: Instance, r: number)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, g)
end
local function text(parent: Instance, s: string, size: number, color: Color3?, props: any?): TextLabel
	local t = make("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = Enum.Font.GothamMedium,
		Text = s, TextSize = size, TextColor3 = color or CREAM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }, nil)
	for k, v in props or {} do
		t[k] = v
	end
	t.Parent = parent
	return t
end
local function button(parent: Instance, s: string, color: Color3, ink: Color3, props: any, fn: () -> ()): TextButton
	local b = make("TextButton", { BackgroundColor3 = color, TextColor3 = ink, Font = Enum.Font.GothamBold, TextSize = 16, Text = s, AutoButtonColor = true, Size = UDim2.new(1, 0, 0, 44) }, nil)
	for k, v in props do
		b[k] = v
	end
	round(b, 12)
	b.Parent = parent
	b.Activated:Connect(fn)
	return b
end
local function thumb(id: number): string
	return ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(id)
end
local function priceText(item: any): string
	if not item.sale then
		return "Not for sale"
	end
	return if (item.price or 0) == 0 then "Free" else tostring(item.price) .. " Robux"
end

local gui = make("ScreenGui", { Name = "Market", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, DisplayOrder = 5 }, nil)
local toastLabel: TextLabel = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(0, 38), AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = INK, BackgroundTransparency = 0.1, TextColor3 = CREAM, Font = Enum.Font.GothamBold, TextSize = 16, Visible = false, ZIndex = 20 }, gui)
round(toastLabel, 19)
make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }, toastLabel)
local toastN = 0
local function toast(s: string)
	toastN += 1
	local n = toastN
	toastLabel.Text, toastLabel.Visible = s, true
	task.delay(3.5, function()
		if toastN == n then
			toastLabel.Visible = false
		end
	end)
end

-- one panel at a time, over the middle; tap outside it or the cross to close
local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.55, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 8 }, gui)
local panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.94, 0, 0.9, 0), BackgroundColor3 = PANEL, Active = true, Visible = false, ZIndex = 9 }, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(620, 520) }, panel)
round(panel, 20)
make("UIStroke", { Color = MINT, Thickness = 1.5, Transparency = 0.35 }, panel)
local head = text(panel, "", 24, CREAM, { Font = Enum.Font.FredokaOne, Position = UDim2.fromOffset(20, 13), Size = UDim2.new(1, -80, 0, 30), AutomaticSize = Enum.AutomaticSize.None, ZIndex = 10 })
local body: ScrollingFrame = make("ScrollingFrame", { Position = UDim2.fromOffset(18, 54), Size = UDim2.new(1, -36, 1, -68), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	ScrollBarImageColor3 = MUTED, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 10 }, panel)
local current: string? = nil
local cleanup: (() -> ())? = nil
local function close()
	current = nil
	shade.Visible, panel.Visible = false, false
	if cleanup then
		cleanup()
		cleanup = nil
	end
	body:ClearAllChildren()
end
local function openPanel(name: string, title: string): ScrollingFrame
	close()
	current = name
	head.Text = title
	body.CanvasPosition = Vector2.zero
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	make("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, body)
	shade.Visible, panel.Visible = true, true
	return body
end
shade.Activated:Connect(close)
button(panel, "✕", RAISED, CREAM, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(38, 38), ZIndex = 11 }, close)

-- a grid of item tiles. act(item) runs on a tap; mark(item) = is it picked
local function grid(parent: Instance, items: { any }, sub: (any) -> string, act: (any) -> (), mark: ((any) -> boolean)?): () -> ()
	local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, parent)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(126, 166), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
	local strokes = {}
	for n, item in items do
		local b = make("TextButton", { LayoutOrder = n, Text = "", BackgroundColor3 = RAISED, AutoButtonColor = true }, g)
		round(b, 14)
		strokes[item] = make("UIStroke", { Color = MINT, Thickness = 3, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		make("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(98, 98), Image = if item.tint then "" else thumb(item.id) }, b)
		if item.tint then -- a pet card: its coat
			round(make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.fromOffset(70, 70), BackgroundColor3 = Color3.fromHex(item.tint) }, b), 35)
		end
		text(b, item.name, 13, CREAM, { Position = UDim2.fromOffset(8, 104), Size = UDim2.new(1, -16, 0, 32), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top })
		text(b, sub(item), 13, MINT, { Position = UDim2.fromOffset(8, 141), Size = UDim2.new(1, -16, 0, 16), AutomaticSize = Enum.AutomaticSize.None, TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.GothamBold })
		b.Activated:Connect(function()
			act(item)
		end)
	end
	local function paint()
		for item, s in strokes do
			s.Enabled = mark ~= nil and mark(item)
		end
	end
	paint()
	return paint
end

---------------------------------------------------------------- the panels
local now: any = { visitors = {}, kiosks = {}, shelf = {}, games = {} } -- Live.State, decoded
local openChecker: (any?) -> ()
local openMine: () -> ()
local View: any = nil -- the galleries (GalleryView)

local function buy(item: any)
	if not item.sale then
		toast("The creator isn't selling this one right now.")
		return
	end
	MarketplaceService:PromptPurchase(player, item.id)
end

local function openItem(item: any, who: string?, ad: boolean?)
	local b = openPanel("item", item.name)
	local top = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 190) }, b)
	local pic = make("ImageLabel", { BackgroundColor3 = RAISED, Size = UDim2.fromOffset(186, 186), Image = ("rbxthumb://type=Asset&id=%d&w=420&h=420"):format(item.id) }, top)
	round(pic, 16)
	local side = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(204, 0), Size = UDim2.new(1, -204, 1, 0) }, top)
	make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, side)
	text(side, "Made by " .. item.by, 17, CREAM)
	if who then
		text(side, (if ad then "Sponsored by " else "Shown by ") .. who, 15, MUTED)
	end
	text(side, priceText(item), 24, MINT, { Font = Enum.Font.FredokaOne })
	text(side, "It's an avatar item: you wear it in every Roblox game.", 14, MUTED)
	button(b, if item.sale then "Get it" else "Not for sale", if item.sale then MINT else RAISED, if item.sale then INK else MUTED, {}, function()
		buy(item)
	end)
	button(b, "Make its pet card", RAISED, CREAM, {}, function()
		openChecker(item)
	end)
end

local TYPES = { Enum.AvatarAssetType.ShoulderAccessory, Enum.AvatarAssetType.BackAccessory, Enum.AvatarAssetType.FrontAccessory, Enum.AvatarAssetType.WaistAccessory,
	Enum.AvatarAssetType.NeckAccessory, Enum.AvatarAssetType.Hat }
local TYPE_ID = { ShoulderAccessory = 44, BackAccessory = 46, FrontAccessory = 45, WaistAccessory = 47, NeckAccessory = 43, Hat = 8 } :: { [string]: number }
local allowed = false
-- everything you own that could be a pet. Roblox asks you first
local function inventory(): { any }?
	if not allowed then
		AvatarEditorService:PromptAllowInventoryReadAccess()
		if AvatarEditorService.PromptAllowInventoryReadAccessCompleted:Wait() ~= Enum.AvatarPromptResult.Success then
			return nil
		end
		allowed = true
	end
	local out = {}
	local ok = pcall(function()
		local pages = AvatarEditorService:GetInventoryAsync(TYPES)
		for _ = 1, 6 do
			for _, a in pages:GetCurrentPage() do
				local kind = if typeof(a.AssetType) == "EnumItem" then a.AssetType.Name else tostring(a.AssetType)
				table.insert(out, { id = a.AssetId, name = a.Name, by = "", sale = false, pet = Pets.score(a.Name, TYPE_ID[kind]) })
			end
			if pages.IsFinished then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
	end)
	return if ok then Pets.sort(out) else {}
end

function openMine()
	local b = openPanel("mine", "Show your pet")
	local wait_ = text(b, "Looking at what you're wearing…", 16, MUTED)
	local res = ask("mine")
	if current ~= "mine" then
		return
	end
	wait_:Destroy()
	local showing = res.showing
	local paints = {}
	local function put(item: any)
		local r = ask("show", { id = item.id })
		if r.ok then
			showing = item.id
			for _, f in paints do
				f()
			end
			toast(item.name .. " is on your plinth")
		else
			toast(r.why)
		end
	end
	local function mark(item: any): boolean
		return item.id == showing
	end
	local function sub(item: any): string
		return if (item.pet or 0) > 0 then "Pet" else "Accessory"
	end
	if res.items and #res.items > 0 then
		text(b, "You're wearing these. Tap one to put it on your plinth.", 15, MUTED, { LayoutOrder = 1 })
		local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2 }, b)
		table.insert(paints, grid(holder, res.items, sub, put, mark))
	else
		text(b, res.why or "You aren't wearing any accessories. Pick a pet from your inventory, or find one in the market.", 15, MUTED, { LayoutOrder = 1 })
	end
	local pick: TextButton
	pick = button(b, "Pick from my inventory", MINT, INK, { LayoutOrder = 3 }, function()
		pick.Text = "Asking Roblox…"
		local list = inventory()
		if current ~= "mine" then
			return
		end
		pick.Text = "Pick from my inventory"
		if not list then
			toast("No problem. You can still show what you're wearing.")
			return
		end
		pick.Visible = false
		if #list == 0 then
			text(b, "No pets or accessories in there yet.", 15, MUTED, { LayoutOrder = 4 })
			return
		end
		text(b, "From your inventory, pets first:", 15, MUTED, { LayoutOrder = 4 })
		local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 5 }, b)
		table.insert(paints, grid(holder, list, sub, put, mark))
	end)
	button(b, "Clear my plinth", RAISED, CREAM, { LayoutOrder = 6 }, function()
		ask("show", {})
		showing = nil
		for _, f in paints do
			f()
		end
	end)
end

-- the avatar accessories you've made, on sale or not
local function creations(): { any }
	local out = {}
	local ok, err = pcall(function()
		local params = CatalogSearchParams.new()
		params.CreatorName = player.Name
		params.CreatorType = Enum.CreatorTypeFilter.User
		params.IncludeOffSale = true
		local pages = AvatarEditorService:SearchCatalogAsync(params)
		for _, a in pages:GetCurrentPage() do
			local kind = tostring(if typeof(a.AssetType) == "EnumItem" then a.AssetType.Name else a.AssetType)
			if TYPE_ID[kind] then
				table.insert(out, { id = a.Id, name = a.Name, by = player.Name, sale = a.Price ~= nil, price = a.Price, pet = Pets.score(a.Name, TYPE_ID[kind]) })
			end
		end
	end)
	if not ok then
		warn("[Market] catalog: " .. tostring(err))
	end
	return out
end

local openKiosk: () -> ()
local function openMarket()
	local b = openPanel("market", "The pet market")
	local seen, list = {}, {}
	local function add(item: any, who: string?, ad: boolean?)
		if item and item.sale and not seen[item.id] then
			seen[item.id] = { who = who, ad = ad }
			table.insert(list, item)
		end
	end
	if player:GetAttribute("Ads") == true then
		for _, k in now.kiosks do
			for _, i in k.items do
				add(i, k.name, true)
			end
		end
	end
	for _, v in now.visitors do
		add(v.item, v.name)
	end
	for _, i in now.shelf do
		add(i)
	end
	text(b, "Avatar pets on show right now. Buy one here and wear it in every Roblox game.", 15, MUTED)
	grid(b, list, function(i)
		return priceText(i) .. (if seen[i.id].ad then " · Ad" else "")
	end, function(i)
		openItem(i, seen[i.id].who, seen[i.id].ad)
	end)
	button(b, "Sell your pets here: set up a kiosk", PINK, INK, {}, function()
		openKiosk()
	end)
end

local myKiosk: any = nil -- your own kiosk's draft: this device shows it to you, nobody else gets it
local render: () -> ()
function openKiosk()
	local b = openPanel("kiosk", "Your kiosk")
	text(b, ("Set up a kiosk with up to %d of your own avatar pets. It's free while only you can see it. Open it to everyone for %d days when you like how it looks."):format(Rental.ITEMS, Rental.DAYS), 15, MUTED)
	local wait_ = text(b, "Finding your creations…", 16, CREAM)
	local mine = ask("kiosk")
	local list, seen = {}, {}
	local function add(i: any)
		if not seen[i.id] then
			seen[i.id] = true
			table.insert(list, i)
		end
	end
	for _, i in mine.items or {} do
		add(i)
	end
	for _, i in creations() do
		add(i)
	end
	if current ~= "kiosk" then
		return
	end
	wait_:Destroy()
	if mine.why then
		text(b, mine.why, 16, CREAM)
		return
	end
	if #list == 0 then
		text(b, "We couldn't find any avatar accessories made by you. Upload a pet to the Roblox Marketplace, then come back.", 16, CREAM)
		return
	end
	Pets.sort(list)
	local picked: { number } = {}
	for _, i in mine.items do
		table.insert(picked, i.id)
	end
	local paint: () -> ()
	paint = grid(b, list, function(i)
		return if i.sale then priceText(i) else "Off sale"
	end, function(i)
		local at = table.find(picked, i.id)
		if at then
			table.remove(picked, at)
		elseif #picked < Rental.ITEMS then
			table.insert(picked, i.id)
		else
			toast(("A kiosk holds %d pets."):format(Rental.ITEMS))
		end
		paint()
	end, function(i)
		return table.find(picked, i.id) ~= nil
	end)
	local hue = mine.hue or 1
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) }, b)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Center }, row)
	local dots = {}
	for n, hex in Rental.HUES do
		local d = button(row, "", Color3.fromHex(hex), INK, { Size = UDim2.fromOffset(40, 40) }, function()
			hue = n
			for k, s in dots do
				s.Enabled = k == n
			end
		end)
		dots[n] = make("UIStroke", { Color = CREAM, Thickness = 3, Enabled = n == hue, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
	end
	local price = Rental.PRICE
	if Rental.PRODUCT ~= 0 then
		pcall(function()
			price = MarketplaceService:GetProductInfoAsync(Rental.PRODUCT, Enum.InfoType.Product).PriceInRobux or price
		end)
		if current ~= "kiosk" then
			return
		end
	end
	local status = text(b, "", 16, MINT)
	local save, open_, more: TextButton, TextButton, TextButton
	local function draw()
		local left = math.ceil(((mine.till or 0) - os.time()) / 86400)
		status.Text = (if mine.live then "Open to everyone." else "Only you can see it.") .. (if left > 0 then (" %d paid days left."):format(left) else "")
		save.Text = if mine.live then "Update it for everyone" else "Save, just for me"
		open_.Text = if mine.live then "Back to only me" elseif left > 0 then "Open it to everyone" else ("Open it to everyone · %d days · %d Robux"):format(Rental.DAYS, price)
		more.Visible = left > 0
	end
	local function send(req: any, said: string)
		if #picked == 0 then
			toast("Pick a pet first.")
			return
		end
		req.items, req.hue = picked, hue
		local r = ask("stock", req)
		if r.ok then
			mine, myKiosk = r, r
			draw()
			render()
		end
		toast(if r.ok then r.note or said else r.why)
	end
	save = button(b, "", MINT, INK, {}, function()
		send({ everyone = if mine.live then true else nil }, if mine.live then "Updated for everyone" else "Saved. Your kiosk is on the right-hand wall, just for you.")
	end)
	open_ = button(b, "", PINK, INK, {}, function()
		send({ everyone = not mine.live }, if mine.live then "Only you can see it now" else "Your kiosk is open to everyone")
	end)
	more = button(b, ("Add %d days · %d Robux"):format(Rental.DAYS, price), RAISED, CREAM, {}, function()
		send({ more = true, everyone = if mine.live then true else nil }, "Finish in the Roblox window.")
	end)
	draw()
	text(b, "You keep Roblox's normal creator share on each sale. Open kiosks are paid placement and say so. When more than " .. Rental.KIOSKS .. " are open they take turns, with equal time. Paid days keep running while a kiosk is set to only you.", 13, MUTED)
end

-- a week was paid for (or not): read the kiosk again once the receipt is in
MarketplaceService.PromptProductPurchaseFinished:Connect(function(user, _product, bought)
	if user ~= player.UserId or not bought then
		return
	end
	task.wait(2.5)
	local r = ask("kiosk")
	if r.ok then
		myKiosk = r
		render()
		toast(if r.live then "Your kiosk is open to everyone" else "Thanks! Your days are added.")
	end
	if current == "kiosk" then
		openKiosk()
	end
end)

-- the pet checker: paste a card and get every problem in plain words, or have one made for an avatar pet
function openChecker(item: any?)
	local b = openPanel("checker", "The pet checker")
	text(b, "Paste an Open Pet Card and we'll check it against every rule. It's a free, open format: one small card any game can read a pet from.", 14, MUTED)
	local box: TextBox = make("TextBox", { Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = INK, TextColor3 = CREAM, PlaceholderText = "{ \"opc\": \"0.2\", … }", PlaceholderColor3 = MUTED, Text = "",
		Font = Enum.Font.RobotoMono, TextSize = 13, ClearTextOnFocus = false, MultiLine = true, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ClipsDescendants = true }, b)
	round(box, 12)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, box)
	local result: TextLabel
	local hang: TextButton
	local passed = ""
	local view: ViewportFrame = make("ViewportFrame", { Size = UDim2.new(1, 0, 0, 230), BackgroundColor3 = Color3.fromRGB(33, 40, 78), Visible = false, LayoutOrder = 5 }, b)
	round(view, 16)
	local stage: any = nil
	local beat: RBXScriptConnection? = nil
	cleanup = function()
		if beat then
			beat:Disconnect()
		end
	end
	local function check()
		view.Visible, hang.Visible = false, false
		local function say(s: string, good: boolean)
			result.Text, result.TextColor3 = s, if good then MINT else Color3.fromRGB(255, 170, 150)
		end
		if box.Text == "" then
			say("Paste a card first, or make one below.", false)
			return
		end
		local ok, data = pcall(decode, box.Text)
		if not ok then
			say("That isn't valid JSON. " .. (string.gsub(tostring(data), "^.-:%d+: ", "")), false)
			return
		end
		if type(data) == "table" and data.cards ~= nil then
			data = data.cards
		end
		local list = if OPC.isArray(data) then data else { data }
		if #list == 0 or #list > 500 then
			say("Check between 1 and 500 cards at a time.", false)
			return
		end
		local bad = OPC.checkAll(list)
		if #bad > 0 then
			say(("%d to fix:\n• "):format(#bad) .. table.concat(bad, "\n• ", 1, math.min(#bad, 12)), false)
			return
		end
		say(if #list == 1 then "✓ " .. list[1].name .. " passes every rule." else ("✓ All %d cards pass."):format(#list), true)
		if #list == 1 and View and View.canHang() then
			passed, hang.Visible = OPC.encode(list[1], "card"), true
		end
		view.Visible = true
		if not stage then
			stage = Stage.new(view)
			beat = RunService.RenderStepped:Connect(function(dt)
				stage.angle += dt * 0.35
				stage:update(dt)
			end)
		end
		stage:show(list[1], {}, {})
	end
	button(b, "Check it", MINT, INK, { LayoutOrder = 3 }, check)
	result = text(b, "", 15, MINT, { LayoutOrder = 4 })
	hang = button(b, "Put it in my gallery", PINK, INK, { LayoutOrder = 4, Visible = false }, function()
		View.hangCard(passed)
	end)
	-- a card for a pet you're wearing or looking at
	local COATS = { "#b8794a", "#f2e3c9", "#5b4636", "#8f949c", "#22252e", "#ffffff", "#f29ac0", "#86c8ff", "#8ee6b0", "#f4c467" }
	text(b, if item then "Main colour of " .. item.name .. ":" else "Make a card for the pet on your plinth. Pick its main colour:", 15, MUTED, { LayoutOrder = 6 })
	local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 7 }, b)
	make("UIGridLayout", { CellSize = UDim2.fromOffset(40, 40), CellPadding = UDim2.fromOffset(8, 8) }, row)
	for _, hex in COATS do
		button(row, "", Color3.fromHex(hex), INK, {}, function()
			local it = item
			if not it then
				for _, v in now.visitors do
					if v.user == player.UserId then
						it = v.item
					end
				end
			end
			if not it then
				toast("Put a pet on your plinth first.")
				return
			end
			box.Text = OPC.encode(Pets.card(it, hex), "card")
			check()
			body.CanvasPosition = Vector2.zero
			box:CaptureFocus()
			box.SelectionStart, box.CursorPosition = 1, #box.Text + 1
			toast("Card made. Copy it from the box.")
		end)
	end
end

---------------------------------------------------------------- four buttons down the right edge
-- (Roblox's player list would sit on top of them on a computer)
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
local dock = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(112, 200) }, gui)
make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right }, dock)
for _, d in { { "My gallery", Color3.fromRGB(255, 214, 120), function() if View then View.open() end end }, { "My pet", MINT, function() openMine() end }, { "Market", PINK, openMarket }, { "Checker", CREAM, function() openChecker(nil) end } } do
	local b = button(dock, d[1], INK, d[2], { Size = UDim2.fromOffset(104, 42), BackgroundTransparency = 0.15 }, d[3])
	make("UIStroke", { Color = d[2], Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 0.2 }, b)
end
gui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------- pets on plinths
local shown = make("Folder", { Name = "Shown" }, workspace)
type Spot = { cf: CFrame, size: number, key: string?, model: Model?, spin: number, turn: number, base: CFrame? }
local spots: { [string]: Spot } = {}
local function spot(name: string, cf: CFrame, size: number)
	spots[name] = { cf = cf, size = size, spin = 0, turn = 0 }
end
spot("stage", CFrame.new(Plan.STAGE.pos) * CFrame.new(0, Plan.STAGE.top, 0), Plan.STAGE.item)
for i, cf in Plan.visitor do
	spot("visitor" .. i, cf * CFrame.new(0, Plan.VISITOR.top, 0), Plan.VISITOR.item)
end
for i, cf in Plan.store do
	spot("shelf" .. i, cf * CFrame.new(0, Plan.STORE_TOP, 0), 4.4)
end
for i, cf in Plan.kiosk do
	for k, pad in Plan.KIOSK_PADS do
		spot(("kiosk%d_%d"):format(i, k), cf * pad * CFrame.Angles(0, math.pi, 0), Plan.KIOSK_ITEM)
	end
end

-- stand a copy of an item on a spot: scaled to fit it, feet on the plinth, facing out
local function put(name: string, id: number?)
	local s = spots[name]
	local key = if id then tostring(id) else nil
	if s.key == key and (key == nil or s.model) then
		return
	end
	if s.model then
		s.model:Destroy()
		s.model = nil
	end
	s.key = key
	local src = key and models:FindFirstChild(key)
	if not src then
		return -- ChildAdded brings it when it's loaded
	end
	local m = src:Clone() :: Model
	local size = m:GetExtentsSize()
	m:ScaleTo(math.clamp(s.size / math.max(size.X, size.Y, size.Z, 0.05), 0.05, 40))
	size = m:GetExtentsSize()
	s.base = s.cf * CFrame.new(0, size.Y / 2 + 0.05, 0)
	-- an avatar looks along -Z and a plinth's front is +Z: turn it to face out, unless it's worn on the back
	s.turn = if m:GetAttribute("Back") == true then 0 else math.pi
	m:PivotTo((s.base :: CFrame) * CFrame.Angles(0, s.turn, 0))
	m.Parent = shown
	s.model = m
end

local function label(holder: Instance?, sign: string, title: string, sub: string)
	local card = holder and holder:FindFirstChild(sign) and (holder :: any)[sign]:FindFirstChild("Card")
	if card then
		for k, v in { Title = title, Who = sub, Sub = sub, What = title } do
			local t = card:FindFirstChild(k)
			if t then
				t.Text = v
			end
		end
	end
end
-- prompts: one per sign, its action swapped as the plinth changes hands
local actions: { [ProximityPrompt]: () -> () } = {}
local prompts: { [Instance]: ProximityPrompt } = {}
local function setPrompt(part: Instance?, action: string?, object: string, fn: () -> ())
	if not part then
		return
	end
	local p = prompts[part]
	if not p then
		local new: ProximityPrompt = make("ProximityPrompt", { MaxActivationDistance = 12, RequiresLineOfSight = false }, part)
		new.Triggered:Connect(function()
			actions[new]()
		end)
		prompts[part], p = new, new
	end
	p.Enabled = action ~= nil
	p.ActionText, p.ObjectText = action or "", object
	actions[p] = fn
end

local function dropPrompt(part: Instance)
	local p = prompts[part]
	if p then
		prompts[part], actions[p] = nil, nil
		p:Destroy()
	end
end

local visitorsM, kiosksM, storeM, stageM = room:WaitForChild("Visitors"), room:WaitForChild("Kiosks"), room:WaitForChild("Store"), room:WaitForChild("Stage")
local vacant: { [number]: boolean } = {} -- kiosks with no renter on them: house pets keep them company
local function paintKiosk(m: Instance, hue: Color3?)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			local was = p:GetAttribute("Was")
			if p.Name == "Glow" or p.Name == "Accent" then
				if was == nil then
					p:SetAttribute("Was", p.Color)
					was = p.Color
				end
				local dark = p.Material == Enum.Material.Plaster
				p.Color = if hue then (if dark then hue:Lerp(INK, 0.55) else hue) else was
			end
		end
	end
end

function render()
	local at: { [number]: any } = {}
	for _, v in now.visitors do
		at[v.slot] = v
	end
	for i = 1, Plan.VISITORS do
		local v, m = at[i], visitorsM:FindFirstChild("Visitor" .. i)
		local item = v and v.item
		put("visitor" .. i, item and item.id)
		local sign = m and m:FindFirstChild("Sign")
		if item then
			label(m, "Sign", item.name, "Shown by " .. v.name)
			setPrompt(sign, "Look closer", item.name, function()
				openItem(item, v.name)
			end)
		elseif v and v.user == player.UserId then
			label(m, "Sign", "Your plinth", "Tap to show your pet")
			setPrompt(sign, "Show my pet", "Your plinth", openMine)
		else
			label(m, "Sign", if v then v.name else "Open plinth", if v then "Choosing a pet" else "Waiting for a visitor")
			setPrompt(sign, nil, "", function() end)
		end
	end
	for i = 1, #Plan.store do
		local item, m = now.shelf[i], storeM:FindFirstChild("Store" .. i)
		put("shelf" .. i, item and item.id)
		label(m, "Sign", item and item.name or "Coming soon", item and priceText(item) or "")
		setPrompt(m and m:FindFirstChild("Sign"), if item then "Look closer" else nil, item and item.name or "", function()
			openItem(item)
		end)
	end
	local ads = player:GetAttribute("Ads") == true
	local rented: { [number]: any } = {}
	for _, k in if ads then now.kiosks else {} do
		rented[k.slot] = k
	end
	-- your own kiosk while only you can see it: on the first free stand
	local open = false
	for _, k in now.kiosks do
		open = open or k.user == player.UserId
	end
	if myKiosk and not open and not myKiosk.live and #myKiosk.items > 0 then
		for i = 1, #Plan.kiosk do
			if not rented[i] then
				rented[i] = { slot = i, user = player.UserId, name = player.DisplayName, hue = myKiosk.hue, items = myKiosk.items, mine = true }
				break
			end
		end
	end
	for i = 1, #Plan.kiosk do
		local k, m = rented[i], kiosksM:FindFirstChild("Kiosk" .. i)
		vacant[i] = k == nil
		for n = 1, #Plan.KIOSK_PADS do
			local item = k and k.items[n]
			put(("kiosk%d_%d"):format(i, n), item and item.id)
			setPrompt(m and m:FindFirstChild("Pad" .. n), if item then "Look closer" else nil, item and item.name or "", function()
				openItem(item, k.name, not k.mine)
			end)
		end
		label(m, "Sign", if k then k.name else "YOUR PETS HERE", if k then (if k.mine then "Only you can see this" else "Sponsored") else "Sell your pets here")
		setPrompt(m and m:FindFirstChild("CounterTop"), if k and k.user ~= player.UserId then nil else "Set up my kiosk", if k then "Your kiosk" else "Sell your pets", function()
			openKiosk()
		end)
		if m then
			paintKiosk(m, if k then Color3.fromHex(Rental.HUES[k.hue] or Rental.HUES[1]) else nil)
		end
	end
	for i, g in now.games do
		local m = room.Ends:FindFirstChild("Door" .. i)
		label(m, "Sign", g.name, g.blurb or "")
		local pic = m and m:FindFirstChild("Picture")
		local image = pic and pic:FindFirstChild("Image", true)
		if image then
			image.Image = ("rbxthumb://type=GameThumbnail&id=%d&w=768&h=432"):format(g.placeId)
		end
		setPrompt(m and m:FindFirstChild("Sill"), "Visit", g.name, function()
			toast("Opening " .. g.name .. "…")
			local r = ask("visit", { i = i })
			if not r.ok then
				toast(r.why)
			end
		end)
	end
end
setPrompt(room.Bench:FindFirstChild("Desk"), "Check a pet card", "The pet checker", function()
	openChecker(nil)
end)

local stateV = live:WaitForChild("State") :: StringValue
local function readState()
	local ok, s = pcall(HttpService.JSONDecode, HttpService, stateV.Value)
	if ok and type(s) == "table" and s.visitors then
		now = s
		render()
	end
end
stateV:GetPropertyChangedSignal("Value"):Connect(readState)
player:GetAttributeChangedSignal("Ads"):Connect(readState)
models.ChildAdded:Connect(function(m)
	task.wait()
	for name, s in spots do
		if s.key == m.Name and not s.model then
			put(name, tonumber(m.Name))
		end
	end
end)

---------------------------------------------------------------- the collection: pets drawn from their cards
local House: any = nil -- a pack of animated pets, when this market was built with one
local hm = ReplicatedStorage:FindFirstChild("HouseLook")
if hm then
	local ok, h = pcall(require, hm)
	House = if ok then h else nil
	if not ok then
		warn("[Market] house pets: " .. tostring(h))
	end
end
local petList: { any } = {}
type Live = { spot: CFrame, sign: Instance?, at: number, actor: any?, moves: { string }, move: number, nextMove: number, nextPet: number, offset: number, isVacant: number? }
local displays: { Live } = {}
for i, cf in Plan.collection do
	table.insert(displays, { spot = cf * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, Plan.NICHE.top, 0), sign = room.Collection:FindFirstChild("Niche" .. i), at = 0, moves = {}, move = 1, nextMove = 0, nextPet = 0, offset = i })
end
for i, cf in Plan.kiosk do
	table.insert(displays, { spot = cf * Plan.KIOSK_PADS[1] * CFrame.Angles(0, math.pi, 0), at = 0, moves = {}, move = 1, nextMove = 0, nextPet = 0, offset = 8 + i, isVacant = i })
end
local PET_EVERY = 50
local function drop(d: Live)
	if d.actor then
		pcall(d.actor.destroy, d.actor)
		d.actor = nil
	end
end
local function dress(d: Live, t: number)
	drop(d)
	if #petList == 0 or not House then
		return
	end
	d.at = (d.at + (if d.at == 0 then d.offset else #displays) - 1) % #petList + 1
	local entry = petList[d.at]
	d.nextPet = t + PET_EVERY + d.offset * 1.7
	if not House.ready(entry.look) then
		d.nextPet = t + 2
		d.at = (d.at - #displays - 1) % #petList + 1
		return
	end
	local ok, actor = pcall(House.new, entry.look, shown, d.spot, if d.isVacant then 1.25 else 1.9)
	if not ok or not actor then
		warn("[Market] " .. tostring(entry.look) .. ": " .. tostring(actor))
		return
	end
	d.actor, d.moves, d.move, d.nextMove = actor, actor.moves, 1, t + 3 + d.offset % 5
	if d.sign then
		local plinth = d.sign:FindFirstChild("Plinth")
		label(plinth, "Sign", entry.card.name, entry.card.species .. " · from " .. entry.card.source.game)
		local sign = plinth and plinth:FindFirstChild("Sign")
		setPrompt(sign, "Do a trick", entry.card.name, function()
			d.move = d.move % #d.moves + 1
			d.nextMove = os.clock() + 7
			pcall(actor.setMove, actor, d.moves[d.move])
		end)
	end
end
local function readPets()
	local v = live:FindFirstChild("Pets")
	local ok, list = pcall(HttpService.JSONDecode, HttpService, v and (v :: StringValue).Value or "[]")
	petList = {}
	for _, p in if ok then list else {} do
		if House and type(p.look) == "string" and House.has(p.look) then
			table.insert(petList, p)
		end
	end
	if View then
		View.repaint()
	end
end
readPets()
;(live:WaitForChild("Pets") :: StringValue):GetPropertyChangedSignal("Value"):Connect(readPets)

---------------------------------------------------------------- the galleries on the arcade
View = require(shared:WaitForChild("GalleryView"))({
	player = player, shared = shared, live = live, room = room, shown = shown, Plan = Plan, Pets = Pets, Stage = Stage, RAISED = RAISED,
	ask = ask, make = make, round = round, text = text, button = button, toast = toast, priceText = priceText, grid = grid, body = body, openPanel = openPanel, close = close,
	isOpen = function(name) return current == name end, openItem = openItem, openChecker = function(i) openChecker(i) end, inventory = inventory, creations = creations,
	spots = spots, spot = spot, put = put, label = label, setPrompt = setPrompt, dropPrompt = dropPrompt, House = function() return House end,
	cardOf = function(look) for _, p in petList do if p.look == look then return p.card end end return nil end,
	ourGame = function() return now.games[1] end,
})

---------------------------------------------------------------- every frame
local stageAt, stageItem = 0, nil :: any
local function nextOnStage(t: number)
	local list = {}
	for _, v in now.visitors do
		if v.item then
			table.insert(list, { item = v.item, who = "Shown by " .. v.name })
		end
	end
	if #list == 0 then
		for _, i in now.shelf do
			table.insert(list, { item = i, who = "From our shelf" })
		end
	end
	if #list == 0 then
		return
	end
	-- the same pet on every screen: it goes by the server's clock
	local pick = list[math.floor(workspace:GetServerTimeNow() / Plan.STAGE.every) % #list + 1]
	stageAt = t + 0.5
	if stageItem ~= pick.item.id then
		stageItem = pick.item.id
		put("stage", pick.item.id)
		label(stageM, "Title", pick.item.name, pick.who)
		local m = spots.stage.model
		if m then
			local full = m:GetScale()
			local grow = Instance.new("NumberValue")
			grow.Value = 0.2
			grow.Changed:Connect(function(k)
				if m.Parent then
					m:ScaleTo(full * k)
				end
			end)
			TweenService:Create(grow, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 }):Play()
		end
	end
	setPrompt(stageM:FindFirstChild("Title"), "Look closer", pick.item.name, function()
		openItem(pick.item)
	end)
end

local building = 0
RunService.Heartbeat:Connect(function(dt)
	local t = os.clock()
	if t > stageAt then
		nextOnStage(t)
	end
	local root = player.Character and player.Character.PrimaryPart
	local eye = root and root.Position or Plan.SPAWN
	for name, s in spots do
		if s.model and s.base and ((s.base :: CFrame).Position - eye).Magnitude < 95 then
			-- on show: a slow turn, and a little breath
			s.spin += dt * (if name == "stage" then 0.7 else 0.45)
			local lift = math.sin(t * 1.6 + #name) * 0.06
			s.model:PivotTo((s.base :: CFrame) * CFrame.new(0, lift + 0.06, 0) * CFrame.Angles(0, s.turn + (if name == "stage" then s.spin else math.sin(s.spin) * 0.9), 0))
		end
	end
	View.step(dt, t, eye)
	-- the six nearest house pets move; the others hold their pose
	local near = {}
	for _, d in displays do
		local wanted = d.isVacant == nil or vacant[d.isVacant] == true
		if not wanted then
			drop(d)
			d.nextPet = 0
		elseif t > d.nextPet and t > building then
			building = t + 0.12 -- one build at a time
			dress(d, t)
		end
		if d.actor then
			table.insert(near, d)
		end
	end
	table.sort(near, function(a, b)
		return (a.spot.Position - eye).Magnitude < (b.spot.Position - eye).Magnitude
	end)
	for i = 1, math.min(6, #near) do
		local d = near[i]
		if t > d.nextMove then
			d.move = d.move % #d.moves + 1
			d.nextMove = t + 6 + (d.offset % 4)
			pcall(d.actor.setMove, d.actor, d.moves[d.move])
		end
		local ok, err = pcall(d.actor.step, d.actor, dt, t)
		if not ok then
			warn("[Market] pet step: " .. tostring(err))
			drop(d)
			d.nextPet = t + 20
		end
	end
end)

readState()
View.start()
if player:GetAttribute("Ready") ~= true then
	player:GetAttributeChangedSignal("Ready"):Wait()
end
task.spawn(function()
	local r = ask("kiosk")
	if r.ok then
		myKiosk = r
		render()
	end
end)
for _, v in now.visitors do
	if v.user == player.UserId then
		toast(if v.item then "Your " .. (Pets.kind(v.item.name) or "pet") .. " is on show" else "Tap My pet to show yours")
	end
end

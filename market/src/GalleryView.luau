-- Galleries, on each device: dresses the shops on the arcade, stands their pets on pads, and draws the owner's panels.
-- Market.client hands over its UI kit and plinth helpers (kit) and calls step() every frame.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

return function(kit: any): any
	local View = {}
	local Plan, player, room = kit.Plan, kit.player, kit.room
	local Gallery = require(kit.shared:WaitForChild("Gallery"))
	local make, text, button, ask, toast = kit.make, kit.text, kit.button, kit.ask, kit.toast
	local INK, CREAM, MINT, PINK, MUTED, RAISED = Plan.INK, Plan.CREAM, Plan.MINT, Plan.PINK, Plan.MUTED, kit.RAISED
	local GOLD = Color3.fromRGB(255, 214, 120)
	local shops = room:WaitForChild("Shops")
	local boards = room:WaitForChild("Boards")
	local v = kit.live:WaitForChild("Galleries") :: StringValue

	local units: { any } = {} -- Live.Galleries, decoded
	local mine: any = nil -- what the server last said about our own gallery
	local given: { [number]: boolean } = {} -- owners we've given a paw to, this visit
	local built: { [number]: { sign: string, model: Model?, names: { string }, prompts: { Instance }, actors: { any }, pads: { any } } } = {}
	local openGallery: () -> ()

	local function myUnit(): number?
		for i, u in units do
			if u.kind == "live" and u.user == player.UserId then
				return i
			end
		end
		return nil
	end
	local function titleOf(u: any): string
		return if u.title ~= "" then u.title else u.name .. "'s Gallery"
	end
	local function paws(n: number): string
		return if n == 1 then "1 paw" else n .. " paws"
	end
	local function goTo(i: number)
		local ch = player.Character
		if ch then
			ch:PivotTo(Plan.shop[i] * CFrame.new(0, 3.5, -9) * CFrame.Angles(0, math.pi, 0))
		end
	end

	---------------------------------------------------------------- a card-drawn pet, standing in the world
	local function cardPet(card: any, name: string, cf: CFrame, size: number)
		local m = Instance.new("Model")
		local ok, err = pcall(function()
			kit.Stage.show(setmetatable({ world = m }, kit.Stage), { id = "", body = card.body, colors = card.colors }, {}, {})
		end)
		local pet = m:FindFirstChildOfClass("Model")
		if not ok or not pet then
			warn("[Galleries] card pet: " .. tostring(err))
			m:Destroy()
			return
		end
		for _, p in pet:GetChildren() do
			if p:IsA("BasePart") then
				p.Shape = Enum.PartType.Block -- a ball can only be round; these want to be eggs
				make("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, p)
				p.CanQuery = false
			end
		end
		local box = pet:GetExtentsSize()
		pet:ScaleTo(size / math.max(box.X, box.Y, box.Z, 0.1))
		local s = kit.spots[name]
		s.key, s.model, s.turn = "card", pet, math.pi
		-- its pivot is on the ground under it
		local mid, sz = pet:GetBoundingBox()
		s.base = s.cf * CFrame.new(0, -(mid.Position.Y - sz.Y / 2), 0)
		pet:PivotTo(s.base * CFrame.Angles(0, math.pi, 0))
		pet.Parent = kit.shown
		m:Destroy()
	end

	---------------------------------------------------------------- pads
	local function disc(parent: Instance, r: number, h: number, cf: CFrame, color: Color3, mat: Enum.Material, solid: boolean)
		return make("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, r * 2, r * 2), CFrame = cf * CFrame.Angles(0, 0, math.pi / 2), Color = color, Material = mat, Anchored = true,
			CanCollide = solid, CanTouch = false, CastShadow = solid, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, parent)
	end
	local function pad(parent: Instance, cf: CFrame, r: number, top: number, trim: Color3, title: string, sub: string): Part
		disc(parent, r - 0.2, top - 0.3, cf * CFrame.new(0, (top - 0.3) / 2, 0), INK, Enum.Material.Marble, true)
		disc(parent, r - 0.05, 0.14, cf * CFrame.new(0, 0.3, 0), trim, Enum.Material.Neon, false)
		disc(parent, r, 0.34, cf * CFrame.new(0, top - 0.17, 0), Plan.STONE, Enum.Material.Marble, true)
		local b = make("Part", { Name = "Sign", Size = Vector3.new(4.7, 1.3, 0.15), CFrame = cf * CFrame.new(0, 0.85, r + 0.55) * CFrame.Angles(-0.5, 0, 0), Color = INK, Material = Enum.Material.SmoothPlastic, Anchored = true,
			CanCollide = false, CanTouch = false, CastShadow = false }, parent)
		local g = make("SurfaceGui", { Name = "Card", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60, LightInfluence = 0.25 }, b)
		make("TextLabel", { Name = "Title", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 0, 38), Font = Enum.Font.GothamBold, TextSize = 27, TextColor3 = CREAM, Text = title, TextTruncate = Enum.TextTruncate.AtEnd }, g)
		make("TextLabel", { Name = "Sub", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 42), Size = UDim2.new(1, -16, 0, 28), Font = Enum.Font.GothamMedium, TextSize = 20, TextColor3 = MINT, Text = sub, TextTruncate = Enum.TextTruncate.AtEnd }, g)
		return b
	end
	local function padFrame(i: number, p: { number }): CFrame
		local shop = Plan.shop[i]
		local at = (shop * CFrame.new(p[1], 0, p[2])).Position
		local door = (shop * CFrame.new(p[1] * 0.25, 0, -6)).Position
		return CFrame.lookAt(at, door) * CFrame.Angles(0, math.pi, 0) -- its +Z faces the door
	end

	local function openCard(card: any, who: string)
		local b = kit.openPanel("card", card.name)
		text(b, "A " .. card.species .. ", drawn from its Open Pet Card.", 17, CREAM)
		text(b, "In " .. who .. "'s gallery" .. (if card.by then ". Card by " .. card.by else ""), 15, MUTED)
		button(b, "Check a card of your own", MINT, INK, {}, function()
			kit.openChecker(nil)
		end)
	end

	local function clear(i: number)
		local b = built[i]
		if not b then
			return
		end
		for _, n in b.names do
			kit.put(n, nil)
			kit.spots[n] = nil
		end
		for _, p in b.prompts do
			kit.dropPrompt(p)
		end
		for _, a in b.actors do
			if a.actor then
				pcall(a.actor.destroy, a.actor)
			end
		end
		if b.model then
			b.model:Destroy()
		end
		built[i] = nil
	end

	-- the pads and pets of one shop. Built again only when what's on them changes
	local function furnish(i: number, u: any, list: { any }, layout: number, trim: Color3, sign: string)
		if built[i] and built[i].sign == sign then
			return
		end
		clear(i)
		if #list == 0 then
			return
		end
		local m = make("Model", { Name = "Gallery" .. i }, kit.shown)
		local b = { sign = sign, model = m, names = {}, prompts = {}, actors = {}, pads = {} }
		built[i] = b
		for n, item in list do
			local p = Plan.pads[layout][n]
			if not p then
				break
			end
			local cf, big = padFrame(i, p), p[4] > 5
			local r = if big then 3.1 else Plan.PAD_R
			local top = cf * CFrame.new(0, p[3], 0)
			if item.look then
				local s = pad(m, cf, r, p[3], trim, item.name, item.species)
				local a = { look = item.look, spot = top, size = if big then 2 else 1.4, actor = nil, moves = {}, move = 1, nextMove = 0, offset = i * 3 + n }
				table.insert(b.actors, a)
				table.insert(b.prompts, s)
				kit.setPrompt(s, "Do a trick", item.name, function()
					if a.actor then
						a.move = a.move % #a.moves + 1
						a.nextMove = os.clock() + 7
						pcall(a.actor.setMove, a.actor, a.moves[a.move])
					end
				end)
			else
				local name = ("g%d_%d"):format(i, n)
				kit.spot(name, top, p[4])
				table.insert(b.names, name)
				local s
				if item.card then
					s = pad(m, cf, r, p[3], trim, item.card.name, item.card.species .. " · pet card")
					cardPet(item.card, name, top, p[4])
					kit.setPrompt(s, "Look closer", item.card.name, function()
						openCard(item.card, u.name)
					end)
				else
					s = pad(m, cf, r, p[3], trim, item.name, kit.priceText(item))
					kit.put(name, item.id)
					kit.setPrompt(s, "Look closer", item.name, function()
						kit.openItem(item, u.name)
					end)
				end
				table.insert(b.prompts, s)
			end
		end
	end

	---------------------------------------------------------------- a shop's front, walls and door post
	local function burst(at: Instance, color: Color3)
		local e = make("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(color, PINK), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(7, 13), SpreadAngle = Vector2.new(40, 40),
			Acceleration = Vector3.new(0, -12, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }), LightEmission = 0.8, Rate = 0, EmissionDirection = Enum.NormalId.Right }, at)
		e:Emit(36)
		task.delay(2, e.Destroy, e)
	end
	local function claim(i: number?)
		local r = ask("claim", { unit = i })
		if not r.ok then
			toast(r.why)
			return
		end
		mine = r
		toast("This one's yours. Put your first pet in it")
		openGallery()
	end
	local function face(i: number, title: string, sub: string, blade: string, bladeSub: string)
		local m = shops:FindFirstChild("Shop" .. i)
		kit.label(m, "Sign", title, sub)
		local bl = m and m:FindFirstChild("Blade")
		for _, side in { "CardLeft", "CardRight" } do
			local c = bl and bl:FindFirstChild(side)
			if c then
				c.Title.Text, c.Sub.Text = blade, bladeSub
			end
		end
	end
	local function pictures(m: Instance, mural: string, caption: string, standee: string)
		local s = (m :: any).Mural.Screen
		s.Image.Image, s.Caption.Text, s.Caption.Visible = mural, caption, caption ~= ""
		for _, f in { "Front", "Back" } do
			(m :: any).Standee[f].Image.Image = standee
		end
	end

	local function render()
		local my = myUnit()
		for i, u in units do
			local m = shops:FindFirstChild("Shop" .. i)
			if not m then
				continue
			end
			local house = if u.kind == "house" then Gallery.HOUSE[u.of] else nil
			local look = Gallery.THEMES[if house then house.theme else u.theme or 1] or Gallery.THEMES[1]
			local trim = Color3.fromHex(look.trim)
			for _, p in m:GetChildren() do
				if p.Name == "Trim" then
					p.Color = trim
				elseif p.Name == "Wall" then
					p.Color, p.Material = Color3.fromHex(look.wall), (Enum.Material :: any)[look.wallMat]
				elseif p.Name == "Floor" then
					p.Color, p.Material = Color3.fromHex(look.floor), (Enum.Material :: any)[look.floorMat]
				end
			end
			local post, mural = m:FindFirstChild("PostTop"), m:FindFirstChild("Mural")
			if house then
				local list = {}
				for _, key in house.looks do
					local card = kit.cardOf(key)
					if card then
						table.insert(list, { look = key, name = card.name, species = card.species })
					end
				end
				face(i, house.title, "From Penny & Friends", house.title, "Say hello")
				local g = kit.ourGame()
				pictures(m, if g then ("rbxthumb://type=GameThumbnail&id=%d&w=768&h=432"):format(g.placeId) else "", if g then g.name else "", "")
				kit.setPrompt(post, nil, "", function() end)
				kit.setPrompt(mural, if g then "Visit" else nil, g and g.name or "", function()
					toast("Opening " .. g.name .. "…")
					local r = ask("play", { unit = i })
					if not r.ok then
						toast(r.why)
					end
				end)
				furnish(i, u, list, house.layout, trim, "house" .. u.of .. "/" .. #list)
			elseif u.kind == "free" then
				clear(i)
				face(i, if my then "OPEN SHOP" else "YOUR GALLERY HERE", if my then "Waiting for its owner" else "Free. Walk in and claim it", if my then "OPEN" else "FREE", if my then "For a friend" else "Claim me")
				pictures(m, "", if my then "" else "Your pets, your name on the door", "")
				for _, at in { post, mural } do
					kit.setPrompt(at, if my then nil else "Claim it", "Your gallery", function()
						claim(i)
					end)
				end
			else
				local isMine = i == my
				local sign = { u.layout, look.trim, u.name }
				for _, item in u.items do
					table.insert(sign, if item.card then item.card.name .. item.card.body .. item.card.colors.coat else item.id .. "/" .. tostring(item.price))
				end
				face(i, titleOf(u), "by " .. u.name .. " · " .. paws(u.paws) .. (if u.kind == "away" then " · away" else ""), titleOf(u), paws(u.paws))
				local bust = ("rbxthumb://type=AvatarBust&id=%d&w=420&h=420"):format(u.user)
				local full = ("rbxthumb://type=Avatar&id=%d&w=720&h=720"):format(u.user)
				if u.place then
					pictures(m, ("rbxthumb://type=GameThumbnail&id=%d&w=768&h=432"):format(u.place), u.game, full)
				else
					pictures(m, bust, if isMine and #u.items == 0 then "Tap the post by the door to add pets" else titleOf(u), full)
				end
				kit.setPrompt(mural, if u.place then "Visit" elseif isMine then "Edit" else nil, if u.place then u.game else "Your gallery", function()
					if not u.place then
						openGallery()
						return
					end
					toast("Opening " .. u.game .. "…")
					local r = ask("play", { unit = i })
					if not r.ok then
						toast(r.why)
					end
				end)
				if isMine then
					kit.setPrompt(post, "Edit", "Your gallery", function()
						openGallery()
					end)
				else
					kit.setPrompt(post, if given[u.user] then nil else "Give a paw", titleOf(u), function()
						if given[u.user] then
							return
						end
						local r = ask("paw", { unit = i })
						if r.ok or string.find(r.why or "", "already", 1, true) then
							given[u.user] = true
							kit.setPrompt(post, nil, "", function() end)
						end
						if r.ok then
							burst(post, trim)
							for n, t in Gallery.THEMES do
								if t.need and t.need[1] == "gave" and t.need[2] == r.gave then
									toast("New look for your gallery: " .. t.name)
									return
								end
							end
							toast(r.name .. " got your paw")
						else
							toast(r.why)
						end
					end)
				end
				furnish(i, u, u.items, u.layout, trim, table.concat(sign, "|"))
			end
		end
	end

	-- paws over the heads of gallery owners
	local tags: { [Player]: BillboardGui } = {}
	local function tag()
		local want: { [Player]: number } = {}
		for _, u in units do
			local p = if u.kind == "live" then game:GetService("Players"):GetPlayerByUserId(u.user) else nil
			if p and u.paws > 0 then
				want[p] = u.paws
			end
		end
		for p, t in tags do
			if not want[p] or not t.Parent then
				t:Destroy()
				tags[p] = nil
			end
		end
		for p, n in want do
			local head = p.Character and p.Character:FindFirstChild("Head")
			if head then
				if not tags[p] or tags[p].Adornee ~= head then
					if tags[p] then
						tags[p]:Destroy()
					end
					local t = make("BillboardGui", { Name = "Paws", Size = UDim2.fromScale(3.4, 0.7), StudsOffset = Vector3.new(0, 3, 0), MaxDistance = 60, Adornee = head }, head)
					make("TextLabel", { Name = "N", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = GOLD, TextStrokeTransparency = 0.5 }, t)
					tags[p] = t
				end
				(tags[p] :: any).N.Text = "🐾 " .. n
			end
		end
	end

	---------------------------------------------------------------- the owner's panels
	-- after a change: keep what the server says, and draw the panel again where it was
	local function did(r: any, said: string?): boolean
		if not r.ok then
			toast(r.why)
			return false
		end
		mine = r
		if said then
			toast(said)
		end
		return true
	end

	local function openAdd()
		local b = kit.openPanel("add", "Add a pet")
		local wait_ = text(b, "Looking at what you're wearing and what you've made…", 16, MUTED)
		local res = ask("mine")
		local made = kit.creations()
		if not kit.isOpen("add") then
			return
		end
		wait_:Destroy()
		local function has(item: any): boolean
			for _, i in if mine then mine.items else {} do
				if i.id == item.id then
					return true
				end
			end
			return false
		end
		local paints = {}
		local function put(item: any)
			if has(item) then
				toast("That one's already in your gallery")
				return
			end
			if did(ask("hang", { id = item.id }), item.name .. " is in your gallery") then
				for _, f in paints do
					f()
				end
			end
		end
		local order = 0
		local function section(title: string, list: { any })
			order += 2
			text(b, title, 15, MUTED, { LayoutOrder = order })
			local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order + 1 }, b)
			table.insert(paints, kit.grid(holder, list, function(i)
				return if (i.pet or 0) > 0 then "Pet" else "Accessory"
			end, put, has))
		end
		if res.items and #res.items > 0 then
			section("You're wearing these:", res.items)
		end
		if #made > 0 then
			kit.Pets.sort(made)
			section("You made these. They can go up before they're on sale:", made)
		end
		local pick: TextButton
		pick = button(b, "Pick from my inventory", MINT, INK, { LayoutOrder = 90 }, function()
			pick.Text = "Asking Roblox…"
			local list = kit.inventory()
			if not kit.isOpen("add") then
				return
			end
			pick.Text = "Pick from my inventory"
			if not list then
				toast("No problem. You can still use what you're wearing.")
				return
			end
			pick.Visible = false
			order = 100
			section(if #list > 0 then "From your inventory, pets first:" else "No pets or accessories in there yet.", list)
		end)
		button(b, "Use a pet card", RAISED, CREAM, { LayoutOrder = 91 }, function()
			kit.openChecker(nil)
		end)
		button(b, "Back to my gallery", RAISED, CREAM, { LayoutOrder = 200 }, function()
			openGallery()
		end)
	end

	local function openPet(n: number)
		local i = mine and mine.items[n]
		if not i then
			return
		end
		local b = kit.openPanel("pet", if i.card then i.card.name else i.name)
		if n > 1 then
			button(b, "Give it the biggest pad", MINT, INK, {}, function()
				did(ask("star", { n = i.n }), "It's the star of your gallery")
				openGallery()
			end)
		else
			text(b, "This one has the biggest pad.", 16, MUTED)
		end
		button(b, "Take it out", PINK, INK, {}, function()
			did(ask("unhang", { n = i.n }), "Taken out")
			openGallery()
		end)
		button(b, "Back to my gallery", RAISED, CREAM, {}, function()
			openGallery()
		end)
	end

	local function field(parent: Instance, value: string, hint: string, action: string, fn: (string) -> ())
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) }, parent)
		local box = make("TextBox", { Size = UDim2.new(1, -112, 1, 0), BackgroundColor3 = INK, TextColor3 = CREAM, PlaceholderText = hint, PlaceholderColor3 = MUTED, Text = value, Font = Enum.Font.GothamMedium, TextSize = 16,
			ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, row)
		kit.round(box, 12)
		make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, box)
		button(row, action, RAISED, CREAM, { Position = UDim2.new(1, -102, 0, 0), Size = UDim2.fromOffset(102, 44) }, function()
			fn(box.Text)
		end)
	end

	function openGallery()
		local keep = if kit.isOpen("gallery") then kit.body.CanvasPosition else Vector2.zero
		if not mine or not mine.unit then
			local b = kit.openPanel("gallery", "Your gallery")
			text(b, "Your own shop on the arcade, with your name over the door. Fill it with up to " .. Gallery.ITEMS .. " pets. It's free, and it stays open when you leave.", 17, CREAM)
			button(b, "Claim my gallery", MINT, INK, {}, function()
				claim(nil)
				if mine and mine.unit then
					goTo(mine.unit)
				end
			end)
			return
		end
		local b = kit.openPanel("gallery", if mine.title ~= "" then mine.title else "Your gallery")
		text(b, "🐾 " .. paws(mine.paws) .. (if (mine.new or 0) > 0 then " · " .. mine.new .. " new since your last visit" else "") .. " · you've given " .. mine.gave, 16, GOLD)
		if #mine.items > 0 then
			text(b, ("%d of %d pets. Tap one to move it or take it out."):format(#mine.items, Gallery.ITEMS), 15, MUTED)
			local list = {}
			for n, i in mine.items do
				table.insert(list, if i.card then { at = n, id = 0, name = i.card.name, tint = i.card.colors.coat, card = true } else { at = n, id = i.id, name = i.name })
			end
			kit.grid(b, list, function(i)
				return if i.at == 1 then "Biggest pad" elseif i.card then "Pet card" else "On show"
			end, function(i)
				openPet(i.at)
			end)
		end
		if #mine.items < Gallery.ITEMS then
			button(b, if #mine.items == 0 then "Add your first pet" else "Add a pet", MINT, INK, {}, openAdd)
		end
		button(b, "Take me there", RAISED, CREAM, {}, function()
			kit.close()
			goTo(mine.unit)
		end)

		text(b, "Name on the door", 15, MUTED)
		field(b, mine.title, "Up to " .. Gallery.TITLE .. " letters", "Save", function(s)
			if did(ask("title", { text = s }), "Saved") then
				openGallery()
			end
		end)

		text(b, "Look", 15, MUTED)
		local g = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, b)
		make("UIGridLayout", { CellSize = UDim2.fromOffset(126, 58), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, g)
		for n, t in Gallery.THEMES do
			local open = Gallery.unlocked(mine, n)
			local wall = Color3.fromHex(t.wall)
			local tile = button(g, "", if open then wall else wall:Lerp(INK, 0.6), CREAM, { LayoutOrder = n }, function()
				if not open then
					toast(Gallery.needText(n) .. " to open " .. t.name)
				elseif did(ask("look", { theme = n })) then
					openGallery()
				end
			end)
			make("UIStroke", { Color = if mine.theme == n then CREAM else Color3.fromHex(t.trim), Thickness = if mine.theme == n then 4 else 1.5, Transparency = if open then 0 else 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
			text(tile, t.name, 15, CREAM, { Font = Enum.Font.GothamBold, Position = UDim2.fromOffset(8, if open then 20 else 10), Size = UDim2.new(1, -16, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6 })
			if not open then
				text(tile, Gallery.needText(n), 13, GOLD, { Position = UDim2.fromOffset(6, 31), Size = UDim2.new(1, -12, 0, 16), AutomaticSize = Enum.AutomaticSize.None, TextXAlignment = Enum.TextXAlignment.Center })
			end
		end
		text(b, "How the pads stand", 15, MUTED)
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) }, b)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		for n, name in Gallery.LAYOUTS do
			button(row, name, if mine.layout == n then CREAM else RAISED, if mine.layout == n then INK else CREAM, { Size = UDim2.new(1 / #Gallery.LAYOUTS, -7, 1, 0), LayoutOrder = n }, function()
				if did(ask("look", { layout = n })) then
					openGallery()
				end
			end)
		end

		text(b, if mine.game then "Your back wall is a door to " .. mine.game .. "." else "Made a game? Link it, and your back wall becomes a door to it.", 15, MUTED)
		if mine.game then
			button(b, "Unlink it", RAISED, CREAM, {}, function()
				if did(ask("game", {})) then
					openGallery()
				end
			end)
		else
			field(b, "", "Paste your game's link", "Link it", function(s)
				if did(ask("game", { text = s }), "Linked") then
					openGallery()
				end
			end)
		end
		task.defer(function()
			RunService.Heartbeat:Wait()
			if kit.isOpen("gallery") then
				kit.body.CanvasPosition = keep
			end
		end)
	end
	View.open = function()
		local r = ask("gallery")
		if r.ok then
			mine = r
		elseif not mine then
			toast(r.why)
			return
		end
		openGallery()
	end
	-- from the pet checker: a card that passed goes on a pad
	View.canHang = function(): boolean
		return mine ~= nil and mine.unit ~= nil
	end
	View.hangCard = function(json: string)
		if did(ask("hangCard", { text = json }), "It's in your gallery") then
			openGallery()
		end
	end

	---------------------------------------------------------------- keeping up with the server
	local last: number? = nil
	local function read()
		local ok, s = pcall(HttpService.JSONDecode, HttpService, v.Value)
		if not ok or type(s) ~= "table" or type(s.units) ~= "table" then
			return
		end
		units = s.units
		render()
		tag()
		local my = myUnit()
		local n = my and units[my].paws
		if n and last and n > last then
			toast("Someone gave your gallery a paw")
			if mine then
				mine.paws = n
			end
		end
		last = n
		local card = (boards :: any).Top.Board.Card
		for i = 1, 5 do
			local t = s.top and s.top[i]
			if t then
				card["Top" .. i].Text = i .. ". " .. t.name .. " · " .. t.paws
			else
				card["Top" .. i].Text = if i == 1 then "Be the first" else ""
			end
		end
	end
	View.start = function()
		v:GetPropertyChangedSignal("Value"):Connect(read)
		read()
		TeleportService.TeleportInitFailed:Connect(function(p, _why, message)
			if p == player then
				toast("Couldn't open that game. " .. tostring(message))
			end
		end)
		task.spawn(function()
			while not mine do
				local r = ask("gallery")
				if r.ok then
					mine = r
					if r.unit and (r.new or 0) > 0 then
						toast(paws(r.new) .. " for your gallery while you were away")
					elseif not r.unit then
						task.wait(5)
						if not myUnit() then
							toast("Claim an empty shop. It's free")
						end
					end
				else
					task.wait(2)
				end
			end
		end)
	end
	View.repaint = render -- the collection's cards arrived

	-- our own animated pets: built when you come near a shop, gone when you leave, the nearest few moving
	local building, looked = 0, 0
	View.step = function(dt: number, t: number, eye: Vector3)
		local House = kit.House()
		if not House then
			return
		end
		local near = {}
		local look = t > looked
		if look then
			looked = t + 0.3
		end
		for i, b in built do
			if #b.actors == 0 then
				continue
			end
			local d = (Plan.shop[i].Position - eye).Magnitude
			for _, a in b.actors do
				if a.actor then
					if look and d > 120 then
						pcall(a.actor.destroy, a.actor)
						a.actor = nil
					else
						table.insert(near, a)
					end
				elseif d < 95 and t > building and House.ready(a.look) and t > (a.retry or 0) then
					building = t + 0.1 -- one build at a time
					local ok, actor = pcall(House.new, a.look, kit.shown, a.spot, a.size)
					if ok and actor then
						a.actor, a.moves, a.move, a.nextMove = actor, actor.moves, 1, t + 3 + a.offset % 5
					else
						a.retry = t + 20
						warn("[Galleries] " .. a.look .. ": " .. tostring(actor))
					end
				end
			end
		end
		table.sort(near, function(a, b)
			return (a.spot.Position - eye).Magnitude < (b.spot.Position - eye).Magnitude
		end)
		for n = 1, math.min(6, #near) do
			local a = near[n]
			if t > a.nextMove then
				a.move = a.move % #a.moves + 1
				a.nextMove = t + 6 + a.offset % 4
				pcall(a.actor.setMove, a.actor, a.moves[a.move])
			end
			local ok, err = pcall(a.actor.step, a.actor, dt, t)
			if not ok then
				warn("[Galleries] pet step: " .. tostring(err))
				pcall(a.actor.destroy, a.actor)
				a.actor, a.retry = nil, t + 20
			end
		end
	end
	View.built, View.units, View.mine = built, function() return units end, function() return mine end -- for the test
	return View
end

-- Builds the room itself (Lune, at build time): the place file ships it ready made, nothing is generated on a player's
-- device. room(Plan) returns a Model.
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local UDim2, UDim = roblox.UDim2, roblox.UDim
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

return function(Plan)
	local root = Instance.new("Model")
	root.Name = "Market"
	local function group(name)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = root
		return m
	end
	local function part(parent, name, size, cf, color, material, opts)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material[material or "SmoothPlastic"]
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanTouch = false
		opts = opts or {}
		if opts.shine then
			p.Reflectance = opts.shine
		end
		if opts.shape then
			p.Shape = Enum.PartType[opts.shape]
		end
		if opts.t then
			p.Transparency = opts.t
			p.CastShadow = false
		end
		if opts.deco then
			p.CanCollide = false
			p.CanQuery = false
		end
		if opts.shadow == false then
			p.CastShadow = false
		end
		p.Parent = parent
		return p
	end
	-- a flat round slab, its middle at `cf`
	local function disc(parent, name, r, h, cf, color, material, opts)
		opts = opts or {}
		opts.shape = "Cylinder"
		return part(parent, name, V(h, r * 2, r * 2), cf * ANG(0, 0, PI / 2), color, material, opts)
	end
	local function egg(parent, name, size, cf, color, material)
		local p = part(parent, name, size, cf, color, material, { deco = true })
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	local function light(parent, class, props)
		local l = Instance.new(class)
		for k, v in props do
			l[k] = v
		end
		l.Parent = parent
		return l
	end
	-- text on a part's face: lines { text, px, color, font }
	local function sign(p, face, ppm, lines)
		local sg = Instance.new("SurfaceGui")
		sg.Name = "Card"
		sg.Face = Enum.NormalId[face]
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = ppm
		sg.LightInfluence = 0.25
		local list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, 4)
		list.Parent = sg
		for i, l in lines do
			local t = Instance.new("TextLabel")
			t.Name = l.name or ("Line" .. i)
			t.LayoutOrder = i
			t.BackgroundTransparency = 1
			t.Size = UDim2.new(1, -24, 0, l.px * 1.2)
			t.FontFace = roblox.Font.fromEnum(Enum.Font[l.font or "GothamBold"])
			t.TextSize = l.px
			t.TextColor3 = l.color or Plan.INK
			t.Text = l.text
			t.TextTruncate = Enum.TextTruncate.AtEnd
			t.Parent = sg
		end
		sg.Parent = p
		return sg
	end

	local HX, HZ, WH = Plan.HALF_X, Plan.HALF_Z, Plan.WALL_H

	local MINT, PINK, VIOLET = Plan.MINT, Plan.PINK, Plan.VIOLET
	local NEON = { deco = true, shadow = false }

	-- floor: polished dark stone, with a lit ring under the visitors' plinths and light lines down the aisles
	local floor = group("Floor")
	local S = Plan.STAGE.pos
	part(floor, "Stone", V(HX * 2, 2, HZ * 2), CF(0, -1, 0), Plan.FLOOR, "Marble", { shine = 0.14 })
	for _, s in { -1, 1 } do
		part(floor, "Aisle", V(18, 0.1, HZ * 2), CF(s * (HX - 9), 0.02, 0), Plan.STONE, "Marble", { shadow = false, shine = 0.1 })
		part(floor, "AisleLight", V(0.35, 0.16, HZ * 2 - 30), CF(s * (HX - 18.4), 0.03, 0), if s < 0 then VIOLET else PINK, "Neon", NEON)
	end
	disc(floor, "RingLight", 44.6, 0.1, CF(S.X, 0.02, S.Z), VIOLET, "Neon", { deco = true, shadow = false })
	disc(floor, "Ring", 44.1, 0.16, CF(S.X, 0.02, S.Z), Plan.STONE, "Marble", { shadow = false, shine = 0.1 })
	disc(floor, "InnerEdge", 29, 0.2, CF(S.X, 0.02, S.Z), Plan.BRASS, "Metal", { shadow = false })
	disc(floor, "Inner", 28.6, 0.26, CF(S.X, 0.02, S.Z), Plan.FLOOR, "Marble", { shadow = false, shine = 0.14 })
	disc(floor, "PadLight", 17, 0.3, CF(S.X, 0.02, S.Z), MINT, "Neon", { deco = true, shadow = false })
	disc(floor, "Pad", 16.6, 0.36, CF(S.X, 0.02, S.Z), Plan.INK, "Marble", { shadow = false, shine = 0.2 })
	-- arrows of light on the walk in
	for i = 0, 4 do
		for _, s in { -1, 1 } do
			part(floor, "Arrow", V(3.6, 0.12, 0.5), CF(s * 1.2, 0.1, 66 - i * 3.6) * ANG(0, s * -0.7, 0), MINT, "Neon", NEON)
		end
	end

	-- the stage: three steps, a lit ring, and a hoop of light over it
	local stage = group("Stage")
	local R, T = Plan.STAGE.r, Plan.STAGE.top
	disc(stage, "Step1", R + 2.2, 0.8, CF(S.X, 0.4, S.Z), Plan.STONE, "Marble")
	disc(stage, "Step2", R + 1.1, 0.8, CF(S.X, 1.2, S.Z), Plan.INK, "Marble", { shine = 0.16 })
	disc(stage, "Glow", R + 0.35, 0.35, CF(S.X, 1.78, S.Z), Plan.MINT, "Neon", { deco = true, shadow = false })
	disc(stage, "Top", R, 0.8, CF(S.X, T - 0.4, S.Z), Plan.INK, "Marble")
	local hoop = part(stage, "Spot", V(1, 1, 1), CF(S.X, 30, S.Z), Plan.CREAM, "SmoothPlastic", { deco = true, t = 1 })
	light(hoop, "SpotLight", { Face = Enum.NormalId.Bottom, Angle = 52, Range = 42, Brightness = 5, Color = Color3.fromRGB(255, 240, 214), Shadows = true })
	for i = 0, 31 do
		local a = i / 32 * PI * 2
		part(stage, "Hoop", V(2.3, 0.5, 0.7), CF(S.X, 29, S.Z) * ANG(0, a, 0) * CF(0, 0, 11.3), VIOLET:Lerp(PINK, math.abs(i / 16 - 1)), "Neon", { deco = true, shadow = false })
		part(stage, "HoopRim", V(2.36, 0.9, 0.3), CF(S.X, 29.1, S.Z) * ANG(0, a, 0) * CF(0, 0, 11.75), Plan.BRASS, "Metal", { deco = true, shadow = false })
	end
	for i = 0, 39 do
		local a = i / 40 * PI * 2
		part(stage, "Halo", V(2.8, 0.35, 0.5), CF(S.X, 34, S.Z) * ANG(0, a, 0) * CF(0, 0, 17.6), MINT, "Neon", NEON)
	end
	for i = 0, 3 do
		local a = i / 4 * PI * 2 + PI / 4
		part(stage, "Wire", V(0.12, 19, 0.12), CF(S.X + math.sin(a) * 11.5, 39, S.Z + math.cos(a) * 11.5), Plan.INK, "Metal", { deco = true, shadow = false })
	end
	local board = part(stage, "Title", V(15, 2.2, 0.3), CF(S.X, 1.5, S.Z + R + 2.7) * ANG(-0.5, 0, 0), Plan.INK, "SmoothPlastic", { deco = true })
	sign(board, "Back", 50, { { name = "Who", text = "NOW SHOWING", px = 24, color = Plan.MINT }, { name = "What", text = "Open Pet Market", px = 46, color = Plan.CREAM } })

	-- a plinth: a stone drum with a brass band, its top at `top`. Its sign leans in front of it (the frame's +Z)
	local function plinth(parent, name, cf, r, top, signW, glow)
		local m = Instance.new("Model")
		m.Name = name
		disc(m, "Base", r + 0.5, 0.5, cf * CF(0, 0.25, 0), Plan.STONE, "Marble")
		disc(m, "Drum", r - 0.35, top - 0.8, cf * CF(0, 0.4 + (top - 0.8) / 2, 0), Plan.INK, "Marble", { shine = 0.12 })
		disc(m, "Glow", r - 0.2, 0.16, cf * CF(0, 0.55, 0), glow or MINT, "Neon", { deco = true, shadow = false })
		disc(m, "Band", r - 0.05, 0.22, cf * CF(0, top - 0.52, 0), Plan.BRASS, "Metal")
		disc(m, "Top", r, 0.42, cf * CF(0, top - 0.21, 0), Plan.STONE, "Marble", { shine = 0.1 })
		local b = part(m, "Sign", V(signW, 1.9, 0.18), cf * CF(0, top * 0.52, r + 1.05) * ANG(-0.42, 0, 0), Plan.INK, "SmoothPlastic", { deco = true })
		sign(b, "Back", 60, { { name = "Title", text = "", px = 34, color = Plan.CREAM }, { name = "Sub", text = "", px = 23, color = Plan.MINT, font = "GothamMedium" } })
		m.Parent = parent
		return m
	end
	local visitors = group("Visitors")
	for i, cf in Plan.visitor do
		plinth(visitors, "Visitor" .. i, cf, Plan.VISITOR.r, Plan.VISITOR.top, 7.4)
	end
	local store = group("Store")
	for i, cf in Plan.store do
		plinth(store, "Store" .. i, cf, Plan.STORE_R, Plan.STORE_TOP, 7, PINK)
	end

	-- the long walls
	local walls = group("Walls")
	for _, s in { -1, 1 } do
		local glow = if s < 0 then VIOLET else PINK
		part(walls, "Side", V(3, WH, HZ * 2 + 6), CF(s * (HX + 1.5), WH / 2, 0), Plan.WALL, "Plaster")
		part(walls, "Skirting", V(0.5, 1.4, HZ * 2), CF(s * (HX - 0.25), 0.7, 0), Plan.INK, "Marble")
		part(walls, "Cornice", V(1.6, 1.2, HZ * 2), CF(s * (HX - 0.8), WH - 0.6, 0), Plan.STONE, "Marble")
		part(walls, "CorniceLight", V(0.3, 0.3, HZ * 2), CF(s * (HX - 1.7), WH - 1.5, 0), glow, "Neon", NEON)
	end
	for i = 0, 8 do
		local z = 64 - i * 16
		for _, s in { -1, 1 } do
			part(walls, "Pilaster", V(1.6, WH - 1.4, 2.2), CF(s * (HX - 0.8), (WH - 1.4) / 2, z), Plan.STONE, "Marble")
			part(walls, "PilasterCap", V(2.2, 0.8, 2.9), CF(s * (HX - 1), WH - 1.8, z), Plan.BRASS, "Metal")
			part(walls, "PilasterFoot", V(2.2, 1.6, 2.9), CF(s * (HX - 1), 0.8, z), Plan.INK, "Marble")
		end
	end
	local function downlight(m, cf, h, color)
		local lamp = part(m, "Lamp", V(2.4, 0.4, 0.8), cf * CF(0, h, -1.5) * ANG(-0.5, 0, 0), Plan.BRASS, "Metal", { deco = true })
		part(m, "LampArm", V(0.2, 0.2, 7.6), cf * CF(0, h + 0.3, 2.4), Plan.BRASS, "Metal", { deco = true })
		light(lamp, "SpotLight", { Face = Enum.NormalId.Bottom, Angle = 66, Range = 26, Brightness = 5, Color = color })
	end

	-- the collection: arched niches, each outlined in light
	local niches = group("Collection")
	local TINT = { VIOLET, Color3.fromRGB(86, 150, 255), MINT, Color3.fromRGB(255, 176, 112) }
	for i, cf in Plan.collection do
		local m = Instance.new("Model")
		m.Name = "Niche" .. i
		m.Parent = niches
		local W, H = Plan.NICHE.wide, Plan.NICHE.tall
		local back = cf * CF(0, 0, 6.6) -- the wall's face (the frame looks along -Z, so the wall is behind it)
		local tint = TINT[(i - 1) % #TINT + 1]
		local deep = tint:Lerp(Plan.INK, 0.62)
		local r = W / 2
		local spring = H - r -- where the arch starts
		part(m, "Panel", V(W, spring, 0.4), back * CF(0, spring / 2, 0.1), deep, "Plaster")
		part(m, "PanelTop", V(0.42, W, W), back * CF(0, spring, 0.1) * ANG(0, PI / 2, 0), deep, "Plaster", { shape = "Cylinder" })
		for _, x in { -1, 1 } do
			part(m, "Jamb", V(0.7, spring, 1.3), back * CF(x * (r + 0.4), spring / 2, -0.3), Plan.INK, "Marble")
			part(m, "Tube", V(0.22, spring, 0.22), back * CF(x * (r - 0.1), spring / 2, -0.7), tint, "Neon", NEON)
		end
		local N = 14
		for k = 0, N - 1 do
			local a = PI * (k + 0.5) / N
			part(m, "Arch", V((r + 0.8) * PI / N + 0.06, 0.7, 1.3), back * CF(math.cos(a) * (r + 0.4), spring + math.sin(a) * (r + 0.4), -0.3) * ANG(0, 0, a - PI / 2), Plan.INK, "Marble")
			part(m, "Tube", V((r - 0.1) * PI / N + 0.03, 0.22, 0.22), back * CF(math.cos(a) * (r - 0.1), spring + math.sin(a) * (r - 0.1), -0.7) * ANG(0, 0, a - PI / 2), tint, "Neon", NEON)
		end
		plinth(m, "Plinth", cf * ANG(0, PI, 0), Plan.NICHE.r, Plan.NICHE.top, 8, tint)
		downlight(m, cf, H + 0.8, Color3.fromRGB(255, 240, 224))
	end

	-- the kiosks: a counter with three pads under a striped awning, the creator's name in lights over it. The parts
	-- called Accent and Glow take the renter's colour (Server)
	local kiosks = group("Kiosks")
	for i, cf in Plan.kiosk do
		local m = Instance.new("Model")
		m.Name = "Kiosk" .. i
		m.Parent = kiosks
		local W = 13.6
		local tint = if i % 2 == 1 then PINK else VIOLET
		part(m, "Accent", V(W, 13, 0.5), cf * CF(0, 6.5, 6.4), tint:Lerp(Plan.INK, 0.55), "Plaster")
		for _, x in { -1, 1 } do
			part(m, "Post", V(0.7, 13.4, 0.7), cf * CF(x * W / 2, 6.7, -1.6), Plan.BRASS, "Metal")
			part(m, "SideWall", V(0.4, 9, 7.6), cf * CF(x * W / 2, 4.5, 2.4), Plan.INK, "Marble", { shine = 0.1 })
			part(m, "Glow", V(0.2, 9, 0.2), cf * CF(x * (W / 2 - 0.3), 4.6, -1.35), tint, "Neon", NEON)
		end
		-- the counter: a middle block that steps forward, and a lower one each side
		part(m, "Counter", V(W - 0.6, 2.4, 5), cf * CF(0, 1.2, 1.6), Plan.INK, "Marble", { shine = 0.14 })
		part(m, "CounterTop", V(W - 0.4, 0.3, 5.3), cf * CF(0, 2.5, 1.6), Plan.STONE, "Marble", { shine = 0.1 })
		part(m, "Glow", V(W - 0.8, 0.18, 0.18), cf * CF(0, 2.28, -1), tint, "Neon", NEON)
		for k, pad in Plan.KIOSK_PADS do
			local top = pad.Position
			disc(m, "Pad" .. k, if k == 1 then 2 else 1.75, top.Y - 2.6, cf * CF(top.X, (top.Y + 2.6) / 2, top.Z), Plan.STONE, "Marble", { shine = 0.1 })
			disc(m, "Glow", if k == 1 then 2.06 else 1.81, 0.1, cf * CF(top.X, 2.72, top.Z), tint, "Neon", { deco = true, shadow = false })
		end
		-- awning: stripes that slope out over the counter, with a scalloped hem
		local n = 9
		local w = (W + 1) / n
		for k = 1, n do
			local x = -(W + 1) / 2 + (k - 0.5) * w
			local name = if k % 2 == 1 then "Accent" else "Stripe"
			local color = if k % 2 == 1 then tint else Plan.CREAM
			part(m, name, V(w, 0.22, 6.4), cf * CF(x, 12.6, -1.6) * ANG(-0.42, 0, 0), color, "Fabric", { deco = true })
			part(m, name, V(0.2, w, w), cf * CF(x, 11.25, -4.55) * ANG(0, PI / 2, 0), color, "Fabric", { shape = "Cylinder", deco = true })
		end
		local b = part(m, "Sign", V(W - 0.6, 2.6, 0.4), cf * CF(0, 15.4, -1.2), Plan.INK, "SmoothPlastic", { deco = true })
		sign(b, "Front", 50, { { name = "Title", text = "YOUR PETS HERE", px = 74, color = Plan.CREAM, font = "FredokaOne" }, { name = "Sub", text = "Sell your pets here", px = 28, color = MINT, font = "GothamMedium" } })
		for _, y in { 13.95, 16.85 } do
			part(m, "Glow", V(W - 0.4, 0.18, 0.3), cf * CF(0, y, -1.3), tint, "Neon", NEON)
		end
		downlight(m, cf, 10.6, Color3.fromRGB(255, 240, 230))
	end

	-- the glass vault
	local vault = group("Vault")
	local WHITE = Color3.fromRGB(66, 74, 104)
	local function span(parent, name, x0, y0, x1, y1, z, len, thick, color, mat, opts)
		local mid = V((x0 + x1) / 2, (y0 + y1) / 2, z)
		local L = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
		return part(parent, name, V(L + thick * 0.4, thick, len), CF(mid) * ANG(0, 0, math.atan2(y1 - y0, x1 - x0)), color, mat, opts)
	end
	for k = 0, Plan.RIBS - 1 do
		local x0, y0 = Plan.arch(k / Plan.RIBS)
		local x1, y1 = Plan.arch((k + 1) / Plan.RIBS)
		span(vault, "Glass", x0, y0, x1, y1, 0, HZ * 2, 0.25, Color3.fromRGB(206, 232, 244), "Glass", { t = 0.82 })
		for i = 0, 8 do
			span(vault, "Rib", x0, y0, x1, y1, 64 - i * 16, 1.1, 1.3, WHITE, "Metal", { shadow = i % 2 == 0 })
		end
		if k > 0 then
			part(vault, "Purlin", V(0.5, 0.5, HZ * 2), CF(x0, y0, 0), WHITE, "Metal", { shadow = false })
		end
	end

	-- the two end walls: plaster with doors at the far end, glass and doors at the front; glazed gables over both
	local ends = group("Ends")
	for _, s in { -1, 1 } do
		local N = 24
		for k = 0, N - 1 do
			local t = (k + 0.5) / N
			local x = -HX + t * HX * 2
			local h = Plan.VAULT_H * math.sqrt(math.max(0, 1 - (x / HX) ^ 2))
			part(ends, "Gable", V(HX * 2 / N, h, 0.3), CF(x, WH + h / 2, s * (HZ + 0.5)), Color3.fromRGB(206, 232, 244), "Glass", { t = 0.78 })
			if k > 0 then
				local xm = -HX + k / N * HX * 2
				local hm = Plan.VAULT_H * math.sqrt(math.max(0, 1 - (xm / HX) ^ 2))
				part(ends, "Mullion", V(0.45, hm, 0.7), CF(xm, WH + hm / 2, s * (HZ + 0.5)), WHITE, "Metal", { shadow = false })
			end
		end
		part(ends, "Beam", V(HX * 2 + 6, 1.6, 2.4), CF(0, WH, s * (HZ + 0.6)), Plan.STONE, "Marble")
	end
	local Z = -HZ
	local D = Plan.DOOR
	part(ends, "FarWall", V(HX * 2 + 6, WH, 3), CF(0, WH / 2, Z - 2.2), Plan.WALL, "Plaster")
	part(ends, "FarSkirting", V(HX * 2, 1.4, 0.5), CF(0, 0.7, Z - 0.5), Plan.INK, "Marble")
	local title = part(ends, "MarketTitle", V(66, 7.4, 0.4), CF(0, 21.5, Z - 0.4), Plan.INK, "SmoothPlastic", { deco = true })
	sign(title, "Back", 24, { { text = "OPEN PET MARKET", px = 108, color = Plan.CREAM, font = "FredokaOne" }, { text = "Show your pet. Find your next one.", px = 34, color = Plan.MINT, font = "GothamMedium" } })
	for _, y in { 17.7, 25.3 } do
		part(ends, "TitleLight", V(66.4, 0.25, 0.3), CF(0, y, Z - 0.15), PINK, "Neon", NEON)
	end
	for i, cf in Plan.door do
		local m = Instance.new("Model")
		m.Name = "Door" .. i
		m.Parent = ends
		local r = D.wide / 2
		local spring = D.tall - r
		local N = 14
		part(m, "View", V(D.wide, spring, 0.4), cf * CF(0, spring / 2, -1.2), Color3.fromRGB(64, 48, 132), "Neon", { deco = true })
		part(m, "ViewTop", V(0.42, D.wide, D.wide), cf * CF(0, spring, -1.2) * ANG(0, PI / 2, 0), Color3.fromRGB(64, 48, 132), "Neon", { shape = "Cylinder", deco = true })
		for _, x in { -1, 1 } do
			part(m, "Jamb", V(1.5, spring, 2.4), cf * CF(x * (r + 0.5), spring / 2, -0.2), Plan.INK, "Marble")
		end
		for k = 0, N - 1 do
			local a = PI * (k + 0.5) / N
			part(m, "Arch", V((r + 1.2) * PI / N + 0.08, 1.5, 2.4), cf * CF(math.cos(a) * (r + 0.5), spring + math.sin(a) * (r + 0.5), -0.2) * ANG(0, 0, a - PI / 2), Plan.INK, "Marble")
		end
		part(m, "Sill", V(D.wide + 4, 0.5, 4), cf * CF(0, 0.25, 0.8), Plan.STONE, "Marble")
		-- the game's own picture (Market.client puts it in)
		local pic = part(m, "Picture", V(15.2, 8.55, 0.3), cf * CF(0, 8.9, -0.75), Color3.fromRGB(88, 70, 170), "SmoothPlastic", { deco = true })
		local pg = Instance.new("SurfaceGui")
		pg.Name, pg.Face, pg.PixelsPerStud, pg.LightInfluence = "Screen", Enum.NormalId.Back, 50, 0
		pg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		local im = Instance.new("ImageLabel")
		im.Name, im.Size, im.BackgroundTransparency = "Image", UDim2.fromScale(1, 1), 1
		im.Parent = pg
		pg.Parent = pic
		for k = 0, N - 1 do
			local a = PI * (k + 0.5) / N
			part(m, "Tube", V((r - 0.4) * PI / N + 0.04, 0.3, 0.3), cf * CF(math.cos(a) * (r - 0.4), spring + math.sin(a) * (r - 0.4), 0.9) * ANG(0, 0, a - PI / 2), if i == 1 then MINT else PINK, "Neon", NEON)
		end
		for _, x in { -1, 1 } do
			part(m, "Tube", V(0.3, spring, 0.3), cf * CF(x * (r - 0.4), spring / 2, 0.9), if i == 1 then MINT else PINK, "Neon", NEON)
		end
		local b = part(m, "Sign", V(15.2, 3, 0.3), cf * CF(0, 2.9, -0.7), Plan.INK, "SmoothPlastic", { deco = true })
		sign(b, "Back", 40, { { name = "Title", text = "", px = 46, color = Plan.CREAM }, { name = "Sub", text = "", px = 28, color = Plan.MINT, font = "GothamMedium" } })
		light(m.View, "PointLight", { Range = 20, Brightness = 1.2, Color = Color3.fromRGB(170, 140, 255) })
	end
	local function heading(name, x, w, text, sub)
		local b = part(ends, name, V(w, 3.8, 0.3), CF(x, 13, Z - 0.5), Plan.INK, "SmoothPlastic", { deco = true })
		part(ends, "TitleLight", V(w, 0.2, 0.3), CF(x, 10.95, Z - 0.4), if x > 0 then PINK else MINT, "Neon", NEON)
		sign(b, "Back", 30, { { text = text, px = 46, color = Plan.CREAM }, { text = sub, px = 25, color = Plan.MINT, font = "GothamMedium" } })
	end
	heading("StoreTitle", 58, 42, "HOUSE PETS", "Wear them in every Roblox game")
	heading("BenchTitle", -58, 42, "THE PET CHECKER", "Check a pet card, or make one")

	-- the card bench: a long oak desk with three screens
	local bench = group("Bench")
	local B = Plan.BENCH
	part(bench, "Desk", V(30, 0.7, 5), B * CF(0, 3.4, 0), Plan.STONE, "Marble")
	part(bench, "Front", V(28.6, 3, 0.4), B * CF(0, 1.6, 1.7), Plan.INK, "Marble")
	part(bench, "Edge", V(30.1, 0.2, 5.1), B * CF(0, 3, 0), MINT, "Neon", NEON)
	for _, x in { -14, 14 } do
		part(bench, "Leg", V(0.8, 3.1, 4.4), B * CF(x, 1.55, 0), Plan.INK, "Marble")
	end
	local SCREENS = { { "{ }", "PASTE", "a pet card" }, { "✓", "CHECK", "every rule, plain errors" }, { "★", "MAKE", "a card for your avatar pet" } }
	for i, s in SCREENS do
		local x = (i - 2) * 9.4
		part(bench, "Stand", V(0.5, 1.2, 0.5), B * CF(x, 4.3, -0.6), Plan.BRASS, "Metal")
		local sc = part(bench, "Screen", V(7.6, 4.6, 0.35), B * CF(x, 6.9, -0.6) * ANG(-0.1, 0, 0), Plan.INK, "SmoothPlastic")
		sign(sc, "Back", 40, { { text = s[1], px = 60, color = Plan.MINT }, { text = s[2], px = 34, color = Plan.CREAM }, { text = s[3], px = 19, color = Color3.fromRGB(175, 189, 216), font = "GothamMedium" } })
	end

	-- the front: glass doors and tall windows onto the garden
	local front = group("Front")
	local FN = 12
	for k = 0, FN - 1 do
		local w = HX * 2 / FN
		local x = -HX + (k + 0.5) * w
		if k == FN / 2 - 1 or k == FN / 2 then
			-- the way through to the arcade
			part(front, "Window", V(w, WH - 14, 0.3), CF(x, 14 + (WH - 14) / 2, HZ + 0.5), Color3.fromRGB(206, 232, 244), "Glass", { t = 0.82 })
			if k == FN / 2 - 1 then
				part(front, "Mullion", V(0.8, WH - 1, 1), CF(x - w / 2, (WH - 1) / 2, HZ + 0.5), WHITE, "Metal")
			end
			continue
		end
		part(front, "Window", V(w, WH - 1, 0.3), CF(x, (WH - 1) / 2, HZ + 0.5), Color3.fromRGB(206, 232, 244), "Glass", { t = 0.82 })
		part(front, "Mullion", V(0.8, WH - 1, 1), CF(x - w / 2, (WH - 1) / 2, HZ + 0.5), WHITE, "Metal")
	end
	part(front, "Transom", V(HX * 2, 0.6, 0.9), CF(0, 14, HZ + 0.5), WHITE, "Metal")
	for _, s in { -1, 1 } do
		local gap = HX * 2 / FN -- half the doorway
		part(front, "Plinth", V(HX - gap, 1, 1.4), CF(s * (gap + (HX - gap) / 2), 0.5, HZ + 0.3), Plan.INK, "Marble")
	end

	-- planters and benches
	local green = group("Green")
	local LEAF = { Color3.fromRGB(66, 122, 78), Color3.fromRGB(88, 146, 88), Color3.fromRGB(50, 102, 72) }
	local rng = 7
	local function rand()
		rng = (rng * 1103515245 + 12345) % 2147483648
		return rng / 2147483648
	end
	local function planter(x, z, k)
		disc(green, "Pot", 2.3 * k, 2.4 * k, CF(x, 1.2 * k, z), Plan.INK, "Marble", { shine = 0.1 })
		disc(green, "PotBand", 2.36 * k, 0.24, CF(x, 2.1 * k, z), Plan.BRASS, "Metal")
		disc(green, "Soil", 2 * k, 0.2, CF(x, 2.42 * k, z), Color3.fromRGB(74, 54, 42), "Ground", { deco = true })
		for i = 1, 22 do
			local a = i * 2.39996
			local lean = 0.2 + 0.95 * (i / 22) + rand() * 0.12
			local len = (5.4 - 1.5 * (i / 22) + rand()) * k
			local cf = CF(x, 2.3 * k, z) * ANG(0, a, 0) * ANG(lean, 0, 0)
			egg(green, "Leaf", V(1.15 * k, len, 0.16), cf * CF(0, len * 0.5, 0) * ANG(0, 0, 0), LEAF[i % 3 + 1], "SmoothPlastic")
		end
	end
	for _, p in { { -32, 66 }, { 32, 66 }, { -62, 66 }, { 62, 66 }, { -34, -66 }, { 33, -66 }, { 0, -68 } } do
		planter(p[1], p[2], if p[2] > 0 then 1.35 else 1.1)
	end
	for _, s in { -1, 1 } do
		for _, z in { 32, -30 } do
			part(green, "BenchSeat", V(3.2, 0.5, 11), CF(s * 62, 1.9, z), Plan.STONE, "Fabric")
			for _, dz in { -4, 4 } do
				part(green, "BenchLeg", V(2.6, 1.7, 0.7), CF(s * 62, 0.85, z + dz), Plan.BRASS, "Metal")
			end
		end
	end

	-- outside: lawn, a path and soft hills, seen through the glass
	local garden = group("Garden")
	disc(garden, "Lawn", 420, 2, CF(0, -1.6, 0), Color3.fromRGB(118, 164, 92), "Grass")
	for i = 0, 17 do
		local a = i / 18 * PI * 2 + rand() * 0.2
		local d = 330 + rand() * 90
		local w = 150 + rand() * 130
		egg(garden, "Hill", V(w, 50 + rand() * 55, w * 0.8), CF(math.sin(a) * d, -8, math.cos(a) * d), Color3.fromRGB(104 + rand() * 24, 152 + rand() * 18, 96), "Grass")
	end
	for i = 0, 27 do
		local a = i / 28 * PI * 2 + rand() * 0.15
		local d = 165 + rand() * 90
		local x, z, k = math.sin(a) * d, math.cos(a) * d, 0.8 + rand() * 0.7
		if math.abs(x) > 74 or z < 0 then -- clear of the arcade
			part(garden, "Trunk", V(16 * k, 2.4 * k, 2.4 * k), CF(x, 8 * k - 1, z) * ANG(0, 0, PI / 2), Color3.fromRGB(122, 92, 70), "Wood", { shape = "Cylinder", deco = true })
			for j = 1, 6 do
				local b = j * 1.05
				local s = (11 + rand() * 5) * k
				egg(garden, "Crown", V(s, s * 0.82, s), CF(x + math.sin(b) * 5.2 * k * (if j == 6 then 0 else 1), (16 + (j % 3) * 3.2 + (if j == 6 then 5 else 0)) * k, z + math.cos(b) * 5.2 * k * (if j == 6 then 0 else 1)), LEAF[j % 3 + 1], "Grass")
			end
		end
	end
	require("./arcade")(Plan, { group = group, part = part, disc = disc, light = light, sign = sign, planter = planter, span = span })
	return root
end

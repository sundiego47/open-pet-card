-- Builds the arcade: the glass-roofed street of galleries between the entrance and the hall (Lune, at build time).
-- Each shop is a model Shops.Shop<i>. The parts called Wall, Floor and Trim take the gallery's look (GalleryView)
local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local UDim2 = roblox.UDim2
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

return function(Plan, kit)
	local group, part, disc, light, sign, span = kit.group, kit.part, kit.disc, kit.light, kit.sign, kit.span
	local A, S = Plan.ARCADE, Plan.SHOP
	local MINT, PINK, VIOLET, BRASS = Plan.MINT, Plan.PINK, Plan.VIOLET, Plan.BRASS
	local NEON = { deco = true, shadow = false }
	local len, mid = A.to - A.from, (A.to + A.from) / 2
	local GLASS = Color3.fromRGB(206, 232, 244)
	local METAL = Color3.fromRGB(66, 74, 104)

	---------------------------------------------------------------- the street
	local street = group("Arcade")
	part(street, "Stone", V(A.half * 2, 2, len), CF(0, -1, mid), Plan.FLOOR, "Marble", { shine = 0.14 })
	part(street, "Runner", V(15, 0.1, len - 6), CF(0, 0.02, mid), Plan.STONE, "Marble", { shadow = false, shine = 0.1 })
	for _, s in { -1, 1 } do
		part(street, "RunnerEdge", V(0.3, 0.14, len - 6), CF(s * 7.7, 0.03, mid), BRASS, "Metal", { shadow = false })
		part(street, "KerbLight", V(0.3, 0.14, len - 6), CF(s * (A.half - 4.4), 0.03, mid), if s < 0 then VIOLET else PINK, "Neon", NEON)
	end
	for r = 0, 6 do
		-- a round of brass in the floor under every lamp
		local z = A.last - A.pitch / 2 + r * A.pitch
		disc(street, "Medal", 5.6, 0.2, CF(0, 0.02, z), BRASS, "Metal", { shadow = false })
		disc(street, "MedalIn", 5.2, 0.26, CF(0, 0.02, z), Plan.INK, "Marble", { shadow = false, shine = 0.2 })
	end

	-- the roof: a low glass vault on ribs, with hoops of light down the middle
	local function arch(t)
		local a = PI * (1 - t)
		return math.cos(a) * (A.half + 0.6), A.wall + 1.2 + math.sin(a) * A.rise
	end
	local N = 12
	for k = 0, N - 1 do
		local x0, y0 = arch(k / N)
		local x1, y1 = arch((k + 1) / N)
		span(street, "Glass", x0, y0, x1, y1, mid, len, 0.25, GLASS, "Glass", { t = 0.84 })
		for z = A.last - A.pitch / 2, A.to, A.pitch / 2 do
			span(street, "Rib", x0, y0, x1, y1, z, 0.7, 0.9, METAL, "Metal", { shadow = false })
		end
		if k > 0 then
			part(street, "Purlin", V(0.4, 0.4, len), CF(x0, y0, mid), METAL, "Metal", { shadow = false })
		end
	end
	for r = 0, 6 do
		local z = A.last - A.pitch / 2 + r * A.pitch
		local tint = VIOLET:Lerp(PINK, r / 6)
		for i = 0, 19 do
			local a = i / 20 * PI * 2
			part(street, "Hoop", V(1.75, 0.4, 0.45), CF(0, 19, z) * ANG(0, a, 0) * CF(0, 0, 5.3), tint, "Neon", NEON)
			part(street, "HoopRim", V(1.8, 0.7, 0.25), CF(0, 19.1, z) * ANG(0, a, 0) * CF(0, 0, 5.65), BRASS, "Metal", { deco = true, shadow = false })
		end
		for _, s in { -1, 1 } do
			part(street, "Wire", V(0.1, 10.6, 0.1), CF(s * 5.4, 24.3, z), Plan.INK, "Metal", { deco = true, shadow = false })
		end
		local lamp = part(street, "Lamp", V(1, 1, 1), CF(0, 18.6, z), Plan.CREAM, "SmoothPlastic", { deco = true, t = 1 })
		light(lamp, "PointLight", { Range = 34, Brightness = 1.1, Color = Color3.fromRGB(255, 232, 214) })
	end
	for _, s in { -1, 1 } do
		part(street, "Gutter", V(1.6, 1.4, len), CF(s * (A.half + 0.4), A.wall + 0.7, mid), Plan.STONE, "Marble")
		part(street, "GutterLight", V(0.25, 0.25, len), CF(s * (A.half - 0.5), A.wall + 0.2, mid), BRASS, "Neon", NEON)
	end

	---------------------------------------------------------------- the entrance end: a wall with the name in lights
	local z1 = A.to
	part(street, "EndWall", V(A.half * 2 + 2, A.wall + A.rise + 2, 2), CF(0, (A.wall + A.rise) / 2, z1 + 1), Plan.WALL, "Plaster")
	local name = part(street, "EndTitle", V(34, 5.4, 0.4), CF(0, 13.4, z1 - 0.3), Plan.INK, "SmoothPlastic", { deco = true })
	sign(name, "Front", 30, { { text = "OPEN PET MARKET", px = 92, color = Plan.CREAM, font = "FredokaOne" } })
	for _, y in { 10.5, 16.3 } do
		part(street, "TitleLight", V(34.4, 0.25, 0.3), CF(0, y, z1 - 0.2), PINK, "Neon", NEON)
	end
	-- side walls where there's no shop: beside the entrance, and between the last shops and the hall
	local first = A.last + 5 * A.pitch + A.pitch / 2
	for _, s in { -1, 1 } do
		part(street, "SideWall", V(2, A.wall, z1 - first + 2), CF(s * (A.half + 1), A.wall / 2, (z1 + first) / 2 + 1), Plan.WALL, "Plaster")
		part(street, "SideWall", V(2, A.wall, A.last - A.pitch / 2 - A.from + 1), CF(s * (A.half + 1), A.wall / 2, (A.last - A.pitch / 2 + A.from) / 2 - 0.4), Plan.WALL, "Plaster")
	end

	---------------------------------------------------------------- two boards as you walk in: how it works, and the week's best
	local boards = group("Boards")
	local function totem(title, x, w, h, lines)
		local cf = CF(x, 0, 234.5) * ANG(0, if x < 0 then 0.75 else -0.75, 0)
		local m = Instance.new("Model")
		m.Name = title
		part(m, "Foot", V(w + 1, 0.6, 2.4), cf * CF(0, 0.3, 0), Plan.STONE, "Marble")
		part(m, "Frame", V(w + 0.5, h + 0.5, 0.5), cf * CF(0, 0.9 + h / 2, -0.1), BRASS, "Metal")
		local b = part(m, "Board", V(w, h, 0.5), cf * CF(0, 0.9 + h / 2, 0.05), Plan.INK, "SmoothPlastic")
		sign(b, "Back", 40, lines)
		m.Parent = boards
		return m
	end
	local C, M, B = Plan.CREAM, MINT, Color3.fromRGB(255, 214, 120)
	totem("How", -17.2, 9, 8.6, {
		{ text = "YOUR OWN GALLERY", px = 32, color = C, font = "FredokaOne" },
		{ text = "It's free", px = 22, color = M },
		{ text = "1. Claim an empty shop", px = 24, color = C, font = "GothamMedium" },
		{ text = "2. Fill it with your pets", px = 24, color = C, font = "GothamMedium" },
		{ text = "3. Give a paw to ones you love", px = 21, color = C, font = "GothamMedium" },
		{ text = "It stays open when you leave", px = 20, color = B },
	})
	local top = { { name = "Head", text = "TOP GALLERIES", px = 34, color = C, font = "FredokaOne" }, { name = "Week", text = "This week", px = 22, color = M } }
	for i = 1, 5 do
		table.insert(top, { name = "Top" .. i, text = if i == 1 then "Be the first" else "", px = 23, color = if i == 1 then B else C, font = "GothamMedium" })
	end
	totem("Top", 17.2, 9, 8.6, top)

	---------------------------------------------------------------- the shops
	local shops = group("Shops")
	local W, D, H = S.wide, S.deep, S.tall
	for i, cf in Plan.shop do
		local m = Instance.new("Model")
		m.Name = "Shop" .. i
		m.Parent = shops
		local look = if i % 2 == 1 then VIOLET else PINK
		-- the room
		part(m, "Floor", V(W, 1, D), cf * CF(0, -0.44, D / 2), Plan.FLOOR, "Marble")
		part(m, "Wall", V(W, H, 1), cf * CF(0, H / 2, D + 0.5), Plan.WALL, "Plaster")
		for _, s in { -1, 1 } do
			part(m, "Wall", V(0.5, H, D), cf * CF(s * (W / 2 - 0.05), H / 2, D / 2), Plan.WALL, "Plaster")
			part(m, "Trim", V(0.18, 0.18, D - 1), cf * CF(s * (W / 2 - 0.4), 0.5, D / 2), look, "Neon", NEON)
			part(m, "Trim", V(0.18, 0.18, D - 1), cf * CF(s * (W / 2 - 0.4), H - 0.6, D / 2), look, "Neon", NEON)
		end
		part(m, "Trim", V(W - 1, 0.18, 0.18), cf * CF(0, 0.5, D - 0.15), look, "Neon", NEON)
		part(m, "Roof", V(W + 1, 0.8, D + 1), cf * CF(0, H + 0.4, D / 2 + 0.5), Plan.INK, "Plaster")
		local lamp = part(m, "Skylight", V(12, 0.2, 14), cf * CF(0, H - 0.12, 14), Color3.fromRGB(255, 246, 230), "Neon", NEON)
		light(lamp, "SurfaceLight", { Face = Enum.NormalId.Bottom, Range = 24, Brightness = 2.2, Angle = 130, Color = Color3.fromRGB(255, 240, 222) })
		-- the picture on the back wall: the owner, or the game they made
		part(m, "MuralFrame", V(15, 8.6, 0.3), cf * CF(0, 8.4, D - 0.1), BRASS, "Metal")
		local mural = part(m, "Mural", V(14.4, 8.1, 0.3), cf * CF(0, 8.4, D - 0.2), Plan.INK, "SmoothPlastic", { deco = true })
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.PixelsPerStud, g.LightInfluence = "Screen", Enum.NormalId.Front, 40, 0.1
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		local im = Instance.new("ImageLabel")
		im.Name, im.Size, im.BackgroundTransparency, im.ScaleType = "Image", UDim2.fromScale(1, 1), 1, Enum.ScaleType.Crop
		im.Parent = g
		local cap = Instance.new("TextLabel")
		cap.Name, cap.Size, cap.Position = "Caption", UDim2.new(1, 0, 0, 52), UDim2.new(0, 0, 1, -52)
		cap.BackgroundColor3, cap.BackgroundTransparency, cap.TextColor3 = Plan.INK, 0.15, Plan.CREAM
		cap.FontFace, cap.TextSize, cap.Text, cap.Visible = roblox.Font.fromEnum(Enum.Font.FredokaOne), 30, "", false
		cap.TextTruncate = Enum.TextTruncate.AtEnd
		cap.Parent = g
		g.Parent = mural

		-- the front: a lit doorway between two windows, the name over it, and a blade sign out over the street
		local side = (W - S.door) / 2
		for _, s in { -1, 1 } do
			local x = s * (S.door / 2 + side / 2)
			part(m, "Sill", V(side, 1, 1.2), cf * CF(x, 0.5, 0), Plan.INK, "Marble", { shine = 0.1 })
			part(m, "Window", V(side - 0.6, H - 4.4, 0.2), cf * CF(x, 1 + (H - 4.4) / 2, 0), GLASS, "Glass", { t = 0.86 })
			part(m, "DoorPost", V(0.8, H - 3.4, 1.4), cf * CF(s * (S.door / 2 + 0.2), (H - 3.4) / 2, -0.1), BRASS, "Metal")
			part(m, "Trim", V(0.22, H - 3.8, 0.22), cf * CF(s * (S.door / 2 - 0.3), (H - 3.8) / 2, -0.7), look, "Neon", NEON)
			part(m, "Pier", V(1.7, A.wall, 2), cf * CF(s * (A.pitch / 2), A.wall / 2, -0.2), Plan.STONE, "Marble")
			part(m, "PierFoot", V(2.1, 1.5, 2.5), cf * CF(s * (A.pitch / 2), 0.75, -0.2), Plan.INK, "Marble")
		end
		part(m, "Trim", V(S.door - 0.4, 0.22, 0.22), cf * CF(0, H - 3.8, -0.7), look, "Neon", NEON)
		part(m, "Lintel", V(W, A.wall - H + 3.6, 1.2), cf * CF(0, (A.wall + H - 3.6) / 2, 0), Plan.INK, "Marble")
		local b = part(m, "Sign", V(W - 3, 4, 0.4), cf * CF(0, 13.4, -0.8), Plan.INK, "SmoothPlastic", { deco = true })
		sign(b, "Front", 34, { { name = "Title", text = "YOUR GALLERY HERE", px = 72, color = Plan.CREAM, font = "FredokaOne" }, { name = "Sub", text = "Free. Walk in and claim it", px = 28, color = MINT, font = "GothamMedium" } })
		for _, y in { 11.2, 15.6 } do
			part(m, "Trim", V(W - 2.6, 0.2, 0.3), cf * CF(0, y, -0.9), look, "Neon", NEON)
		end
		local bx = if i % 2 == 1 then -1 else 1 -- on the side you reach first
		part(m, "BladeArm", V(0.25, 0.25, 4.6), cf * CF(-bx * 12.4, 10.5, -2.4), BRASS, "Metal", { deco = true })
		local blade = part(m, "Blade", V(0.35, 2.3, 4.2), cf * CF(-bx * 12.4, 9.1, -2.7), Plan.INK, "SmoothPlastic", { deco = true })
		for _, face in { "Left", "Right" } do
			local sg = sign(blade, face, 50, { { name = "Title", text = "FREE", px = 46, color = Plan.CREAM, font = "FredokaOne" }, { name = "Sub", text = "Claim me", px = 28, color = MINT, font = "GothamMedium" } })
			sg.Name = "Card" .. face
		end
		-- the paw post by the door: give one, or run the place when it's yours
		disc(m, "PostFoot", 1.15, 0.3, cf * CF(bx * 8.4, 0.2, -2.4), Plan.STONE, "Marble")
		disc(m, "Post", 0.45, 3, cf * CF(bx * 8.4, 1.6, -2.4), BRASS, "Metal")
		disc(m, "PostTop", 1.1, 0.4, cf * CF(bx * 8.4, 3.2, -2.4), Plan.INK, "Marble")
		disc(m, "Trim", 0.85, 0.16, cf * CF(bx * 8.4, 3.46, -2.4), look, "Neon", NEON)
		-- the owner's cut-out, just inside the window
		local st = part(m, "Standee", V(5, 5.6, 0.1), cf * CF(-bx * 9.4, 3.8, 2.6), Plan.CREAM, "SmoothPlastic", { deco = true, t = 1 })
		for _, face in { "Front", "Back" } do
			local sg = Instance.new("SurfaceGui")
			sg.Name, sg.Face, sg.PixelsPerStud, sg.LightInfluence = face, Enum.NormalId[face], 60, 0.3
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			local pic = Instance.new("ImageLabel")
			pic.Name, pic.Size, pic.BackgroundTransparency, pic.ScaleType = "Image", UDim2.fromScale(1, 1), 1, Enum.ScaleType.Fit
			pic.Parent = sg
			sg.Parent = st
		end
	end

	-- green, and somewhere to sit, down the middle
	for r = 1, 4 do
		local z = A.last + r * A.pitch - A.pitch / 2 + A.pitch / 2
		if r % 2 == 0 then
			kit.planter(0, z, 1)
		else
			for _, s in { -1, 1 } do
				local seat = Instance.new("Seat")
				seat.Name, seat.Size, seat.CFrame = "Bench", V(7, 0.7, 2.6), CF(s * 1.5, 1.8, z) * ANG(0, s * -PI / 2, 0)
				seat.Color, seat.Material, seat.Anchored = Plan.STONE, Enum.Material.Fabric, true
				seat.TopSurface, seat.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				seat.Parent = street
			end
			for _, dz in { -2.6, 2.6 } do
				part(street, "BenchLeg", V(4.6, 1.5, 0.6), CF(0, 0.75, z + dz), BRASS, "Metal")
			end
		end
	end
end

-- Where everything stands in Open Pet Market, and its colours. Pure data and maths, shared by the build step (Lune),
-- the server and the client, so a plinth is only ever described once. Units are studs, the floor is y = 0, visitors
-- come in at +Z and look towards -Z.
local Plan = {}

Plan.HALF_X = 92
Plan.HALF_Z = 76
Plan.WALL_H = 26
Plan.VAULT_H = 24 -- how far the glass vault rises above the walls
Plan.RIBS = 16 -- segments in each arch of the vault

Plan.SPAWN = Vector3.new(0, 4, 268) -- the far end of the arcade, looking down it to the hall

-- a night showroom: dark polished stone and brass, lit by mint, pink and violet
Plan.INK = Color3.fromRGB(13, 18, 32)
Plan.WALL = Color3.fromRGB(46, 54, 96)
Plan.FLOOR = Color3.fromRGB(34, 38, 56)
Plan.STONE = Color3.fromRGB(58, 64, 90)
Plan.CREAM = Color3.fromRGB(244, 240, 250)
Plan.BRASS = Color3.fromRGB(222, 176, 98)
Plan.MINT = Color3.fromRGB(122, 250, 205)
Plan.PINK = Color3.fromRGB(255, 120, 190)
Plan.VIOLET = Color3.fromRGB(150, 118, 255)
Plan.MUTED = Color3.fromRGB(168, 180, 210)

-- the big stage in the middle: visitors' pets take turns on it
Plan.STAGE = { pos = Vector3.new(0, 0, 4), r = 11, top = 2.4, item = 9.5, every = 12 }

-- one plinth per visitor, in a ring round the stage, with a gap on the walk in from the door
Plan.VISITORS = 12
Plan.VISITOR = { r = 4.2, top = 3.1, item = 5.4 }
Plan.visitor = {}
do
	local from, to = 34, 326 -- degrees clockwise from the door
	for i = 1, Plan.VISITORS do
		-- 1, 2, 3 ... fill from the door inwards on both sides, so a quiet server still looks lived in
		local k = if i % 2 == 1 then (i + 1) / 2 else Plan.VISITORS + 1 - i / 2
		local a = math.rad(from + (to - from) * (k - 1) / (Plan.VISITORS - 1))
		local p = Plan.STAGE.pos + Vector3.new(math.sin(a) * 37, 0, math.cos(a) * 37)
		Plan.visitor[i] = CFrame.lookAt(p, Vector3.new(Plan.STAGE.pos.X, 0, Plan.STAGE.pos.Z)) * CFrame.Angles(0, math.pi, 0)
	end
end

-- down the left wall, the collection: niches of pets from Open Pet Cards. Down the right wall, the kiosks other
-- creators rent. Both frames look into the hall (-Z) with the wall 7 studs behind them
Plan.NICHE = { r = 4.6, top = 2.6, wide = 13, tall = 17 }
Plan.collection, Plan.kiosk = {}, {}
for i = 1, 8 do
	local z = 56 - (i - 1) * 16
	local l, r = Vector3.new(-(Plan.HALF_X - 7), 0, z), Vector3.new(Plan.HALF_X - 7, 0, z)
	Plan.collection[i] = CFrame.lookAt(l, l + Vector3.new(1, 0, 0))
	Plan.kiosk[i] = CFrame.lookAt(r, r - Vector3.new(1, 0, 0))
end
Plan.KIOSK_PADS = { CFrame.new(0, 3.5, 1.6), CFrame.new(4.3, 2.9, 0.4), CFrame.new(-4.3, 2.9, 0.4) } -- tops of a kiosk's three pads
Plan.KIOSK_ITEM = 3.6

-- the far wall, left to right: the pet checker, two doors, our own shelf
Plan.BENCH = CFrame.new(-58, 0, -62)
Plan.door = { CFrame.new(-17, 0, -Plan.HALF_Z + 1.2), CFrame.new(17, 0, -Plan.HALF_Z + 1.2) }
Plan.DOOR = { wide = 18, tall = 17 }
Plan.STORE_R = 3.6
Plan.STORE_TOP = 3
Plan.store = {}
for i = 1, 4 do
	Plan.store[i] = CFrame.new(40 + (i - 1) * 12, 0, -62)
end

-- the arcade: a glass-roofed street of galleries from the front doors out to the entrance. Shops 1 and 2 are the first you
-- pass. A shop's frame stands in the middle of its front, looking out at the street (-Z); its room is behind it (+Z)
Plan.ARCADE = { from = Plan.HALF_Z + 1, to = 282, half = 22, wall = 17, rise = 12, pitch = 30, last = 99 }
Plan.SHOP = { wide = 29, deep = 28, tall = 14, door = 12 }
Plan.shop = {}
for i = 1, 12 do
	local left = i % 2 == 1
	local z = Plan.ARCADE.last + (6 - math.ceil(i / 2)) * Plan.ARCADE.pitch
	local p = Vector3.new(if left then -Plan.ARCADE.half else Plan.ARCADE.half, 0, z)
	Plan.shop[i] = CFrame.lookAt(p, p + Vector3.new(if left then 1 else -1, 0, 0))
end
Plan.PAD_R = 2.2
-- where a shop's eight pads stand, per layout: { x, z, top, size of the pet }. The first is the star of the show
Plan.pads = {
	{ { 0, 13.5, 2, 6.4 }, { -10.6, 9, 2.4, 4.4 }, { 10.6, 9, 2.4, 4.4 }, { -10.6, 15.6, 2.4, 4.4 }, { 10.6, 15.6, 2.4, 4.4 }, { -10.6, 22.2, 2.4, 4.4 }, { 10.6, 22.2, 2.4, 4.4 }, { 0, 22.6, 1.4, 4 } },
	{ { 0, 14.5, 2.6, 6.8 } },
	{ { -5.6, 23, 4, 4.8 }, { 5.6, 23, 4, 4.8 }, { -5.6, 17.6, 3.2, 4.6 }, { 5.6, 17.6, 3.2, 4.6 }, { -5.6, 12.2, 2.4, 4.4 }, { 5.6, 12.2, 2.4, 4.4 }, { -5.6, 6.8, 1.6, 4.2 }, { 5.6, 6.8, 1.6, 4.2 } },
}
for _, k in { 2, 4, 1, 5, 0, 6, 3 } do -- the way in left open; straight behind the star comes last
	local a = math.rad(48 + (312 - 48) * k / 6)
	table.insert(Plan.pads[2], { math.sin(a) * 11, 14.5 - math.cos(a) * 9.6, 1.8, 4 })
end

-- a point on the vault's arch, t = 0 (left wall) .. 1 (right wall)
function Plan.arch(t: number): (number, number)
	local a = math.pi * (1 - t)
	return math.cos(a) * Plan.HALF_X, Plan.WALL_H + math.sin(a) * Plan.VAULT_H
end

return Plan

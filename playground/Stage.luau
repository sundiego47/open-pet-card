local Stage = {}
Stage.__index = Stage

local function part(parent, name, size, transform, color, shape, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = transform
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.Parent = parent
	return p
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function at(x, y, z)
	return CFrame.new(x, y, z)
end

local sphere = Enum.PartType.Ball
local ink = rgb(16, 28, 50)
local white = rgb(248, 251, 255)
local gold = rgb(255, 199, 98)
local mint = rgb(121, 250, 205)

function Stage.new(viewport)
	local self = setmetatable({}, Stage)
	self.world = Instance.new("WorldModel")
	self.world.Parent = viewport
	self.camera = Instance.new("Camera")
	self.camera.FieldOfView = 33
	self.camera.Parent = viewport
	viewport.CurrentCamera = self.camera
	viewport.Ambient = rgb(178, 180, 214)
	viewport.LightColor = rgb(255, 247, 224)
	viewport.LightDirection = Vector3.new(-1, -2, -1)

	part(self.world, "Island", Vector3.new(.48, 9.6, 9.6),
		at(0, -.3, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(50, 71, 108), Enum.PartType.Cylinder)
	part(self.world, "Mint rim", Vector3.new(.08, 9.65, 9.65),
		at(0, -.46, 0) * CFrame.Angles(0, 0, math.pi / 2), mint, Enum.PartType.Cylinder)
	local random = Random.new(17)
	for i = 1, 36 do
		local angle = i * math.pi * 2 / 36
		local x, z = math.cos(angle), math.sin(angle)
		part(self.world, "Stage marker", Vector3.new(.1, .035, .1), at(x * 4.35, -.043, z * 4.35),
			if i % 3 == 0 then mint else rgb(121, 142, 183), sphere)
	end
	for i = 1, 32 do
		local x, y, z = random:NextNumber(-13, 13), random:NextNumber(.4, 10), random:NextNumber(4, 13)
		local size = random:NextNumber(.055, .18)
		part(self.world, "Star", Vector3.one * size, at(x, y, z), if i % 3 == 0 then mint else white, sphere)
	end
	self.angle = .48
	self.elapsed = 0
	self.pose = "Idle"
	return self
end

function Stage:show(card, dyes, worn)
	if self.pet then self.pet:Destroy() end
	local pet = Instance.new("Model")
	pet.Name = "Preview"
	pet.Parent = self.world
	self.pet = pet
	local color = Color3.fromHex(dyes.coat or card.colors.coat)
	local accent = Color3.fromHex(dyes.accent or card.colors.accent or card.colors.coat):Lerp(white, .18)
	local belly = color:Lerp(white, .44)
	local function orb(name, x, y, z, w, h, d, tint, roll)
		return part(pet, name, Vector3.new(w, h, d), at(x, y, z) * CFrame.Angles(0, 0, roll or 0), tint, sphere)
	end
	local body = card.body
	local flat = body == "snake" or body == "lizard" or body == "turtle" or body == "crab"
	local aquatic = body == "fish"
	local tall = body == "bird" or body == "upright" or body == "sloth"
	local headY = if flat then 1.15 elseif tall then 2.23 else 1.84
	local headZ = if tall then -.27 else -.77
	local centerY = if flat then .66 else 1.10
	local pawPositions = {}
	orb("Body", 0, centerY, .26, 1.57, if flat then .88 else 1.39, if tall then 1.2 else 2.13, color)
	orb("Belly", 0, centerY - .17, -.36, 1.18, .93, .92, belly)
	orb("Head", 0, headY, headZ, 1.46, 1.23, 1.33, color)
	orb("Muzzle", 0, headY - .24, headZ - .53, .77, .45, .46, belly)
	orb("Nose", 0, headY - .15, headZ - .75, .23, .15, .15, ink)

	for _, side in { -1, 1 } do
		orb("Eye", side * .37, headY + .12, headZ - .56, .26, .32, .17, ink)
		orb("Eye shine", side * .37 - .035, headY + .18, headZ - .637, .075, .09, .05, white)
		orb("Cheek", side * .52, headY - .18, headZ - .48, .24, .13, .15, accent)
		if body == "bird" or aquatic or tall then
			orb("Wing or arm", side * .74, centerY, .23, .42, .84, .88, accent, side * .47)
		elseif not flat and body ~= "frog" then
			orb("Ear", side * .53, headY + .53, headZ + .13, .49, .82, .37, accent, -side * .36)
			orb("Ear inset", side * .56, headY + .55, headZ - .027, .25, .53, .12, belly, -side * .36)
		end
		if body == "crab" then
			orb("Claw", side * 1.02, centerY + .09, -.55, .64, .42, .53, accent, side * .45)
		end
		if body ~= "snake" and not aquatic then
			local offsets = if tall then { .02 } else { -.44, .86 }
			for _, z in offsets do
				local x = side * .535
				orb("Leg", x, .52, z, .45, .91, .47, color)
				orb("Paw", x, .21, z - .10, .49, .39, .56, belly)
				table.insert(pawPositions, Vector3.new(x, .21, z - .10))
			end
		end
	end

	if body == "turtle" then
		orb("Shell", 0, 1, .42, 1.65, 1, 1.79, accent)
	elseif body == "snake" then
		orb("Coiled tail", .51, .32, 1.02, 1.54, .51, .72, accent, .22)
	elseif aquatic then
		orb("Tail fin", 0, 1.18, 1.45, .27, 1.28, .65, accent)
	else
		orb("Tail", .15, centerY + .34, 1.35, .42, .52, .74, accent, -.30)
	end

	if worn.body then
		orb("Coat", 0, centerY + .02, .40, 1.64, if flat then 1.02 else 1.45, 1.72, rgb(116, 112, 228))
	end
	if worn.back then
		for _, side in { -1, 1 } do
			orb("Wing accessory", side * .88, centerY + .67, .64, .98, .29, .72, mint, side * .49)
		end
	end
	if worn.neck then
		orb("Scarf", 0, headY - .51, headZ + .20, 1.40, .20, 1.07, rgb(250, 125, 142))
		orb("Scarf knot", .23, headY - .65, headZ - .23, .31, .39, .22, gold, .31)
	end
	if worn.paws then
		for _, p in pawPositions do
			orb("Boot", p.X, p.Y, p.Z, .57, .45, .64, gold)
		end
	end
	if worn.face then
		for _, side in { -1, 1 } do
			orb("Glasses rim", side * .36, headY + .08, headZ - .657, .44, .37, .13, gold)
			orb("Glasses lens", side * .36, headY + .08, headZ - .729, .33, .26, .057, rgb(53, 51, 105))
		end
		orb("Bridge", 0, headY + .08, headZ - .65, .40, .10, .11, gold)
	end
	if worn.head then
		orb("Hat brim", 0, headY + .53, headZ, 1.20, .16, .99, gold)
		orb("Hat", 0, headY + .71, headZ, .83, .51, .73, rgb(248, 141, 118))
		orb("Hat pom", 0, headY + .98, headZ, .20, .20, .20, gold)
	end

	if card.id == "pennyfriends/auroraalien" then
		for _, side in { -1, 1 } do
			orb("Antenna", side * .27, headY + .71, headZ - .05, .13, .68, .15, accent, -side * .37)
			orb("Antenna light", side * .40, headY + 1.00, headZ - .05, .24, .24, .24, mint)
		end
	end
	pet.WorldPivot = CFrame.identity
end

function Stage:animate(pose)
	self.pose = pose
	self.elapsed = 0
end

function Stage:update(dt)
	self.elapsed += dt
	local t = self.elapsed
	local distance = 13.8
	self.camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(self.angle) * distance, 6.5,
		-math.cos(self.angle) * distance), Vector3.new(0, 1.15, 0))
	if not self.pet then return end
	local x, z, y, heading, lean = 0, 0, math.sin(t * 3) * .04 + .04, -.10, 0
	if self.pose == "Run" then
		local a = t * 1.97
		x, z = math.sin(a) * 2.12, (1 - math.cos(a)) * 1.58
		heading, y = -a - math.pi / 2, math.abs(math.sin(t * 15)) * .13
	elseif self.pose == "Jump" then
		if t >= .85 then self:animate("Idle") end
		y = math.max(0, math.sin(math.pi * math.min(1, t / .85))) * 2.05
		lean = math.sin(t * 7) * .12
	elseif self.pose == "Spin" then
		if t >= .9 then self:animate("Idle") end
		heading = -.10 + math.min(1, t / .9) * math.pi * 2
		y = math.sin(math.pi * math.min(1, t / .9)) * .55
	end
	self.pet:PivotTo(at(x, y, z) * CFrame.Angles(lean, heading, 0))
end

return Stage

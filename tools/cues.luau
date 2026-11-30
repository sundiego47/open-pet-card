-- LocalScript adapter. All Instances and assets come from the receiving experience.
-- Mount as a sibling of opc. A single active timeline per follower prevents stacking.
local OPC = if script then require(script.Parent.opc) else require("./opc")
local Player = {}
local active = {}
local limit = 12

local function tint(card, key)
	local value = card.colors[key]
	if not value then value = card.colors.extra[tonumber(key:sub(6))] end
	return Color3.fromHex(value)
end

local function attachment(root, position)
	local a = Instance.new("Attachment")
	a.Position = position
	a.Parent = root
	return a
end

local function effect(root, cue, color, radius, host)
	local kind = cue.kind
	if OPC.isPrefixed(kind) then
		-- a host that registered this custom effect draws it; everyone else plays the core fallback
		local custom = host and host.effects and host.effects[kind]
		if type(custom) == "function" then
			local ok, finish = pcall(custom, root, cue, color, radius)
			if ok and type(finish) == "function" then return finish end
		end
		kind = cue.fallback
	end
	local a = attachment(root, Vector3.new(0, radius * 0.25, 0))
	local b
	if kind == "trail" or kind == "ribbon" or kind == "prop" then
		b = attachment(root, Vector3.new(radius * 0.4, radius * 0.6, 0))
		local line = Instance.new(if kind == "trail" then "Trail" else "Beam")
		line.Attachment0, line.Attachment1 = a, b
		line.Color = ColorSequence.new(color)
		if kind == "trail" then
			line.Lifetime = math.min(cue.forMs / 1000, 0.4)
		else
			line.FaceCamera = true
			line.Width0, line.Width1 = 0.25, if kind == "prop" then 0.25 else 0.05
		end
		line.Parent = a
	elseif kind == "light" or kind == "glow" then
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = color, 0.65, radius
		light.Parent = a
	else
		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(color)
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(math.min(0.5, cue.forMs / 1000))
		emitter.Speed = NumberRange.new(if kind == "aura" then 0.25 else 1.5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = a
		emitter:Emit(if kind == "burst" then 8 else 4)
	end
	return function()
		a:Destroy()
		if b then b:Destroy() end
	end
end

-- Each curve starts from the neutral pose. Euler components interpolate linearly.
local function posePlayer(show, bones)
	if not (show and show.frames and bones) then return nil end
	local tracks, saved = {}, {}
	for _, frame in show.frames do
		local bone = bones[frame.bone]
		if bone then
			if not tracks[bone] then
				tracks[bone] = { { t = 0, angles = Vector3.zero } }
				saved[bone] = bone.Transform
			end
			table.insert(tracks[bone], { t = frame.atMs, angles = Vector3.new(table.unpack(frame.angles)) })
		end
	end
	if not next(tracks) then return nil end
	local started = os.clock()
	local function update()
		local t = (os.clock() - started) * 1000
		for bone, keys in tracks do
			local angles = keys[#keys].angles
			for i = 2, #keys do
				local previous, key = keys[i-1], keys[i]
				if t < key.t then
					angles = previous.angles:Lerp(key.angles, (t - previous.t) / (key.t - previous.t))
					break
				end
			end
			bone.Transform = CFrame.fromEulerAnglesXYZ(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
		end
	end
	local connection = game:GetService("RunService").PreSimulation:Connect(update)
	update()
	return function()
		connection:Disconnect()
		for bone, transform in saved do
			if bone.Parent then bone.Transform = transform end
		end
	end
end

local attachments = {
	back = {"UpperTorso", "BodyBackAttachment"}, headTop = {"Head", "HatAttachment"},
	shoulderL = {"LeftUpperArm", "LeftShoulderAttachment"}, shoulderR = {"RightUpperArm", "RightShoulderAttachment"},
	handL = {"LeftHand", "LeftGripAttachment"}, handR = {"RightHand", "RightGripAttachment"},
}
-- The caller moves only a cosmetic rig to this frame and supplies the ground anchor.
function Player.carry(card, avatar, ground, supported, during)
	local carry = card.behaviour and card.behaviour.carry
	if not carry or during == "follow" or not supported[carry.mode] then return ground, 1, "follow" end
	local frame = ground
	if carry.point ~= "ground" then
		local path = attachments[carry.point]
		local part = avatar:FindFirstChild(path[1])
		local point = part and part:FindFirstChild(path[2])
		if not (point and point:IsA("Attachment")) then return ground, 1, "follow" end
		frame = point.WorldCFrame
	end
	local offset = carry.offset or {0,0,0}
	return frame * CFrame.new(table.unpack(offset)), carry.scale or 1, carry.mode
end

-- The host starts an approved local animation (or its generic common move)
-- and returns a cleanup function. It can decline a pack clip by returning nil.
local function start(root, card, move, show, host)
	if active[root] then active[root]() end
	local count = 0
	for _ in active do count += 1 end
	if count >= limit then return nil, "busy" end
	local cleanups, stopped = {}, false
	local function stop()
		if stopped then return end
		stopped = true
		active[root] = nil
		for _, finish in cleanups do pcall(finish) end
		table.clear(cleanups)
	end
	active[root] = stop
	local function keep(finish)
		if stopped then finish() else table.insert(cleanups, finish) end
	end
	local function play(fn, ...)
		if type(fn) ~= "function" then return false end
		local ok, finish = pcall(fn, ...)
		if not ok or type(finish) ~= "function" then return false end
		keep(finish)
		return true
	end
	if move then
		if not (move.id and play(host.pack, "opc_move_" .. move.id))
			and not play(posePlayer, show, host.bones)
			and not play(host.base, move.base or move.id) then
			stop()
			return nil, "chip"
		end
	end
	if stopped then return stop end
	local duration = if show then show.durationMs / 1000 else 2
	local deadline = os.clock() + duration
	local connection = root.Destroying:Connect(stop)
	keep(function() connection:Disconnect() end)
	task.delay(duration, stop)
	if show then
		if move and move.during then play(host.during, move.during) end
		if show.sound and host.sounds and host.sounds[show.sound] == true then
			local sound = Instance.new("Sound")
			sound.SoundId = "rbxassetid://" .. string.format("%.0f", show.sound)
			sound.Volume, sound.RollOffMaxDistance = 0.15, 16
			sound.Parent = root
			keep(function() sound:Destroy() end)
			sound:Play()
		end
		local radius = if show.scope == "area" or show.scope == "world" then 6 else 2
		for _, cue in show.cues do
			task.delay(cue.atMs / 1000, function()
				if stopped or not root.Parent or os.clock() >= deadline then return end
				local remove = effect(root, cue, tint(card, cue.color), radius, host)
				keep(remove)
				task.delay(cue.forMs / 1000, function() if not stopped then remove() end end)
			end)
		end
	end
	return stop
end

function Player.play(root, card, id, host)
	if #OPC.check(card) > 0 then return nil, "invalid" end
	for _, move in card.moves or {} do
		if move.id == id then return start(root, card, move, move.show, host) end
	end
	return nil, "unknown"
end

-- The reaction a host plays for one of its offered events. A prefixed custom reaction the host does not
-- offer may stand in for its declared core fallback event when the card has no reaction of its own for it.
function Player.reactionFor(card, event, host)
	if not (host.events and host.events[event]) then return nil end
	local reactions = card.behaviour and card.behaviour.reactions or {}
	if reactions[event] then return reactions[event] end
	if not OPC.CORE_EVENTS[event] then return nil end
	local names = {}
	for name, r in reactions do
		if r.fallback == event and not host.events[name] then table.insert(names, name) end
	end
	table.sort(names)
	return names[1] and reactions[names[1]]
end

function Player.ambient(root, card, event, host)
	if #OPC.check(card) > 0 then return nil, "invalid" end
	local reaction = Player.reactionFor(card, event, host)
	if not reaction then return nil, "ignored" end
	return start(root, card, reaction, reaction.show, host)
end

return Player

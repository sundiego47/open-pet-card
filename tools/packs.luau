-- Server-side compiler. The result is a plain card accepted by the cue player.
local OPC = if script then require(script.Parent.opc) else require("./opc")
local decode = if script then require(script.Parent.json) else require("./json")
local Packs = {}
local rank = { self = 1, area = 2, world = 3 }
local cues = { glow=true, aura=true, trail=true, burst=true, sparkle=true, ribbon=true, prop=true, light=true }

local function narrow(a, b)
	return if rank[a] <= rank[b] then a else b
end
local function project(show, scope)
	if not show then return nil end
	local safe = table.clone(show)
	safe.scope = narrow(show.scope or "self", scope)
	safe.cues = {}
	for _, cue in show.cues do
		-- keep core cues and prefixed custom cues that carry a core fallback; drop unknown bare kinds
		if cues[cue.kind] or (OPC.isPrefixed(cue.kind) and cues[cue.fallback or ""]) then table.insert(safe.cues, cue) end
	end
	return safe
end
local function compile(card, data, scope)
	local plan = table.clone(card)
	local moves = if data then data.moves else card.moves
	if moves then
		plan.moves = {}
		for _, move in moves do
			local copy = table.clone(move)
			copy.show = project(move.show, scope)
			table.insert(plan.moves, copy)
		end
	end
	local behaviour = if data then data.behaviour else card.behaviour
	if behaviour then
		plan.behaviour = table.clone(behaviour)
		local reactions = setmetatable({}, OPC.object)
		for event, reaction in behaviour.reactions do
			reactions[event] = table.clone(reaction)
			reactions[event].show = project(reaction.show, scope)
		end
		plan.behaviour.reactions = reactions
	end
	return plan
end

local function compatible(card, data)
	if OPC.checkPackShape(data) or #data.moves ~= #card.moves then return false end
	if data.overrides and OPC.encode(data.overrides) ~= OPC.encode(card.origin.overrides or {}) then return false end
	for i, move in data.moves do
		local a, b = table.clone(move), table.clone(card.moves[i])
		a.show, b.show = nil, nil
		if OPC.encode(a) ~= OPC.encode(b) then return false end
		if move.kind == "signature" and not (move.show and move.show.frames) then return false end
	end
	return true
end

-- Construct one resolver per server. Call only with an admitted, trusted card.
-- Pins come from the host's reviewed catalog, never a player's request.
function Packs.new(fetch, sha256, now)
	local cache, fetching = {}, {}
	now = now or os.clock
	return function(card, host, maximum, pin)
		if #OPC.check(card) > 0 or not rank[maximum] then return nil, "invalid" end
		local scope = maximum
		for _, override in card.origin.overrides or {} do
			if override.host == host then scope = narrow(scope, override.scope) end
		end
		local fallback = compile(card, nil, scope)
		local ref = card.pack
		if not ref or not pin or pin.url ~= ref.url or pin.sha256 ~= ref.sha256 then return fallback, "inline" end
		local key = ref.url .. "#" .. ref.sha256
		local entry = cache[key]
		local time = now()
		local data
		if entry and time < entry.expires and time - entry.created < ref.ttlSeconds then
			data = entry.data
		else
			cache[key] = nil
			if fetching[key] then return fallback, "inline" end
			fetching[key] = true
			local ok, parsed = pcall(function()
				local raw = fetch(pin.url)
				assert(type(raw) == "string" and #raw <= 16384 and sha256(raw) == pin.sha256)
				return decode(raw)
			end)
			fetching[key] = nil
			if not ok then return fallback, "inline" end
			data = parsed
		end
		if not compatible(card, data) then return fallback, "inline" end
		local plan = compile(card, data, scope)
		if #OPC.check(plan) > 0 then return fallback, "inline" end
		if not entry or data ~= entry.data then
			local count = 0
			for k, item in cache do
				if item.expires <= time then cache[k] = nil else count += 1 end
			end
			if count < 32 then cache[key] = {data=data, created=time, expires=time + ref.ttlSeconds} end
		end
		return plan, "remote"
	end
end
return Packs

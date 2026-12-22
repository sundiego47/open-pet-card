-- Builds the place file.   lune run market/build/build.luau <out.rbxl> [--house <pets.rbxm>]
-- --house adds a pack of animated pets for the collection: a ModuleScript "HouseLook" with has(key), ready(key) and
-- new(key, parent, ground, size), and whatever it needs. Without one the collection's niches stay empty; all else works.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Instance, Enum, Color3, Vector3, CFrame = roblox.Instance, roblox.Enum, roblox.Color3, roblox.Vector3, roblox.CFrame
local luau = require("@lune/luau")

local ROOT = process.env.OPC_ROOT or "."
local out = process.args[1] or "OpenPetMarket.rbxl"
local house = if process.args[2] == "--house" then process.args[3] else nil
local function read(p) return fs.readFile(ROOT .. "/" .. p) end
local Plan = luau.load(read("market/src/Plan.luau"), { debugName = "Plan", environment = { Vector3 = Vector3, CFrame = CFrame, Color3 = Color3 }, injectGlobals = true })()

local game = Instance.new("DataModel")
local function service(name, props)
	local s = game:GetService(name)
	for k, v in props or {} do s[k] = v end
	return s
end
local function src(class, name, path, parent)
	local s = Instance.new(class)
	s.Name = name
	s.Source = read(path)
	s.Parent = parent
	return s
end

local ws = service("Workspace", { StreamingEnabled = false, FallenPartsDestroyHeight = -200 })
require("./room")(Plan).Parent = ws
local spawn = Instance.new("SpawnLocation")
spawn.Size = Vector3.new(14, 0.4, 10)
spawn.CFrame = CFrame.new(Plan.SPAWN.X, 0.1, Plan.SPAWN.Z)
spawn.Transparency = 1
spawn.Anchored = true
spawn.CanCollide = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = ws

-- dusk through the glass, the neon doing the work
service("Lighting", {
	Technology = Enum.Technology.Future, ClockTime = 18.35, GeographicLatitude = 28, Brightness = 1.8, ExposureCompensation = 0.35,
	Ambient = Color3.fromRGB(98, 94, 140), OutdoorAmbient = Color3.fromRGB(96, 88, 132), EnvironmentDiffuseScale = 0.7, EnvironmentSpecularScale = 1,
	GlobalShadows = true, ShadowSoftness = 0.4,
})
local L = game:GetService("Lighting")
for class, props in {
	Atmosphere = { Density = 0.28, Offset = 0.1, Color = Color3.fromRGB(214, 170, 206), Decay = Color3.fromRGB(110, 86, 160), Glare = 0.2, Haze = 1.2 },
	BloomEffect = { Intensity = 0.55, Size = 28, Threshold = 1.15 },
	ColorCorrectionEffect = { Contrast = 0.08, Saturation = 0.12 },
} do
	local e = Instance.new(class)
	for k, v in props do e[k] = v end
	e.Parent = L
end

local rs = service("ReplicatedStorage")
local shared = Instance.new("Folder")
shared.Name = "OpenPetMarket"
for _, m in { "Plan", "Pets", "Rental", "Gallery", "GalleryView" } do
	src("ModuleScript", m, "market/src/" .. m .. ".luau", shared)
end
src("ModuleScript", "OPC", "tools/opc.luau", shared)
src("ModuleScript", "Json", "tools/json.luau", shared)
src("ModuleScript", "Stage", "playground/Stage.luau", shared)
local reg = Instance.new("StringValue")
reg.Name = "Registry"
reg.Value = read("market/registry.json")
reg.Parent = shared
shared.Parent = rs

-- the server is a module behind a one-line script, so a test on a real server can start it too
local starter = Instance.new("Script")
starter.Name = "Market"
starter.Source = "require(script.Server)"
starter.Parent = service("ServerScriptService")
src("ModuleScript", "Server", "market/src/Server.luau", starter)
src("ModuleScript", "Galleries", "market/src/Galleries.luau", starter)
local sps = Instance.new("StarterPlayerScripts")
sps.Parent = service("StarterPlayer", { CameraMaxZoomDistance = 40 })
src("LocalScript", "Market", "market/src/Market.client.luau", sps)
service("HttpService", { HttpEnabled = true })
service("Players", { RespawnTime = 2 })

if house then
	for _, item in roblox.deserializeModel(fs.readFile(house)) do
		if item.Name == "ServerScripts" then
			for _, c in item:GetChildren() do c.Parent = game:GetService("ServerScriptService") end
		elseif item.Name == "ClientScripts" then
			for _, c in item:GetChildren() do c.Parent = sps end
		else
			item.Parent = rs
		end
	end
end
fs.writeFile(out, roblox.serializePlace(game))
print("wrote " .. out, #ws:GetDescendants() .. " things in the room")

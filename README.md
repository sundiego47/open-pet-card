# Open Pet Card

Let a player bring a favourite companion into your Roblox experience. A visiting Querb can paint the sky with your local effects. A backpack Penny can peek out when the player emotes. Each wears a “from <game>” credit and can link home. It gives players a reason to discover another game and a reason to return to yours.

**Draft v0.1 has one issuer. We’re looking for the first independent partner games.** Try one free event pet in a test place with about 20 lines of server Luau and the reader modules. The protocol excludes paid game pets, trades and rewards. You choose the art, effects and visitors your game supports.

## Adopt in five minutes

Copy the sibling ModuleScripts `opc`, `schema` and `json` from tools into ServerStorage/OPC. Paste the complete reviewed Querb JSON into a StringValue named Querb in that folder. Create a Part in Workspace with a ProximityPrompt labelled “Check my Aurora badge and show Querb”. Put this server Script inside the prompt. It reads a server-owned card, checks the requesting player's badge and shows a coat-coloured follower for this character's lifetime. The two badge mappings below correspond to the two issuing editions. Review the catalog and mappings before installation and on updates. [Querb card](examples/querb.json) · [Badge metadata for Pet Adventures](https://badges.roblox.com/v1/badges/2033495139849322) · [Badge metadata for Wanderlust](https://badges.roblox.com/v1/badges/3232743144201515)

```luau
local modules = game.ServerStorage.OPC
local opc = require(modules.opc)
local card = require(modules.json)(modules.Querb.Value)
local trust = {card = card, badges = {[2033495139849322] = 10775431255, [3232743144201515] = 10774468435}}
local badges = game:GetService("BadgeService")
local busy = {}
script.Parent.Triggered:Connect(function(player)
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or busy[player] or char:FindFirstChild("VisitingPet") then return end
    busy[player] = true
    local admitted = opc.canVisitBadge(card, trust, function(id)
        return badges:UserHasBadgeAsync(opc.playerSubject(player), id)
    end)
    task.delay(5, function() busy[player] = nil end)
    if not admitted or player.Character ~= char or not root.Parent then return end
    local pet = Instance.new("Part")
    pet.Name, pet.Shape, pet.Size = "VisitingPet", Enum.PartType.Ball, Vector3.one
    pet.Anchored, pet.CanCollide, pet.CanTouch, pet.CanQuery = true, false, false, false
    pet.Color, pet.CFrame, pet.Parent = Color3.fromHex(card.colors.coat), root.CFrame * CFrame.new(2, 0, 2), char
    local follow = game:GetService("RunService").Heartbeat:Connect(function()
        if root.Parent then pet.CFrame = root.CFrame * CFrame.new(2, 0, 2) end
    end)
    pet.Destroying:Once(function() follow:Disconnect() end)
end)
```

The orb is local stand-in art. For a full reader add a name/icon menu, origin credit and the common bases for your declared level. Test a holder, a nonholder and an unavailable service. The optional cue player can render all seven signature shows on a mapped quad rig. [Reader and cue API](docs/API.md) · [Versioned spec](spec/0.1/README.md) · [Penny Backpack](examples/penny-backpack.json) · [Released catalog](examples/pennyfriends.cards.json)

## Games that support Open Pet Card

| Game | Role | Deployment |
| --- | --- | --- |
| [Penny & Friends Pet Adventures](https://www.roblox.com/games/79578472307836) and its [Wanderlust edition](https://www.roblox.com/games/95879349497439) | First issuer and reader | Released pets in the catalog. Visiting badge reader on TEST. Independent host interoperability is open. |

## Founding adopters

Try one companion, or use the card as your own item schema first. A breeding game can test a derived appearance, and a collection game can test a badge or a worn accessory. Open an issue with your rig, proof and smallest failing card, or send a PR adding your game, its universe, control evidence, supported levels/events and deployment status. Forum thread link pending. [Issues](https://github.com/sundiego47/open-pet-card/issues) · [Request for comments in Discussions](https://github.com/sundiego47/open-pet-card/discussions)

## How we review

Anyone can propose a change. Normative changes get a numbered proposal, fixtures and at least seven calendar days of public PR review. Editorial corrections have no minimum window. The same process covers issuer contributions and the versioned Luau API. [Governance](GOVERNANCE.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [Anatomy, voice and treats proposal](proposals/OPC-0002-anatomy-voice-treats.md)

Run `lune run tools/check.luau my-card.json` or `lune run tools/vectors.luau` from the checkout. The versioned JSON Schema checks single cards. The vectors also exercise wire rules, catalog identity and runtime admission. [Schema](spec/0.1/pet-card.schema.json) · [Licensing](LICENSING.md)

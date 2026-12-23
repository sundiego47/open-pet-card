# Open Pet Card · v0.3 draft

> **One small JSON card per pet, so any Roblox game can read it.**
> The card says what the pet is, what it can wear, what moves it knows, how you got it, and how another game checks that you own it. It never carries code or stats.

| | |
|---|---|
| **Version** | 0.3 (draft, open for comments). New in 0.3: the rigs in [§6](#6-the-standard-rig) are now written from the bones our shipped pets really have, so there is one for birds, reptiles, fish and the rest, and each says which bones may be missing. See [what changed](#what-03-changed). Every older card is still valid. |
| **Home** | [github.com/sundiego47/open-pet-card](https://github.com/sundiego47/open-pet-card) · comments and ideas in its Issues and Discussions |
| **Status** | Penny & Friends exports 105 pet cards and checks them, and the bones of every shipped body, with a local regression test. The two editions have a TEST-gated visiting-pet reader. |
| **Schema** | [`pet-card.schema.json`](schema/pet-card.schema.json) (JSON Schema 2020-12) |
| **Checker** | `lune run tools/check.luau <file.json>` |
| **Example catalog** | [`pennyfriends.cards.json`](examples/pennyfriends.cards.json), generated from the game's own pet lists |

---

## Contents

1. [Why this exists](#1-why-this-exists)
2. [The four layers](#2-the-four-layers)
3. [A card, field by field](#3-a-card-field-by-field)
4. [Example: Querb](#4-example-querb)
5. [Wear slots](#5-wear-slots)
6. [The standard rig](#6-the-standard-rig)
7. [Proving ownership from another game](#7-proving-ownership-from-another-game)
8. [The rules](#8-the-rules)
9. [Versions and extensions](#9-versions-and-extensions)
10. [Tools](#10-tools)
11. [Rollout](#11-rollout)
12. [Open questions](#12-open-questions)

---

## 1. Why this exists

Roblox has no shared pet format. Every pet game keeps its own Lua table of pets, its own models and its own save data, so a pet is stuck in the game it came from, and an outfit made for one pet never fits another game's pets.

The only shared standards are for meshes (FBX, glTF) and for avatar clothing (Layered Clothing). Neither covers what a pet *is*: its species, its colours, what it can wear, what it knows.

This card fills that gap. It stays small on purpose: it describes a pet, and each game keeps full control of how that pet behaves.

---

## 2. The four layers

| # | Layer | What it is | Status in v0.3 |
|:-:|---|---|---|
| 1 | **Pet card** | A JSON record per pet: id, name, species, body, colours, wear slots, moves, how you get it. | **Defined** (this doc + schema) |
| 2 | **Model pack** | The pet's model, built on a standard rig: fixed bone names and animation names, and where things are worn. | **Drafted** (§6): two four-legged skeletons and eight other bodies, all with a live face. Template Package not published yet. |
| 3 | **Proof of ownership** | How another game checks you own the pet: a badge, a UGC item, or a signed token. | **Defined** (§7). Badge works today. |
| 4 | **Game code** | What a move does, how fast a pet is, what it costs. | **Never in the card.** Each game decides. |

```
   ┌────────────┐      ┌──────────────┐      ┌───────────────┐      ┌─────────────┐
   │ 1 Pet card │ ───▶ │ 2 Model pack │ ───▶ │ 3 Ownership   │ ───▶ │ 4 Your game │
   │   (JSON)   │      │  (std rig)   │      │ badge/UGC/tok │      │ its own code│
   └────────────┘      └──────────────┘      └───────────────┘      └─────────────┘
```

---

## 3. A card, field by field

**Required:** `opc` · `id` · `name` · `species` · `body` · `colors` · `wear` · `acquire` · `portable` · `proof` · `source`

### Who the pet is

| Field | Req | Type | Meaning |
|---|:-:|---|---|
| `opc` | ✅ | `"0.3"` | Format version. Readers accept `"0.1"` and `"0.2"` too. |
| `id` | ✅ | `creator/pet` | Permanent id, lowercase letters, digits and dashes. The prefix must equal `source.creator`, so two games can never clash. **Never change it**: saves and other games key on it. |
| `name` | ✅ | text ≤ 40 | What players see. Can change. |
| `title` | | text ≤ 80 | Long name, e.g. "Querb the Aurora Alien". |
| `species` | ✅ | text ≤ 40 | "poodle", "corgi", "aurora alien". Free text. |
| `body` | ✅ | enum | What shape of animal: `quad` `upright` `bird` `snake` `lizard` `turtle` `frog` `fish` `crab` `sloth` `other`. The bones are `model.rig`'s job: our koala is `upright` on a four-legged rig. |
| `rarity` | | enum | `common` `uncommon` `rare` `epic` `legendary`. Leave it out if your game has no rarity for this pet. |
| `blurb` | | text ≤ 300 | One or two lines about the pet. |
| `origin` | | text ≤ 60 | Where it's from ("Wales", "the Northern Lights"). |

### How it looks

| Field | Req | Type | Meaning |
|---|:-:|---|---|
| `colors.coat` | ✅ | `#rrggbb` | Main colour. |
| `colors.accent` | | `#rrggbb` | Second colour. |
| `colors.extra` | | up to 8 × `#rrggbb` | Any more. |
| `dyeSlots` | | `["coat","accent"]` | Which colours a game may let players recolour. |
| `size.length` | | studs (0–100] | Nose to tail tip, standing in its game at scale 1. Measure the model, not its trunk. `size.unit` is always `"studs"`. |
| `model.rig` | | `opc-<body>-<n>` | The rig the model's bones follow (§6), e.g. `opc-quad-1`. Leave `model` out for a pet built from plain parts with no bones. |
| `model.asset` | | asset id | A public model or Package, if there is one. |

### What it can do

| Field | Req | Type | Meaning |
|---|:-:|---|---|
| `wear` | ✅ | list of slots | Which wear slots its body has (§5). `[]` if it wears nothing. |
| `moves` | | up to 16 | `{ id, name, icon?, legendary? }`. **Names only.** A game that knows the move id plays its own version, and one that doesn't skips it. |

### Where it came from, and whether it can leave

| Field | Req | Type | Meaning |
|---|:-:|---|---|
| `acquire` | ✅ | enum | `free` (everyone has it) · `earned` (play) · `event` (timed drop) · `softCurrency` (in-game money that Robux can buy) · `robux` |
| `portable` | ✅ | enum | `none` (stays in its game) · `cosmetic` (other games may show it, with no stats) |
| `proof` | ✅ | object | How another game checks ownership (§7). `{ "kind": "none" }` when not needed. |
| `source` | ✅ | object | `{ creator, game, universes? }` |
| `x` | | object | Your own data, keyed by creator: `{ "pennyfriends": { ... } }`. Other games ignore it. |

---

## 4. Example: Querb

Querb, the legendary Aurora Alien from the Black Friday login drop. The game requests the *Aurora First Contact* badge after the pet is saved, outside Studio. The after-hours baker’s dozen grant wrote the pet alone. On a later join the home edition checks the saved pet and retries the badge. A visitor needs the badge before another edition can display Querb.

```json
{
  "opc": "0.3",
  "id": "pennyfriends/auroraalien",
  "name": "Querb",
  "title": "Querb the Aurora Alien",
  "species": "aurora alien",
  "body": "quad",
  "rarity": "legendary",
  "origin": "the Northern Lights",
  "colors": { "coat": "#4af7c9", "accent": "#5fcfff", "extra": ["#917dff", "#f590e4"] },
  "wear": [],
  "moves": [
    { "id": "dialhome", "name": "Dial Home", "icon": "📡" },
    { "id": "starcatch", "name": "Star Catch", "icon": "🌟" },
    { "id": "skypaint", "name": "Paint the Sky", "icon": "🌌", "legendary": true }
  ],
  "acquire": "event",
  "portable": "cosmetic",
  "proof": {
    "kind": "badge",
    "badges": [
      { "universe": 10775431255, "badge": 2033495139849322 },
      { "universe": 10774468435, "badge": 3232743144201515 }
    ]
  },
  "source": { "creator": "pennyfriends", "game": "Penny & Friends Pet Adventures", "universes": [10775431255, 10774468435] }
}
```

*(Shortened: the real card lists all 7 of Querb's moves and his blurb. He is built from parts, so he has no `model`. See [`pennyfriends.cards.json`](examples/pennyfriends.cards.json).)*

---

## 5. Wear slots

A slot is a place on the body where one item goes. **The card's `wear` list says which ones a pet has.** A pet whose body has no level back, like a sitting koala, simply doesn't list `back` or `body`.

| Slot | What goes there | Rides on | Penny & Friends shop |
|---|---|---|---|
| `head` | hats, crowns, helmets | the head | 🎩 Hat Shop |
| `face` | glasses, masks | the head, between the eyes | 🕶️ Specs Bar |
| `neck` | collars, bandanas, scarves | the neck (the head, on a body with no neck bone) | 💎 Collar Case |
| `back` | capes, wings, saddles | the trunk | 🦸 Cape Closet |
| `body` | coats, sweaters | the trunk | 🧥 Coat Rack |
| `paws` | booties (one on each paw) | each leg's last bone | 👢 Bootie Bench |

**Where exactly a slot sits is a *spot*:** a bone, an offset from the middle of the body, and a size, with every length a **fraction of the body's height**, so the spot holds at any scale. Two ways to give one:

| Way | How | Who does it |
|---|---|---|
| In the model | an `Attachment` named `OPC_head`, `OPC_face`, `OPC_neck`, `OPC_back`, `OPC_body`, `OPC_pawFL`, `OPC_pawFR`, `OPC_pawBL` or `OPC_pawBR` | anyone who wants other games' items to fit without measuring |
| In the game | a table of spots, measured on each body | Penny & Friends. **None of our models has the attachments** |

So a reader looks for the attachment first, and measures the body when it isn't there.

- **A new head needs new spots.** When we rebuilt our pets' faces, the glasses alone had to move on 48 of them.
- **Cloth isn't hung on a spot.** Our coats, capes and booties can be a skinned mesh cut for one body and moved by that body's bones. It fits that body and no other.

---

## 6. The standard rig

> **Draft, written from what shipped.** We read the bones back from Roblox for every pet body in our game, and these tables are what they have. The template Package isn't published yet.

| Rig | For | Trunk |
|---|---|---|
| [`opc-quad-0`](#opc-quad-0-four-legged-the-long-skeleton) | four-legged and upright pets that play animation clips | the long skeleton, three bones a leg |
| [`opc-quad-1`](#opc-quad-1-the-same-pet-with-a-live-face) | the same, with a live face | the long skeleton |
| [`opc-quad-2`](#opc-quad-2-four-legged-the-short-skeleton) | four-legged and upright pets moved by code, with a live face | the short skeleton, one bone a leg |
| [`opc-bird-1` · `opc-lizard-1` · `opc-turtle-1` · `opc-frog-1` · `opc-snake-1` · `opc-fish-1` · `opc-crab-1` · `opc-sloth-1`](#the-other-bodies) | everyone else, with a live face | their own short skeletons |

**Three rules for reading any of them:**

1. **Look a bone up, never assume it.** Each rig has bones that are always there and bones that are there *when the animal has the part*. Roblox drops a bone that no point of the mesh hangs on, so a guinea pig arrives without ears or a tail.
2. **Bones can hang on a second part.** A model with two meshes (a fish and its bowl) comes in with its bones under a separate `RootPart`.
3. **Ignore bones you don't know.**

### `opc-quad-0`: four-legged, the long skeleton

| Group | Bones | |
|---|---|---|
| Spine | `Root` → `Hips` → `Spine` → `Chest` → `Neck` → `Head` | always |
| Front legs | `Chest` → `ForeUpL` → `ForeLoL` → `ForePawL` · `Chest` → `ForeUpR` → `ForeLoR` → `ForePawR` | always |
| Back legs | `Hips` → `HindUpL` → `HindLoL` → `HindPawL` · `Hips` → `HindUpR` → `HindLoR` → `HindPawR` | always |
| Jaw | `Head` → `Jaw` | when it has one: some cats don't |
| Ears | `Head` → `EarL` · `EarR` | when it has them |
| Tail | `Hips` → `Tail1` → `Tail2` (longer tails continue `Tail3`, `Tail4`…) | when it has one |

### `opc-quad-1`: the same pet with a live face

`opc-quad-0` plus the face bones. **An `opc-quad-1` pet is also a valid `opc-quad-0` pet:** a game that only knows the old rig plays its clips as before and the face holds its sculpted look.

| Bone | Parent | | Sits at | Does |
|---|---|---|---|---|
| `EyeL` `EyeR` | `Head` | always | the centre of each eyeball | turns to look. Real balls, with the iris and glint painted on |
| `LidUpL` `LidUpR` | `Head` | always | the same centre as the eye | pitches down over the eye to blink, rolls to look sad or cross |
| `LidLoL` `LidLoR` | `Head` | always | the same centre as the eye | pitches up: a squint, or a happy closed eye |
| `Chin` | `Jaw` or `Head` | always | the hinge of the mouth | pitches down to open a real mouth, with an inside |
| `Tongue1` → `Tongue2` → `Tongue3` | `Chin` | always | root, middle and tip of the tongue | slides out, hangs, curls up to the nose |
| `BrowL` `BrowR` | `Head` | when it has brows | the middle of each brow | slides up and down, rolls |
| `LipL` `LipR` | `Head` | when it has lips (a platypus doesn't) | each corner of the mouth | slides up for a smile, down for a frown |
| `Nose` | `Head` | when it moves | the nose | a twitch |

**Check the `Chin`'s parent; a `Jaw` bone doesn't settle it.** On most pets with a `Jaw` the chin hangs on it, so a bark clip opens the mouth. Some of our cats have a `Jaw` and still hang the chin on `Head`: there the clip's jaw opens nothing, and your code has to turn the `Chin`.

### `opc-quad-2`: four-legged, the short skeleton

One bone a leg and no hips. About half of our four-legged pets are on it. The face bones are `opc-quad-1`'s, with the `Chin` always on `Head`.

| Group | Bones | |
|---|---|---|
| Trunk | `Body` → `Neck` → `Head` | always |
| Legs | `Body` → `LegFL` · `LegFR` · `LegBL` · `LegBR` | always |
| Ears | `Head` → `Ear_L` · `Ear_R` (with the underscore) | when they move |
| Tail | `Body` → `Tail` → `Tail2` → `Tail3` → `Tail4` | when it has one, as many as it needs |

**It plays no clips.** Clips made for the long skeleton don't fit it: the game swings these bones itself.

### The other bodies

Every one has `Body` and `Head`, both eyes (`EyeL` `EyeR`) and a `Chin` on the `Head`. The rest:

| Rig | Always | When the animal has it | Its face |
|---|---|---|---|
| `opc-bird-1` | `Body` → `Head` · `LegBL` · `LegBR` | `Body` → `WingL` · `WingR` · `Tail`. Long legs that fold: `LegBL` → `AnkleL` → `ToeL` · `LegBR` → `AnkleR` → `ToeR`. A long neck that bends: `Body` → `Neck` → `Neck2` → `Neck3` → `Head` | lids and tongue. **A beak:** `Chin` is the lower half, `Nose` the upper half, and both pitch open. `LipL` `LipR` puff the cheeks, `BrowL` `BrowR` raise a crest |
| `opc-lizard-1` | `Body` → `Neck` → `Head` · four legs as `opc-quad-2` | `Body` → `Tail` → `Tail2`… · `Chin` → `Throat` | lids and tongue. No lips, brows or nose. A chameleon's lids hang on its `EyeL` and `EyeR`, and turn with them |
| `opc-turtle-1` | the same as the lizard | `Body` → `Tail` · `Chin` → `Throat` | lids and tongue |
| `opc-frog-1` | `Body` → `Head` · four legs | `LegBL` → `KneeL` → `AnkleL` · `LegBR` → `KneeR` → `AnkleR` · `Chin` → `Throat` | lids and tongue |
| `opc-snake-1` | `Body` → `Seg1` → `Seg2` → … · `Seg1` → `Head` | | tongue, **no lids** |
| `opc-fish-1` | `Body` → `Head` | see below | **no tongue**, and no lids except the octopus |
| `opc-crab-1` | `Body` → `Head` · `ClawL` · `ClawR` · `LegFL` · `LegFR` · `Head` → `StalkL` → `EyeL` · `StalkR` → `EyeR` | `ClawL` → `PincerL` · `ClawR` → `PincerR` · on the `Head`: feelers `FeelL` `FeelR` `AntL` `AntR`, mouth feet `MothL` `MothR` | **eyes on stalks**, no lids, no tongue |
| `opc-sloth-1` | `Body` → `Head` · four legs (no neck) | | all of `opc-quad-1`'s |

`opc-fish-1` is everything that lives in the bowl, so it has the most optional bones:

| Animal | Bones |
|---|---|
| any of them | `Body` → `Tail` · `FinL` · `FinR` · `Head` → `LipL` · `LipR` · `Nose` |
| fish | `Head` → `GillL` · `GillR` |
| puffer | `Body` → `PuffL` · `PuffR` · `PuffT` · `PuffB`, each with its `SpikeL` · `SpikeR` · `SpikeT` · `SpikeB`. Its `FinL` and `FinR` hang on `PuffL` and `PuffR` |
| seahorse | `Body` → `Dorsal` |
| axolotl | `Head` → `GillL1` `GillL2` `GillL3` · `GillR1` `GillR2` `GillR3` · `Body` → `PadFL` `PadFR` `PadBL` `PadBR` |
| octopus | `Body` → `Mantle` · arms `ArmL1` `ArmL2` `ArmL3` `ArmL4` · `ArmR1` `ArmR2` `ArmR3` `ArmR4`, each with its tip `TipL1` `TipL2` `TipL3` `TipL4` · `TipR1` `TipR2` `TipR3` `TipR4`. Lids `LidUpL` `LidUpR` `LidLoL` `LidLoR` |

### How a face moves

| Rule | Value |
|---|---|
| Turns | given in the model's own axes: X pitch (+ is up), Y yaw (+ is to its left), Z roll. The pet's left is −X. If a bone rests turned, undo it: `Transform = rest:Inverse() * turn * rest` |
| Slides | measured in **eye widths**: the distance from `EyeL` to `EyeR`. A smile that lifts the lips 0.15 works on a hamster and a husky |
| At rest | **mouth shut, tongue in, no smile** (Penny keeps a hint of one). Smiling, panting and a tongue out are things a pet *does*: running, being petted, barking |
| Chin | 0° is shut and is how it rests. About 15° pants, up to 38° is a yawn or a loud call |
| Tongue | at 0 it lies inside. Never slide it out further than the chin is open for. The one exception is a thin tongue that comes through a shut mouth: a snake's |
| Body clips | never key a face bone. The face may turn `Head`, `EarL`, `EarR` and `Jaw` as well: add that on top of the clip, where the clip is applied, so a hat on `Head` goes with it |

**Lids depend on the animal.** Degrees from straight ahead, + is up:

| Face | Upper lid rests | Lower lid rests | They meet | Hinge turned out to the side |
|---|:-:|:-:|:-:|:-:|
| dogs, cats, furry pets | 52° | −46° | −22° | 0° |
| birds | 52° | −46° | 8° (owl −22°) | 8° to 24° |
| lizards, turtles, frogs | 72° | −64° | 8° | 38° to 60° |
| chameleon | 52° | −46° | 8° | 60° |
| octopus | 52° | −46° | about −5° | 0° |

So a dog shuts its eye with the upper lid pitched −74° and the lower one +24°. **The hinge** is for eyes on the sides of a head: turn the lid's axis out by that much before you pitch it, or the shut eye leaves a gap. It is set for each body.

**Mood names.** A card carries none of this. These are the names our own face uses, offered so that games can share poses:
`look` · `blink` · `wink` · `smile` · `grin` · `sad` · `cross` · `surprised` · `pant` · `bark` · `snarl` · `yawn` · `lick` · `sniff` · `eat` · `drink` · `asleep`

### Facing and scale

| Rule | Value |
|---|---|
| Faces | −Z (Roblox's forward) |
| Stands on | y = 0, once your game has placed it. A sloth hangs and a fish floats in its bowl |
| Scale 1 | `size.length` studs, nose to tail tip |
| As imported | **trust neither the size nor the origin.** Our models come in at about a hundredth of their size, centred on the body. Scale to `size.length`, then put the lowest point on the floor |

### Animation names

For the long skeleton, `opc-quad-0` and `opc-quad-1`. The other rigs have no clips: the game moves their bones.

| Name | Required | What |
|---|:-:|---|
| `idle` | ✅ | standing, breathing |
| `run` | ✅ | moving (a game scales its speed) |
| `jump` | ✅ | in the air |
| `sit` | | sitting |
| `sphinx` | | lying down, head up |
| `snooze_curl` | | asleep |
| `eat` · `drink` | | at a bowl |

### What 0.3 changed

| 0.2 said | What our pets really have | 0.3 says |
|---|---|---|
| `opc-quad-1` always has 38 bones | several arrive without ears, a tail, a jaw or brows | those bones are there when the animal has the part |
| `Chin` hangs on `Jaw` when there is one | four cats have a `Jaw` and a `Chin` on `Head` | either; check |
| every four-legged pet is on the long skeleton | about half are on a shorter one | `opc-quad-2` |
| `opc-bird-0`, `opc-snake-0` and the rest, named on cards and never defined | birds, reptiles, sea pets and the sloth have their own bones and faces | a `-1` rig for each. Read an old `-0` as the same bones with no face |
| a mouth rests 5° open | they rest shut | 0° |
| one set of lid angles | side-facing eyes need others | a table by animal |
| a slot is an `Attachment` in the model | none of our models has one | a spot, from the model or measured |
| `size.length` is nose to tail | our cards gave the trunk alone | the same meaning; the cards are now measured |

If you wrote a face script for 0.2, check each bone exists before you use it.

---

## 7. Proving ownership from another game

Roblox locks each game's save data to that game, so game B can **never** read game A's inventory. B can check two things in A from anywhere, though: **badges** and **owned items**. A card's `proof` says which to check.

| `proof.kind` | Game B checks | Good for | Works today |
|---|---|---|:-:|
| `badge` | `BadgeService:UserHasBadgeAsync(userId, badge)` for any listed badge | event pets, earned pets | ✅ |
| `ugc` | `MarketplaceService:PlayerOwnsAsset(player, assetId)` | pets tied to a free UGC item | ✅ |
| `token` | a signed token from `issuer` (an https server run by the creator) | serial numbers, trade history | needs a server |
| `none` | nothing | pets that never travel, or that every player gets free | n/a |

```lua
-- game B: does this player own the card's pet?
local BadgeService = game:GetService("BadgeService")
local function owns(player, card)
	if card.proof.kind == "badge" then
		for _, b in card.proof.badges do
			local ok, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, b.badge)
			if ok and has then return true end
		end
	end
	return false
end
```

---

## 8. The rules

A card that breaks any of these fails the checker.

| # | Rule | Why |
|:-:|---|---|
| 1 | **Paid pets never travel.** `acquire` `robux` or `softCurrency` ⇒ `portable: "none"`. | Keeps every game inside Roblox's rules for paid and paid-random items. In-game money counts as paid when Robux can buy it. |
| 2 | **A travelling pet must be provable.** `portable: "cosmetic"` ⇒ a real `proof`, unless `acquire` is `free`. | Otherwise anyone could claim anything. |
| 3 | **Travelling pets are cosmetic only.** A receiving game shows the pet and may give it its own moves, with no speed, power or currency effects. | No one drops an overpowered pet into someone else's game. |
| 4 | **Ids are permanent** and start with the creator. | Saves and other games key on them. |
| 5 | **No code, no stats** in a card. Moves are names. | Each game owns its behaviour. |
| 6 | **Readers ignore what they don't know.** Writers put their own data under `x.<creator>`. | Old games keep working when the format grows. |

---

## 9. Versions and extensions

| Change | Version bump | Old readers |
|---|---|---|
| A new optional field, a new enum value at the end, a new rig template | 0.3 → 0.4 | keep working (they ignore it) |
| Correcting a draft rig to match real models | 0.2 → 0.3 | cards still read; code that moves bones must look each one up |
| Renaming or removing a field, changing a meaning | 0.x → 1.0 | must update |

Your own data goes under `x`, keyed by your creator name:

```json
"x": { "pennyfriends": { "key": "corgi", "skin": "kit:corgi", "habitat": "dogs" } }
```

---

## 10. Tools

| Command | What it does |
|---|---|
| `lune run tools/check.luau <file.json> …` | Checks any card file (a single card, a list, or `{ "cards": [...] }`). Prints every problem, exits 1 if any. |
| *(Penny & Friends only)* | Our catalog is generated from the game's own pet lists by an exporter that lives with the game. |
| *(Penny & Friends only)* | Local regression test in the game repo: every pet exports, every shipped body matches its rig, the catalog is current, and the rules hold. |
| any JSON Schema tool + `pet-card.schema.json` | Same rules, outside Lune. |

The rules live in one file, `tools/opc.luau`, which the checker uses. Penny & Friends' exporter and local test use the same file. `OPC.checkBones(rig, bones)` in it tells you how a model differs from a rig.

---

## 11. Rollout

| Step | What | Who | Status |
|:-:|---|---|---|
| 1 | Define the card, schema and checker; export all our pets | Penny & Friends | ✅ done |
| 2 | Our own games share pets through cards: Palace ↔ Pet Adventures (Penny’s Rescue is a story mode) | Penny & Friends | Implemented behind the TEST-only default; real joins pending |
| 3 | One partner game honours Penny pets and we honour theirs | Penny & Friends + 1 dev | |
| 4 | Publish the spec on GitHub, open for comments | everyone | ✅ done |
| 5 | Rigs with a live face, for every kind of body | Penny & Friends | Names and rules here. Penny and every Pet Store pet have one; the newest faces are still in testing |
| 6 | Publish the `opc-quad-1` and `opc-quad-2` rig templates as free Roblox Packages | Penny & Friends | |

---

Palace (10774468435) and Pet Adventures (10775431255) keep separate saves. Palace TEST (10775004961) exercises the Palace side and checks the Pet Adventures badge. A native save takes precedence and can recover its home badge. With foreign proof alone, Querb appears in Locker → Pets with his source edition and a walk button. The visitor lasts for the session and disappears on a failed recheck. The four free run-as characters already exist in both games. Snowball (Run-as) and the 149 Robux Snowball (Shop Friend) have distinct card ids. The shop friend stays home.

## 12. Open questions

1. **Rarity scale.** Five levels is the common pattern. Do games need `mythic` or a numeric tier?
2. **Move ids.** Should there be a shared starter list (`sit`, `rollover`, `playbow`…) so the same trick lights up everywhere?
3. **Token proofs.** Who runs the issuer for small creators? One shared service, or each creator their own?
4. **Two four-legged skeletons.** Should new pets all use the long one, or is the short one worth keeping for small games?
5. **Per-body numbers.** The lids' hinge and the wear spots differ on every body. Should a card carry them, so another game doesn't have to measure?
6. **Discovery.** Where do cards live so other games can find them: a Package per creator, a public URL, or both?

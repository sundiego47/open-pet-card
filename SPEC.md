# Open Pet Card · v0.2 draft

> **One small JSON card per pet, so any Roblox game can read it.**
> The card says what the pet is, what it can wear, what moves it knows, how you got it, and how another game checks that you own it. It never carries code or stats.

| | |
|---|---|
| **Version** | 0.2 (draft, open for comments). New in 0.2: [`opc-quad-1`](#opc-quad-1-the-same-pet-with-a-live-face-38-bones), a rig with a face that moves. Every 0.1 card is still valid. |
| **Home** | [github.com/sundiego47/open-pet-card](https://github.com/sundiego47/open-pet-card) · comments and ideas in its Issues and Discussions |
| **Status** | Penny & Friends exports 105 pet cards and checks them with a local regression test. The two editions have a TEST-gated visiting-pet reader. |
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

| # | Layer | What it is | Status in v0.2 |
|:-:|---|---|---|
| 1 | **Pet card** | A JSON record per pet: id, name, species, body, colours, wear slots, moves, how you get it. | **Defined** (this doc + schema) |
| 2 | **Model pack** | The pet's model, built on a standard rig: fixed bone names, attachment names and animation names. | **Drafted** from Penny's skeleton, now with a live face (§6). Template Package not published yet. |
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
| `opc` | ✅ | `"0.2"` | Format version. Readers accept `"0.1"` too. |
| `id` | ✅ | `creator/pet` | Permanent id, lowercase letters, digits and dashes. The prefix must equal `source.creator`, so two games can never clash. **Never change it**: saves and other games key on it. |
| `name` | ✅ | text ≤ 40 | What players see. Can change. |
| `title` | | text ≤ 80 | Long name, e.g. "Querb the Aurora Alien". |
| `species` | ✅ | text ≤ 40 | "poodle", "corgi", "aurora alien". Free text. |
| `body` | ✅ | enum | Body plan: `quad` `upright` `bird` `snake` `lizard` `turtle` `frog` `fish` `crab` `sloth` `other`. Picks the rig (§6). |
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
| `size.length` | | studs (0–100] | Nose to tail, at scale 1. `size.unit` is always `"studs"`. |
| `model.rig` | | `opc-<body>-<n>` | The rig template the model follows, e.g. `opc-quad-0`, or `opc-quad-1` when it has a live face. |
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
  "opc": "0.2",
  "id": "pennyfriends/auroraalien",
  "name": "Querb",
  "title": "Querb the Aurora Alien",
  "species": "aurora alien",
  "body": "quad",
  "rarity": "legendary",
  "origin": "the Northern Lights",
  "colors": { "coat": "#4af7c9", "accent": "#5fcfff", "extra": ["#917dff", "#f590e4"] },
  "size": { "length": 1.34, "unit": "studs" },
  "wear": [],
  "moves": [
    { "id": "dialhome", "name": "Dial Home", "icon": "📡" },
    { "id": "starcatch", "name": "Star Catch", "icon": "🌟" },
    { "id": "skypaint", "name": "Paint the Sky", "icon": "🌌", "legendary": true }
  ],
  "model": { "rig": "opc-quad-0" },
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

*(Shortened: the real card lists all 7 of Querb's moves and his blurb. See [`pennyfriends.cards.json`](examples/pennyfriends.cards.json).)*

---

## 5. Wear slots

A slot is a place on the body where one item goes. A model offers a slot by having an `Attachment` with the slot's name (§6). A pet whose body has no level back, like a sitting koala, simply doesn't list `back` or `body`.

| Slot | What goes there | Attachment | Penny & Friends shop |
|---|---|---|---|
| `head` | hats, crowns, helmets | `OPC_head` | 🎩 Hat Shop |
| `face` | glasses, masks | `OPC_face` | 🕶️ Specs Bar |
| `neck` | collars, bandanas, scarves | `OPC_neck` | 💎 Collar Case |
| `back` | capes, wings, saddles | `OPC_back` | 🦸 Cape Closet |
| `body` | coats, sweaters | `OPC_body` | 🧥 Coat Rack |
| `paws` | booties (one on each paw) | `OPC_pawFL` `OPC_pawFR` `OPC_pawBL` `OPC_pawBR` | 👢 Bootie Bench |

**Penny & Friends today:**

| Wears | Pets |
|---|:-:|
| all 6 slots | 63 |
| 5 | 4 |
| 4 | 12 |
| 3 | 12 |
| 2 | 8 |
| none yet | 5 (both Snowballs, Pepper, Chicken, Querb) |

---

## 6. The standard rig

> **Draft.** These names come from Penny's own skeleton, which 39 Pet Store pets share in our game. Those 39 and Penny also have the live face of `opc-quad-1`, in testing. The template Package isn't published yet.

### `opc-quad-0`: four-legged pets (23 bones)

| Group | Bones |
|---|---|
| Spine | `Root` → `Hips` → `Spine` → `Chest` → `Neck` → `Head` → `Jaw` |
| Ears | `EarL` · `EarR` |
| Front legs | `ForeUpL` → `ForeLoL` → `ForePawL` · `ForeUpR` → `ForeLoR` → `ForePawR` |
| Back legs | `HindUpL` → `HindLoL` → `HindPawL` · `HindUpR` → `HindLoR` → `HindPawR` |
| Tail | `Tail1` → `Tail2` (longer tails continue `Tail3`, `Tail4`…) |

### `opc-quad-1`: the same pet with a live face (38 bones)

Every bone of `opc-quad-0` with the same names and parents, plus 15 face bones. **An `opc-quad-1` pet is also a valid `opc-quad-0` pet:** a game that only knows the old rig plays its clips as before and the face holds its sculpted look.

| Bone | Parent | Sits at | Does |
|---|---|---|---|
| `EyeL` `EyeR` | `Head` | the centre of each eyeball | turns to look. Real balls, with the iris and glint painted on |
| `LidUpL` `LidUpR` | `Head` | the same centre as the eye | pitches down over the eye to blink, rolls to look sad or cross |
| `LidLoL` `LidLoR` | `Head` | the same centre as the eye | pitches up: a squint, or a happy closed eye |
| `BrowL` `BrowR` | `Head` | the middle of each brow | slides up and down, rolls |
| `LipL` `LipR` | `Head` | each corner of the mouth | slides up for a smile, down for a frown |
| `Nose` | `Head` | the nose | a twitch |
| `Chin` | `Jaw` (or `Head` when there's no `Jaw`) | the hinge of the mouth | pitches down to open a real mouth, with an inside |
| `Tongue1` → `Tongue2` → `Tongue3` | `Chin` | root, middle and tip of the tongue | slides out, hangs, curls up to the nose |

**How they're built, so one face script fits every pet:**

| Rule | Value |
|---|---|
| Turns | given in the model's own axes: X pitch (+ is up), Y yaw (+ is to its left), Z roll. The pet's left is −X. If a bone rests turned, undo it: `Transform = rest:Inverse() * turn * rest` |
| Slides | measured in **eye widths**: the distance from `EyeL` to `EyeR`. A smile that lifts the lips 0.15 works on a hamster and a husky |
| Lids at rest | the eye is open: the upper lid's edge sits 52° above straight ahead, the lower one's 46° below |
| Lids shut | both edges meet 22° below straight ahead. So shut = upper lid pitched −74°, lower lid +24° |
| Chin | 0° is shut. 5° rests, 15° pants, 35° is the widest yawn |
| Tongue | at 0 it lies inside. Never slide it out further than the chin is open for |
| Body clips | never key a face bone. Head and ear turns from the face go on top of the clip's, where the clip is applied, so a hat on `Head` goes with them |

**Mood names.** A card carries none of this. These are the names our own face uses, offered so that games can share poses:
`look` · `blink` · `wink` · `smile` · `grin` · `sad` · `cross` · `surprised` · `pant` · `bark` · `yawn` · `lick` · `sniff` · `eat` · `drink` · `asleep`

### Facing and scale

| Rule | Value |
|---|---|
| Faces | −Z (Roblox's forward) |
| Stands on | y = 0 |
| Scale 1 | `size.length` studs nose to tail |

### Animation names

| Name | Required | What |
|---|:-:|---|
| `idle` | ✅ | standing, breathing |
| `run` | ✅ | moving (a game scales its speed) |
| `jump` | ✅ | in the air |
| `sit` | | sitting |
| `sphinx` | | lying down, head up |
| `snooze_curl` | | asleep |
| `eat` · `drink` | | at a bowl |

Other bodies (`bird`, `snake`, `fish`…) get their own `opc-<body>-0` templates in a later version.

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
| A new optional field, a new enum value at the end, a new rig template | 0.2 → 0.3 | keep working (they ignore it) |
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
| *(Penny & Friends only)* | Local regression test in the game repo: every pet exports, the catalog is current, and the rules hold. |
| any JSON Schema tool + `pet-card.schema.json` | Same rules, outside Lune. |

The rules live in one file, `tools/opc.luau`, which the checker uses. Penny & Friends' exporter and local test use the same file.

---

## 11. Rollout

| Step | What | Who | Status |
|:-:|---|---|---|
| 1 | Define the card, schema and checker; export all our pets | Penny & Friends | ✅ done |
| 2 | Our own games share pets through cards: Palace ↔ Pet Adventures (Penny’s Rescue is a story mode) | Penny & Friends | Implemented behind the TEST-only default; real joins pending |
| 3 | One partner game honours Penny pets and we honour theirs | Penny & Friends + 1 dev | |
| 4 | Publish the spec on GitHub, open for comments | everyone | ✅ done |
| 5 | A rig with a live face, `opc-quad-1` | Penny & Friends | Names and rules here; 72 of our pets have the face (40 on this skeleton, 32 on an older one), in testing |
| 6 | Publish the `opc-quad-1` rig template as a free Roblox Package | Penny & Friends | |

---

Palace (10774468435) and Pet Adventures (10775431255) keep separate saves. Palace TEST (10775004961) exercises the Palace side and checks the Pet Adventures badge. A native save takes precedence and can recover its home badge. With foreign proof alone, Querb appears in Locker → Pets with his source edition and a walk button. The visitor lasts for the session and disappears on a failed recheck. The four free run-as characters already exist in both games. Snowball (Run-as) and the 149 Robux Snowball (Shop Friend) have distinct card ids. The shop friend stays home.

## 12. Open questions

1. **Rarity scale.** Five levels is the common pattern. Do games need `mythic` or a numeric tier?
2. **Move ids.** Should there be a shared starter list (`sit`, `rollover`, `playbow`…) so the same trick lights up everywhere?
3. **Token proofs.** Who runs the issuer for small creators? One shared service, or each creator their own?
4. **Other bodies.** Which rig comes after quad: bird or fish?
5. **Faces on other bodies.** Birds, reptiles and fish could share the eye and lid bones. Do beaks get a `Chin` and no lips?
6. **Discovery.** Where do cards live so other games can find them: a Package per creator, a public URL, or both?

# Open Pet Card

**One small JSON card per pet, so any Roblox game can read it.**

Every Roblox pet game keeps its pets in its own Lua table, its own models and its own save data. A pet can never leave the game it came from, and an outfit made for one game's pets never fits another's. Open Pet Card is a draft shared format to change that.

> **Status: v0.2 draft, open for comments.** New in 0.2: [`opc-quad-1`](SPEC.md#opc-quad-1-the-same-pet-with-a-live-face-38-bones), a rig whose face moves: eyes that look, lids that blink, a mouth that opens. Every 0.1 card is still valid. Penny & Friends exports 105 cards and runs a local regression test. Its Palace and Pet Adventures editions have a TEST-gated visiting-pet reader.

## Try it in Roblox

**[Open Pet Market](https://www.roblox.com/games/111227315077762)** is this project's own experience (16+). Walk in and the pet you're wearing goes on show. Paste a card into the pet checker, make one for your own pet, or set up a kiosk for the pets you make. How it works and how to add yours: [`market/`](market/).

## The four layers

| | Layer | What it is |
|:-:|---|---|
| 1 | **Pet card** | A small JSON record: a permanent `creator/pet` id, species, body plan, colours, wear slots, move names, how you got it, and whether it may travel. |
| 2 | **Standard rig** | Fixed bone, attachment and animation names, so outfits fit any pet built on it. The first one, `opc-quad-0`, is a real 23-bone quadruped skeleton already shared by 39 pets. `opc-quad-1` adds 15 face bones to it, so one face script brings any pet to life. |
| 3 | **Ownership proof** | Games can't read each other's DataStores, so ownership is a badge, a UGC item, or a signed token. Badges work today with `UserHasBadgeAsync`. |
| 4 | **Your code stays yours** | No stats and no code in a card. A move is just a name: if your game knows it, it plays its own version; if not, it skips it. |

**Two hard rules:** paid pets never travel (that includes in-game currency Robux can buy), and a pet that travels is cosmetic only and has to be provable.

## What's here

| Path | What |
|---|---|
| [`SPEC.md`](SPEC.md) | The full spec: every field, the rig, ownership checks, rules, versioning, rollout and open questions. |
| [`schema/pet-card.schema.json`](schema/pet-card.schema.json) | JSON Schema (2020-12) for a card. |
| [`tools/check.luau`](tools/check.luau) | Checker for your own cards. Prints every problem, exits 1 if any. |
| [`tools/opc.luau`](tools/opc.luau) | The rules as one plain-Luau module. Works in [Lune](https://lune-org.github.io/docs) or inside a Roblox game. |
| [`market/`](market/) | Open Pet Market, the Roblox experience: source, build and how to add your pets. |
| [`playground/`](playground/) | A Roblox Studio playground for browsing, validating and trying pet cards. |
| [`examples/querb.json`](examples/querb.json) | One card: Querb, a legendary event pet whose ownership is proved by a badge. |
| [`examples/pennyfriends.cards.json`](examples/pennyfriends.cards.json) | A whole game's catalog (105 cards). |

## Check your cards

```sh
lune run tools/check.luau my-pets.json
```

A file can hold one card, a list of cards, or `{ "cards": [...] }`. Any JSON Schema validator works too.

## Play with the cards

Run `python3 playground/build.py`, open `playground/OpenPetPlayground.rbxlx` in Roblox Studio, and press **Play**. The playground starts on Querb and includes the full sample catalog.

- **Cards** searches by name, species, or ID.
- **Try pet** previews the declared wear slots and dye slots. Use the stage controls to orbit, run, jump, and spin. The visiting-pet simulation lets you try both proof outcomes.
- **JSON** validates pasted cards with the same Luau checker as the CLI. **Edit current** fills in a starting card. **Check & load** accepts a single card, an array, or a catalog with a `cards` array.

The preview uses shapes made in Studio. The proof controls simulate a visiting game's decision locally. Run the build command again to embed the latest checker and catalog.

## Feedback wanted

The open questions are at the end of [`SPEC.md`](SPEC.md#12-open-questions): rarity levels, a shared starter list of move ids, which rig comes after quadrupeds, and where cards should live so games can find them. Open an issue or start a discussion.

## Who decides

Anyone can propose a change or object to one. We're still building, so changes merge when they're ready. Once an outside game uses the format, rule changes stay open for 7 days, or less if enough of us say yes. For now Scott Jenkins, who started this, settles anything we can't agree on. Every game that joins gets one vote, the same as us, and once two have joined the votes settle it instead.

- [How decisions get made](GOVERNANCE.md)
- [How to contribute](CONTRIBUTING.md)
- [Code of Conduct](CODE_OF_CONDUCT.md)

## License

MIT. See [`LICENSE`](LICENSE).

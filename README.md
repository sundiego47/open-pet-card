# Open Pet Card

**One small JSON card per pet, so any Roblox game can read it.**

Every Roblox pet game keeps its pets in its own Lua table, its own models and its own save data. A pet can never leave the game it came from, and an outfit made for one game's pets never fits another's. Open Pet Card is a draft shared format to change that.

> **Status: v0.1 draft, open for comments.** One game ([Penny & Friends Pet Adventures](https://www.roblox.com/games/10775431255)) exports all 103 of its pets as cards and checks them in CI. No other game reads cards yet.

## The four layers

| | Layer | What it is |
|:-:|---|---|
| 1 | **Pet card** | A small JSON record: a permanent `creator/pet` id, species, body plan, colours, wear slots, move names, how you got it, and whether it may travel. |
| 2 | **Standard rig** | Fixed bone, attachment and animation names, so outfits fit any pet built on it. The first one, `opc-quad-0`, is a real 23-bone quadruped skeleton already shared by 38 pets. |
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
| [`examples/querb.json`](examples/querb.json) | One card: Querb, a legendary event pet whose ownership is proved by a badge. |
| [`examples/pennyfriends.cards.json`](examples/pennyfriends.cards.json) | A whole game's catalog (103 cards). |

## Check your cards

```sh
lune run tools/check.luau my-pets.json
```

A file can hold one card, a list of cards, or `{ "cards": [...] }`. Any JSON Schema validator works too.

## Feedback wanted

The open questions are at the end of [`SPEC.md`](SPEC.md#12-open-questions): rarity levels, a shared starter list of move ids, which rig comes after quadrupeds, and where cards should live so games can find them. Open an issue or start a discussion.

## License

MIT. See [`LICENSE`](LICENSE).

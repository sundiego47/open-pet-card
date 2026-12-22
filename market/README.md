# Open Pet Market

The Roblox experience for this project: a place to show your pet, find new ones, and check a pet card.

**[Open Pet Market on Roblox](https://www.roblox.com/games/111227315077762)** · 16+

| In the market | What it does |
|---|---|
| **Your plinth** | The pet you're wearing goes on show when you walk in. Or pick one from your Roblox inventory. |
| **The pet market** | Kiosks of avatar pets made by Roblox creators, and whatever visitors are showing. Buy one there and wear it in every game. |
| **The pet checker** | Paste an [Open Pet Card](../SPEC.md) and get every problem in plain words, from the same checker as `tools/check.luau`. Or make a card for an avatar pet. |
| **The collection** | Pets drawn from the cards in [`registry.json`](registry.json). |

## Put your pets in it

**Sell avatar pets from a kiosk.** In the market, open **Market → Sell your pets here**. Pick up to three avatar accessories you made, and a colour.

- A new kiosk is set to **only me**. It stands in the market on your screen and nobody else's, for free, for as long as you like. Items that aren't on sale yet work too.
- **Open it to everyone** when you're happy with it. That costs Robux per 7 days and shows it in every server.
- Edits stay in your draft until you update the open kiosk.
- You keep Roblox's normal creator share of each sale. Open kiosks are paid placement and are marked as sponsored.

**Add a card to the collection.** Open a pull request that adds `{ "card": { ... } }` to `pets` in `registry.json`. The card has to pass `lune run tools/check.luau`. Cards appear in the collection once we have a model for them; `look` names the model.

## Build it yourself

```sh
lune run market/test/logic.luau                      # pet guessing, card writing, kiosk book-keeping
lune run market/build/build.luau OpenPetMarket.rbxl  # the place file
```

Everything here is MIT. The animated pets in the live market belong to Penny & Friends and aren't in this repo, so your own build has an empty collection until you give it a pack (`--house pets.rbxm`, see `build/build.luau`).

| File | What's in it |
|---|---|
| `src/Plan.luau` | Where everything stands |
| `src/Pets.luau` | What counts as a pet, and the card for one |
| `src/Rental.luau` | Kiosk drafts, rentals and turns |
| `src/Server.luau` | Who shows what, purchases, saving |
| `src/Market.client.luau` | Plinths, panels and the pet checker |
| `build/room.luau` | The room |

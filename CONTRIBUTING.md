# Contributing

You don't need to write code to help. The most useful thing you can tell us is **where this format doesn't fit your game**.

## Ways to help

| You want to | Do this |
|---|---|
| Ask something, or show what you made | Post in [Discussions](https://github.com/sundiego47/open-pet-card/discussions) |
| Report a bug, or a card that should pass and doesn't | [Open an issue](https://github.com/sundiego47/open-pet-card/issues/new/choose) |
| Change the format | Open an issue or discussion first if it's big, then a pull request |
| Join as a partner game | Open an issue. See [how decisions get made](GOVERNANCE.md#when-we-cant-agree) |
| Report a way to fake owning a pet | Email [pennyandfriendsgame@gmail.com](mailto:pennyandfriendsgame@gmail.com) with "Security" in the subject. **Please don't post it publicly first.** |

No GitHub account? Email works for all of these. GitHub accounts are for people 13 and over.

## Sending a change

1. Fork the repo and make your change on a branch.
2. If you change a rule, change it in all three places: [`SPEC.md`](SPEC.md), [`schema/pet-card.schema.json`](schema/pet-card.schema.json) and [`tools/opc.luau`](tools/opc.luau).
3. Check the example cards still pass, with [Lune](https://lune-org.github.io/docs) installed:

   ```sh
   lune run tools/check.luau examples/querb.json examples/pennyfriends.cards.json
   ```

4. Open a pull request and say **who it helps** and **whether existing cards still work**. Once an outside game is using the format, changes to the rules stay open for 7 days, or [until enough of us say yes](GOVERNANCE.md#how-many-yeses-skip-the-wait). Until then they merge when they're ready.

`examples/pennyfriends.cards.json` is generated from the Penny & Friends game, so please report a mistake in it instead of editing it.

## Please don't post

- Anything about a real player: names, user ids, chat or screenshots that show them.
- Models, art or sounds you don't have the right to share.

By sending a change you agree it can be shared under this project's [MIT license](LICENSE). Everyone here follows the [Code of Conduct](CODE_OF_CONDUCT.md).

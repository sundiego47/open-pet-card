# OPC-0002 · Anatomy, rigs, voice, treats and custom events

**Status** Draft for normative and API review. It amends the 0.1 editor's draft in place and adds only optional members.

## Motivation

A 0.1 card can say that a pet is a bird, but not that it has a hooked beak, a fan tail and wings. Only the quadruped rig has bones, so a reader has nothing to aim at for a penguin's feet, a cockatiel's wings, a frog with no tail or a dragon's horns. The six wear slots assume four paws. There is no way to describe sounds or treats, and the nine reaction events and eight cue kinds are fixed. Partner games asked for legs, wings, clothes, tricks, treats and behaviours that they can configure, while keeping a minimal card small.

## Design

1. **Anatomy with defaults.** An optional `anatomy` object describes plan, mouth, head, tail, feet, wings, covering and extras, using closed core enums. Each member defaults from `body` (spec §5.4), so `{"body":"bird"}` already means a biped with a short beak, talons, feathered flying wings and a fan tail. Games add features through `anatomy.custom` as `creator:name` IDs, each naming a core feature to fall back to. The feature table lists every optional bone, slot, adapting move and reader fallback.
2. **Rig composition.** `opc-biped-0` gives two-legged critters a full bone chain and attachment placement as precise as the quad section. `opc-wing-0` is an add-on (`model.addons`) for quad or biped bases. The spec lists the required animations for each composition (a winged rig supplies flap and glide) and what a reader without the add-on plays instead.
3. **The bowl decision.** OPC defines no legless rig and no fin rig. A swimming or slithering locomotion profile would be expensive for every reader to support, and a fish or snake that follows a player on land looks wrong anyway. A pet with `plan: "none"` therefore travels in a vessel through the new `bowl` carry mode (`vessel.kind` bowl, tank, terrarium, jar, shell, basket or pouch, `water`, and an `idle` loop of swim, float, coil, burrow, bask, hide or perch), or at the host's swim or hover height. The host draws the vessel, so the card carries no vessel asset. A card that declares plan none cannot request follow. Body labels are unchanged.
4. **Slots by rig and feature.** Each plan declares its slots and features add more: saddle and paws on quads, feet and hands on bipeds, wings, tail, horns (which also covers antlers) and pouch. The six original slots keep their 0.1 meaning on every card without anatomy. Up to eight dye channels and `colors.parts` cover belly, beak, wing, tail tip, mane, pattern and other parts.
5. **Treats.** An optional `treats` section holds diet tags and up to eight cosmetic snacks with suitable bodies and mouths, an eat animation chosen by mouth (peck, chomp, lick, trunk curl, nibble, gulp, sip) and a reaction or move to play afterwards. The object is closed, and the §6 rule now names treats explicitly: no price, currency, stock, consumption, hunger, stat or reward.
6. **Voice.** An optional `voice` section maps twelve core voice events and seven body sounds to asset entries with volume, pitch range and cooldown. A default voice family follows from features (a beak chirps, a long snout barks, a short one snorts). Readers apply a per-pet concurrency limit, a 750 ms floor, a per-minute ceiling of at most twelve, a 24-stud range and a four-visitor audibility limit, and mute anything without permission.
7. **Custom events and effects.** Reactions, cue kinds and voice events accept `creator:name`. A custom reaction can name a core event to stand in for. A custom cue must name a core cue to fall back to. Readers ignore what they do not support. Custom names cannot change core meanings, budgets or admission.

## Alternatives considered

- **A legless or swim rig.** Rejected in favour of the vessel model above. A bowl, tank or terrarium already covers these pets.
- **Per-species rigs (opc-bird-0, opc-snake-0 …).** The launch catalog uses those labels, but each would need its own bones, clips and reader work. One biped profile plus a wing add-on covers birds, upright mammals, penguins, sloths, bats, griffins and dragons. The old labels stay as future identifiers.
- **Free-form anatomy tags.** Cheap to write but impossible to check or default. Closed enums with namespaced extensions keep validation strict and let readers make choices.
- **A global slot list for every body.** Kept for legacy cards. New slots are tied to features so that a checker can reject a tail bow on a frog.
- **Unprefixed custom event names.** These stay accepted on 0.1 reactions because a released vector uses one. New fallbacks, voice events, cue kinds and anatomy features require a prefix.

## Security and privacy

Nothing here changes admission, proof or trust. Treats and voice can carry no economic meaning. Custom effects obey every budget. Glow parts count toward the light budget. Sound needs the receiving experience's permission, and the rate limits stop a visiting pet from flooding another game with audio. No new member may contain player data, and the §7 privacy rules apply unchanged.

## Migration and compatibility

Every member is optional and every default reproduces 0.1 behaviour, so all existing cards and pre-existing valid vectors still pass unchanged. The rules that tie slots, rigs and carry modes to the body apply only to cards that include an anatomy object, so a 0.1 card keeps its meaning even if it names opc-biped-0 or lists paws on a fish. `invalid/wear-slot.json` used `tail` as its example of an unknown slot and now uses `saddlebag`. A reader of the earlier draft rejects cards that use the new members, because unknown core members fail validation. Issuers should add anatomy only after their partners update, or the editor can publish these additions as 0.2 instead of amending 0.1 (see the questions below). Module API 1.1.0 is additive.

## Tests

The new fixtures are 11 valid vectors (a bird with a beak, wings and a fan tail; a biped penguin; a tailless frog; a fish in a bowl; a snake in a terrarium; a long-snout dog with floppy ears and a full voice set and treats; a winged quad dragon; custom events and effects; a card that uses every anatomy member; a legacy fish wearing paws; a legacy card naming opc-biped-0 without anatomy) and 44 invalid vectors (slots without their feature, unknown core enums, contradictory anatomy, too many or unsupported dye channels, treats with currency or stats, voice over its limits, unprefixed custom events, cue and feature names, bowl and vessel misuse, a legless pet on foot or dismounting to follow, rig and add-on mismatches and an unknown bone). tools/vectors.luau also checks the resolved defaults, the offered slots, eat and voice defaults, custom-event fallback selection and that the pack compiler keeps custom cues.

## Unresolved questions

- Should these additions publish as 0.2 instead of amending the 0.1 draft in place?
- A crab defaults to the quad plan (claws on the fore chains, walking legs on the hind chains), because the launch game's hermit crab walks. Should crabs get their own walking profile later?
- Should each covering pattern get its own dye channel instead of one shared pattern channel?
- Should unprefixed custom reaction names become invalid when the draft freezes?
- Should the launch rig labels (opc-upright-0, opc-bird-0, opc-sloth-0) be migrated to opc-biped-0 in the published catalog?

[Specification](../spec/0.1/README.md) · [Vectors](../vectors/) · [OPC-0001](OPC-0001-portable-performances.md)

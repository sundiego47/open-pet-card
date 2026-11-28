# Open Pet Card 0.1 · Editor’s draft

## 1. Terms and conformance

A **card** describes a kind of companion pet. A **catalog** is a list of cards. An **issuer** publishes cards and controls the named Roblox experience, identified by its numeric **universe ID**. A **reader** is a receiving experience or tool. **Portability** permits a receiver to display a session-only cosmetic. **Proof** names a method of checking the current player’s eligibility. A **trust record** is the receiver’s independent binding of issuer, card ID, acquisition route, allowed proof and approved artwork. A **model pack** is a receiver-reviewed model, rig and animations. A **base** is a shared fallback movement. A **cue** requests one timed cosmetic effect.

Uppercase MUST, MUST NOT, SHOULD and MAY express requirements under BCP 14. A conforming **card** MUST pass §§2–5, including the semantic checks. A conforming **issuer** MUST publish conforming cards, control its namespace, describe actual acquisition routes and maintain the §6 trust information. A conforming **reader** MUST enforce §§2–8 before displaying a visiting pet, declare its display level and supported proof methods, and apply the fallback for each move. A tool that only validates files can claim card validation conformance. [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) · [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)

## 2. Wire format, identity and versions

A document MUST be UTF-8 JSON without BOM, duplicate members or more than 64 nested arrays/objects. The root MUST be one card, an array of cards, or an object whose only member is the array `cards`. Maximum input is 8 MiB and each card object occupies at most 16 KiB from opening to closing brace in the input, including interior whitespace. Strings are Unicode scalar sequences. Lengths count code points. Display names MAY use any language. Readers SHOULD preserve spelling and disable rich-text interpretation. IDs are case-sensitive ASCII. All Roblox IDs MUST be exact integers from 1 through 9007199254740991.

The `opc` field is a major.minor string, currently `"0.1"`. Published format releases use major.minor.patch. Patches clarify without changing the accepted language. Minors add optional capabilities. Breaking syntax, semantics or security requirements require a major after freeze. A reader MUST decline an unknown major or minor before processing assets or proofs. Unknown core members in a supported version MUST fail validation. Unknown extension content MUST be ignored. Support for an older wire version requires its own validation and eligibility rules. This pre-freeze draft revises launch move entries in place. Existing authors should add a kind and fallback per §4. Pin a commit while reviewing the draft.

The ID syntax is `creator/pet`, at most 80 characters in total. Each component starts with a lowercase ASCII letter or digit and continues with lowercase letters, digits or hyphens. The prefix MUST equal `source.creator`. Editors register a creator slug against one controlling universe on proof of control in a listing PR. The issuer may list additional editions. Readers MUST pin the controlling universe independently and reject a conflicting claim. Issuers MUST preserve IDs through renames and edition changes and MUST NOT recycle retired IDs. IDs MUST be unique within a catalog. The editor retains retired slug reservations. The initial reservation is `pennyfriends`, controlling universe 10774468435 with edition 10775431255.

## 3. Card fields

The [2020-12 schema](pet-card.schema.json) defines every field, required member, enum, limit and closed object. Structural validation is followed by prefix equality, unique catalog and move IDs, badge universe membership, palette resolution and cue end-time checks. Wire limits and runtime authorization require their own checks.

| Required field | Meaning |
| --- | --- |
| opc, id | Wire version and permanent issuer-qualified identity. |
| name, species, body | Player-facing name and species, 1–40 code points each. Body selects a movement/rig family. |
| colors | Coat and optional accent and up to eight extra RGB colours, in six-digit hexadecimal. |
| wear | Distinct supported attachment slots, possibly empty. |
| acquire, portable | Acquisition class and permitted display. See §6. |
| proof, source | Proof discriminator and parameters, creator slug, game name and optional edition universe IDs. |

Optional title, blurb, origin and rarity describe the companion. Optional dyeSlots names recolourable channels. Size measures neutral nose-to-tail length in studs at scale one. Optional model identifies the rig and a model asset. Moves and persona are defined below. The optional `x` object maps registered creator slugs to opaque objects, e.g. `{"x":{"pennyfriends":{"displayTheme":"aurora"}}}`. Each namespace owner alone defines its keys. Issuers using another owner's namespace MUST follow its published definition. A namespace conflict follows the same reservation process as card IDs. Extensions MUST NOT alter admission, effects budgets or core meanings.

## 4. Moves and ambient behaviour

A move has kind, id and player-facing name. A **common** move MUST use a shared ID from this table. A **signature** move MUST use a distinct card-local ID outside that table and name one common ID as its base. Resolve signatures by the pair (card ID, move ID). IDs MUST be unique on the card. The icon is plain text. Group, rarity and order are optional menu hints. Sort ascending by order, absent last, breaking ties by array position. The launch legendary boolean remains a display hint when rarity is absent.

| ID | Quadruped or upright | Bird, swimming, crawling or other body |
| --- | --- | --- |
| sit | Settle on haunches or seat | Perch, settle or hover still |
| beg | Raise forepaws or hands | Lift head, wings or anterior end |
| lie | Lower body to rest | Flatten, fold or drift level |
| rollover | Roll along the long axis | Roll or bank sideways and recover |
| spin | Turn once around the vertical axis | Circle in place |
| flip | Turn head over heels | Pitch through a loop |
| playbow | Lower forequarters to invite play | Dip head/front and recover |
| jump | Spring upward and land | Hop, flutter or rise and descend |
| speak | Make a vocal gesture | Open beak/mouth or pulse visibly |
| wave | Lift and sweep a paw or hand | Sweep a wing, fin or tail |
| dance | Repeat a rhythmic step | Sway, bob or undulate rhythmically |
| sleep | Curl or lie still | Fold, coil or float quietly |

A reader MUST declare its maximum level. L0 shows the name and optional icon. L1 implements every base with a body-appropriate local pose or motion. L2 tries the reviewed pack animation named `opc_move_<id>`. L3 adds the declarative timeline. L4 allows the issuer's own native performance. For each unavailable level, the reader MUST use the next supported lower level until the player sees at least the chip. A declined world effect MUST NOT erase the base. L3 readers MAY layer safe cues over a base if no pack animation loads.

A `show` contains integer durationMs (1–8000), up to eight cues, optional sound ID and optional scope. Times run from the start, independent of frame rate. Each cue starts at atMs for forMs milliseconds, ending at or before durationMs. Equal start times use array order. Palette names are coat, accent and extra1 through extra8 (one-based). Each referenced colour MUST exist. Sound, if approved, starts at zero and stops by timeline end. Playback is once per invocation. A new performance MAY cancel an earlier one.

| Cue | Visible intent |
| --- | --- |
| glow / light | Soft local illumination / a distinct point light |
| aura / sparkle / burst | A low halo / individual glints / a short spray |
| trail / ribbon | A following streak / a coloured band |
| prop | A local decorative shape tinted from the palette |

Self (default) attaches to the critter. Area requests a nearby effect. World requests wider presentation subject to local consent and budget. The receiver MAY shrink any scope, suppress individual cues or mute sound. The optional persona object maps greet (encounter), nap (rest), stargaze (idle look up) and afterMove (move response) to the identical show format. Timing of these events belongs to the reader. Cards cannot schedule repeats or trigger other events. [Seven complete performances and ambient cues](../../examples/querb.json)

## 5. Pack and wear contract

For opc-quad-0, use a neutral standing pose, soles on Y=0, nose along −Z, up +Y, right along +X. Use model-local −X for every L bone and +X for R. Root is the skeleton origin. Parent each child in the following chains to its predecessor. Ears branch from Head, each front chain from Chest, each hind chain and Tail1 from Hips.

```
Root → Hips → Spine → Chest → Neck → Head → Jaw
Head → EarL / EarR
Chest → ForeUp{L,R} → ForeLo{L,R} → ForePaw{L,R}
Hips → HindUp{L,R} → HindLo{L,R} → HindPaw{L,R}
Hips → Tail1 → Tail2
```

Braces denote separate left and right chains. Optional subsequent tail bones continue in numeric order. Bind transforms follow the neutral sculpt. Each offered slot MUST expose a uniquely named Attachment on the corresponding moving bone or rigidly bound part. Local +Y points up and −Z forward in the neutral pose. Place OPC_head on the crown, OPC_face at eye midpoint in front of the muzzle, OPC_neck at the collar centre, OPC_back on the upper back, OPC_body at torso centre. Paws require all four OPC_pawFL, OPC_pawFR, OPC_pawBL and OPC_pawBR at sole centres. Align a wearable's matching attachment frame to the slot frame. Fitting across different proportions may require local scaling.

Packs implementing this rig MUST supply uniquely named Animation objects idle, run and jump under an Animations folder of the model. Signature clips follow §4. Use an Animator bound to the rig. Other rig names are identifiers for future profiles. Readers lacking a rig or permission for any dependency MUST use local art or the chip. Permission to view a model page does not confer rights to use its meshes, textures, audio or animations in another universe. Test the receiving experience with the owner's grants. [Roblox asset privacy](https://create.roblox.com/docs/projects/assets/privacy) · [Package permissions](https://create.roblox.com/docs/projects/assets/packages)

## 6. Security considerations and platform policy

Paid pets MUST have portable set to none. Any paid route counts, including a purchase with currency obtainable for Robux, a mixed free/paid entitlement or an indirect randomized purchase. Classify that route as robux or softCurrency even if a particular player paid nothing. Free means universal. Earned and event mean play or event acquisition without a paid route. A receiver MUST decline local-only and untrusted cards. A visiting pet MUST be cosmetic and session-only. No purchase prompt, trade, inventory grant, stats, rewards or currency follows from admission.

Roblox documents the end of cross-game pass sales and imposes odds disclosure and eligibility requirements on paid random items, including indirect purchases. OPC excludes all paid acquisition to avoid transporting the associated benefits and proof obligations. This protocol choice goes beyond the platform rules on those specific transactions. [Pass sales](https://create.roblox.com/docs/production/monetization/passes) · [Paid random item policy](https://create.roblox.com/docs/production/monetization/paid-random-items)

A copied card can describe any badge. Before onboarding, the reader MUST verify issuer control, the issuer's exact pet-to-badge and acquisition mapping, and each badge's awardingUniverse.id using Roblox badge metadata. Independently pin those bindings on the server. A badge from the right universe may still represent a different achievement. Validate the card against the trusted binding before any ownership query. For badge proof the server MUST query BadgeService for the currently connected player's UserId and a pinned badge. One confirmed match is sufficient. A timeout, throttle, disabled mapping, missing player or unavailable service MUST deny the visit. Coalesce concurrent checks, bound retries with backoff and clear session state on departure. Never persist a positive client response or accept a screenshot, copied card or prior session as evidence. Remove revoked mappings and invalidate active visitors. Where refunds or revocation can invalidate a badge's meaning, decline that route unless fresh issuer evidence independently resolves it. [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService) · [Example badge metadata](https://badges.roblox.com/v1/badges/2033495139849322)

None proof is eligible only for a trusted universal free card. UGC and token descriptors are reserved for experimentation. Readers of this profile MUST decline them for visits. Do not fetch a token issuer URL from input. Consumers MUST load only independently reviewed, Roblox-moderated, permitted assets. Configure assets locally. Never execute a pack script or load arbitrary code. Treat client events as untrusted requests. Effects MUST NOT influence shared Lighting, physics on players, camera control, health, currency or stats. Reader limits per active show are eight cues, up to eight emitted particles per cue, eight temporary lights maximum, one sound and eight seconds elapsed. Area renderings SHOULD stay within eight studs. Limit concurrent shows across pets and stop on despawn. Provide local mute/reduced-effects controls.

## 7. Privacy considerations

Cards and extensions MUST NOT contain player IDs, account names, receipts, ownership histories, tokens, or per-player tracking URLs. Treat names and icons as display text. Bind player identity inside the receiving server using the active connection. Send only the lookup required by the configured proof mechanism. Do not disclose the visiting roster to the issuer. Keep temporary eligibility results in session memory and discard them on departure. Aggregate diagnostics without recording badge/user pairs.

## 8. Implementing and reviewing the draft

The schema validates individual JSON objects. The checker additionally enforces wire syntax and relationships; neither can establish that an issuer controls a universe or that a badge holder is entitled. Implementers should run the same valid and invalid documents against their parser, test denial with a simulated service error and report their proof methods and display level when listing a game. [API contract](../../docs/API.md) · [Vectors](../../vectors/) · [Change process](../../GOVERNANCE.md)

# Open Pet Card 0.1 · Editor’s draft

## 1. Terms and conformance

A **card** describes a kind of companion pet. A **catalog** is a list of cards. An **issuer** publishes cards and controls the named Roblox experience, identified by its numeric **universe ID**. A **reader** is a receiving experience or tool. **Portability** permits a receiver to display a session-only cosmetic. **Proof** names a method of checking the current player’s eligibility. A **trust record** is the receiver’s independent binding of issuer, card ID, acquisition route, allowed proof and approved artwork. A **model pack** is a receiver-reviewed model, rig and animations. A **base** is a shared fallback movement. A **cue** requests one timed cosmetic effect.

MUST, MUST NOT, SHOULD, SHOULD NOT and MAY carry their BCP 14 meanings only in uppercase. A conforming **card** MUST pass §§2–5, including the semantic checks. A conforming **issuer** MUST publish conforming cards, control its namespace, describe actual acquisition routes and maintain the §6 trust information. A conforming **reader** MUST enforce §§2–8 before displaying a visiting pet, declare its display level and supported proof methods, and apply the fallback for each move. A tool that only validates files can claim card validation conformance. [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119) · [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)

## 2. Wire format, identity and versions

A document MUST be UTF-8 JSON without BOM, duplicate members or more than 64 nested arrays/objects. The root MUST be one card, an array of cards, or an object whose only member is the array `cards`. Maximum input is 8 MiB and each card object occupies at most 16 KiB from opening to closing brace in the input, including interior whitespace. Strings are Unicode scalar sequences. Lengths count code points. Display names MAY use any language. Readers SHOULD preserve spelling and disable rich-text interpretation. IDs are case-sensitive ASCII. Numbers MUST fit finite binary64. Integer-valued tokens MUST fit the exact safe-integer range, and a fractional value that rounds to an integer MUST be rejected. All Roblox IDs MUST be exact integers from 1 through 9007199254740991.

The `opc` field is a major.minor string, currently `"0.1"`. Published format releases use major.minor.patch. Patches clarify without changing the accepted language. Minors add optional capabilities. Breaking syntax, semantics or security requirements require a major after freeze. A reader MUST decline an unknown major or minor before processing assets or proofs. Unknown core members in a supported version MUST fail validation. Unknown extension content MUST be ignored. Support for an older wire version requires its own validation and eligibility rules. This pre-freeze draft revises launch move entries in place. For launch cards, move the old origin string to habitat, supply the verified origin record, and give each move a kind and fallback per §4. Migrating a legacy record requires issuer input. Readers MUST decline ambiguous launch data. Pin a commit while reviewing the draft.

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
| origin | Public issuing experience, publisher, revision, credit and home link (§3.1). |
| proof, source | Proof discriminator and parameters, creator slug, game name and optional edition universe IDs. |

Optional title, blurb, habitat and rarity describe the companion. Optional dyeSlots names recolourable channels. Size measures neutral nose-to-tail length in studs at scale one. Optional model identifies the rig and a model asset. Moves, behaviour and the optional remote pack are defined below. The optional `x` object maps registered creator slugs to opaque objects, e.g. `{"x":{"pennyfriends":{"displayTheme":"aurora"}}}`. Each namespace owner alone defines its keys. Issuers using another owner's namespace MUST follow its published definition. A namespace conflict follows the same reservation process as card IDs. Extensions MUST NOT alter admission, effects budgets or core meanings.

### 3.1 Origin, attribution and variants

The original issuer is the experience that published this identity. The host is the experience currently rendering it. A host rendering the same card locally MUST preserve its ID and origin. A separately published variant (including a recolour or native adaptation) MUST get its own ID and identify its immediate parent by ID and revision. A host MUST independently verify the parent chain, reject cycles and decline variants without rights to the underlying art. Parentage conveys no entitlement. A variant needs its own catalog authorization and proof binding.

The origin universe, place, game display name and public creator (kind user/group plus ID) MUST identify the issuing experience. The catalog's edition list, if present, MUST include the origin universe. The game name MUST match source.game. Home is the exact HTTPS Roblox games URL for the decimal place ID without a slug or query. At onboarding verify the place-to-universe and universe-to-creator mappings through official experience metadata. Every accepted badge universe MUST be the origin universe or a verified, same-issuer edition. A host SHOULD display “from <origin game>” and MAY offer a player-initiated visit to the verified home.

createdAt is the card's creation time in UTC to the second (Gregorian calendar, year 0001–9999, no fractional or leap seconds). revision is an issuer-maintained positive integer. Keep createdAt on revision and increment revision for any content change. Each revision is immutable. Remove revoked revisions from the trusted catalog. The art block credits the mesh/animation authors or identifies the credited collective, and states the rendering/reuse terms for every referenced work. Mixed rights need explicit per-work terms or local replacement art. The card's license never grants Roblox asset permissions. A host MUST respect both.

origin.overrides is an optional list of distinct host universe IDs and maximum effect scopes, including restrictions on a derived edition. The effective scope is the narrowest of the show's request, the issuer's entry for this host and the host's own setting. Runtime provenance consists of the immutable card ID/revision, parent if any, rendering universe, selected digest (or inline), and the applied scope. This is a description of a rendering and contains no player identity.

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

Self (default) attaches to the critter. Area requests a nearby effect. World requests wider presentation subject to local consent and budget. The receiver MAY shrink any scope, suppress individual cues or mute sound. [Seven complete performances and ambient cues](../../examples/querb.json)

### 4.1 Carry modes and ambient reactions

Without behaviour the host uses its normal ground follower. behaviour.carry gives the requested mode and point. Missing or unsupported rigs, points, modes or environments MUST degrade to follow on ground. fallback, when present, is follow. Attached frames use the following R15 part and Attachment. A ground frame is the host's independently computed follower location, including its swimming or hovering height when supported.

| Mode | Point | R15 frame |
| --- | --- | --- |
| backpack | back | UpperTorso.BodyBackAttachment |
| shoulder | shoulderL / shoulderR | LeftUpperArm.LeftShoulderAttachment / RightUpperArm.RightShoulderAttachment |
| perch | headTop or either shoulder | Head.HatAttachment or shoulder above |
| hand | handL / handR | LeftHand.LeftGripAttachment / RightHand.RightGripAttachment |
| follow, hover, swim | ground | Host follower frame relative to the avatar's HumanoidRootPart |

Apply offset (three local X,Y,Z stud coordinates in −2…2, default zero) after computing the point frame. Scale the cosmetic about its root by scale (0.25…2, default one) relative to its neutral art size. Never resize or move the avatar. Use the wearable already present when possible. A host SHOULD avoid duplicate backpack geometry.

behaviour.reactions maps event names to a common base and show. Hosts declare the event names and carry modes they support. Standard events are playerIdle (enters rest), playerJumps, playerSits, playerEmotes, petNearby (a visiting pet enters proximity), day, night, entersWater and afterMove (completed explicit move). Idle loops use separated, host-paced invocations while idle. A host MUST ignore unknown or unoffered events, coalesce repeated signals and allow at most one active show per follower. A reaction cannot emit another event. Optional during=follow temporarily dismounts for the show and then restores the requested carry mode. attached uses the ordinary carry frame. Chip, common base, curves and cues follow the same level rules as moves. Querb greets nearby pets, naps when idle, stargazes at night and glows after moving. Penny peeks at an emote, raises a paw on a jump and hops down at rest. [Penny Backpack](../../examples/penny-backpack.json)

### 4.2 Remote behaviour packs

A card MAY include pack and MUST then include complete offline moves and behaviour. The exact HTTPS URL, lowercase SHA-256 digest of the uncompressed JSON bytes, and cache lifetime (1–3600 seconds) pin a version. Publish a new card revision for a changed digest. A detached pack has format opc-pack-1, moves in the same order with identical non-show fields, behaviour and optional overrides identical to the origin's declarations. Only rendering data may change. Each remote signature MUST include portable frames. The host MUST validate the [pack document](behaviour-pack.schema.json) and its projected card. Reject malformed core data. In this profile unknown well-formed remote cue kinds are discarded before playing. Inline card cues use the closed vocabulary.

1. Admit the card and verify the catalog first. Fetch on the server only, at most once per outstanding digest. Use HttpService only for an independently approved, issuer-operated public HTTPS endpoint serving at most 16 KiB. Never accept a client URL, redirect to another destination, credentials, user identifiers, compressed payloads or unbounded retries. Hosts unable to enforce these constraints MUST use the inline copy.
2. Bound raw bytes before decoding. Verify SHA-256 before parsing, then use the same strict UTF-8, duplicate-key and depth checks as cards. Cache by exact URL and digest until TTL expires. Recheck current trust and host limits even on a cache hit. Failed, expired, mismatched or unavailable data MUST immediately select inline, including when HTTP is disabled.
3. Compile by resolving the declared bases, narrowing scopes, selecting supported cues/curves and binding only approved local assets. Enforce §6 budgets and host-specific limits. A valid plan changes neither origin nor proof. No third-party Luau, loadstring, remote module require, plugins or executable model scripts may enter this process. A compromised issuer would otherwise gain execution in every adopting game. Endpoints MUST treat reads as public. Request headers do not attest to a genuine Roblox server. [Attestation feature request](https://devforum.roblox.com/t/4989252)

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

### 5.1 Asset permissions and portable poses

| Asset | What a different studio can render |
| --- | --- |
| Animation | Roblox permits playback across owners when the receiving experience has permission. Verify the destination universe grant. Otherwise use licensed frames locally or republish permitted art under the host. [Animation permissions](https://devforum.roblox.com/t/3852101) |
| Model/package | InsertService:LoadAsset requires creation/ownership by the experience creator, sharing by the owner, or Roblox ownership, with exceptions for open-use avatar items. Review and strip scripts offline. Pack permissions alone do not cover dependencies. [InsertService](https://create.roblox.com/docs/reference/engine/classes/InsertService) · [Packages](https://create.roblox.com/docs/projects/assets/packages) |
| Mesh and texture | Optional model.mesh and model.texture identify a moderated mesh and image for a host-owned MeshPart. Open Use assets can be used across games. Restricted meshes, images and decals need independent grants. Inspect both dependencies. [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy) |
| Sound | Use a reviewed Creator Store sound or obtain a grant for private audio in the receiving experience. Mute if unavailable. [Audio assets](https://create.roblox.com/docs/audio/assets) |

Optional show.frames supplies up to 32 portable rotation keys for the §5 bones. Each key has a bone, integer atMs and three XYZ Euler angles in degrees (−180…180). These are local rotations relative to bind pose, with no translation or avatar joints. Per bone, times MUST strictly increase and end within the show. At t=0 start neutral unless a zero key is present. Interpolate each degree component linearly to the next key, compose in XYZ order, hold the final pose until show end, then restore the host pose. Missing mapped bones are skipped. If none can animate, play the common base. All seven Querb signatures include curves. Test in an independently owned universe before claiming L2 or L3 interoperability.

## 6. Security considerations and platform policy

Paid pets MUST have portable set to none. Any paid route counts, including a purchase with currency obtainable for Robux, a mixed free/paid entitlement or an indirect randomized purchase. Classify that route as robux or softCurrency even if a particular player paid nothing. Free means universal. Earned and event mean play or event acquisition without a paid route. A receiver MUST decline local-only and untrusted cards. A visiting pet MUST be cosmetic and session-only. No purchase prompt, trade, inventory grant, stats, rewards or currency follows from admission.

Roblox documents the end of cross-game pass sales and imposes odds disclosure and eligibility requirements on paid random items, including indirect purchases. OPC excludes all paid acquisition to avoid transporting the associated benefits and proof obligations. This protocol choice goes beyond the platform rules on those specific transactions. [Pass sales](https://create.roblox.com/docs/production/monetization/passes) · [Paid random item policy](https://create.roblox.com/docs/production/monetization/paid-random-items)

A copied card can describe any badge. Before onboarding, the reader MUST verify issuer control, the issuer's exact pet-to-badge and acquisition mapping, and each badge's awardingUniverse.id using Roblox badge metadata. Independently pin those bindings on the server. A badge from the right universe may still represent a different achievement. Validate the card against the trusted binding before any ownership query. For badge proof the server MUST query BadgeService for the currently connected player's Player.User value and a pinned badge (use that connection's Player.UserId only on old engines lacking User). One confirmed match is sufficient. A timeout, throttle, disabled mapping, missing player or unavailable service MUST deny the visit. Coalesce concurrent checks, bound retries with backoff and clear session state on departure. Never persist a positive client response or accept a screenshot, copied card or prior session as evidence. Remove revoked mappings and invalidate active visitors. Where refunds or revocation can invalidate a badge's meaning, decline that route unless fresh issuer evidence independently resolves it. [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService) · [Example badge metadata](https://badges.roblox.com/v1/badges/2033495139849322)

The May 29, 2026 cross-game sales change covers passes and developer products. Avatar Marketplace items remain a cross-experience channel. OPC readers MAY implement the experimental wearable profile and SHOULD explore it with consenting partners. Verify the catalog's asset-to-card mapping and the accessory creator's kind and ID against origin.creator. Independently observe a listed asset on the connected player's server-applied avatar, such as the applied HumanoidDescription accessory list. The host MUST remove the overlay on unequip, appearance replacement or departure. UGC accessories carry no behaviour scripts. The host plays the cosmetic overlay from the card. Here acquire describes the overlay on an already worn accessory, never a transferable paid pet, pass or product. No purchase or inventory scan is permitted. Rarity is display only. Cards and extensions MUST NOT carry roll odds, luck boosts, hatch rewards or saleable randomized outcomes. [Sales change](https://devforum.roblox.com/t/4618396) · [Paid random item clarification](https://devforum.roblox.com/t/4654622)

None proof is eligible only for a trusted universal free card. UGC and token descriptors are reserved for experimentation. Readers of this profile MUST decline them for visits. Do not fetch a token issuer URL from input. Consumers MUST load only independently reviewed, Roblox-moderated, permitted assets. Configure assets locally. Never execute a pack script or load arbitrary code. Treat client events as untrusted requests. Effects MUST NOT influence shared Lighting, physics on players, camera control, health, currency or stats. Reader limits per active show are eight cues, up to eight emitted particles per cue, eight temporary lights maximum, one sound and eight seconds elapsed. Area renderings SHOULD stay within eight studs. Limit concurrent shows across pets and stop on despawn. Provide local mute/reduced-effects controls.

## 7. Privacy considerations

Cards and extensions MUST NOT contain player IDs, account names, receipts, ownership histories, tokens, or per-player tracking URLs. Treat names and icons as display text. Bind player identity inside the receiving server using the active connection. Send only the lookup required by the configured proof mechanism. Do not disclose the visiting roster to the issuer. A user ID from another game means nothing here. Readers MUST NOT perform cross-game user-keyed DataStore lookups, fingerprint players or use visits for cross-game analytics. Public author identity in origin denotes the publisher only. An issuer publishing its own OPC catalog consents to official checks of the badges it lists. Obtain the visiting player’s consent before lookup. Verify owner authorization separately for mirrors and variants. A card sent by a player conveys neither consent. For optional persistent per-player display caches, use host-local keys covered by an automated RTBF deletion template containing `{UserId}`. Cache entries never authorize admission. [Data Stewardship Principles](https://devforum.roblox.com/t/4579220) · [RTBF templates](https://devforum.roblox.com/t/4568086)

Keep temporary eligibility results in session memory and discard them on departure. Aggregate diagnostics without recording badge/user pairs.

## 8. Implementing and reviewing the draft

The schema validates individual JSON objects. The checker additionally enforces wire syntax and relationships; neither can establish that an issuer controls a universe or that a badge holder is entitled. Implementers should run the same valid and invalid documents against their parser, test denial with a simulated service error and report their proof methods and display level when listing a game. [API contract](../../docs/API.md) · [Vectors](../../vectors/) · [Change process](../../GOVERNANCE.md)

### 8.1 Open partner test

Roblox announced scoped IDs for new players and a planned consent-based account-linking API. Ban Lists were announced for January 29, 2027 before scoped IDs. Hosts retain their usual moderation controls. No OPC reader relies on account linking. Current BadgeService documentation permits cross-universe checks for a player recently in the requesting server. **Unverified after rollout:** will a newly scoped player visiting a different universe receive the expected badge result? In two independently owned opt-in experiences, earn a listed badge in A, explicitly request the cosmetic in B with Player.User, repeat with a new nonholder and a returning holder, then simulate throttle and disconnection. Record only aggregate pass/fail, engine version and opt-in state. If the positive control fails, disable that proof route. [Scoped IDs](https://devforum.roblox.com/t/4677155) · [Ban Lists timetable](https://devforum.roblox.com/t/4984348) · [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService)

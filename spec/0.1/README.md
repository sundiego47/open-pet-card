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
| wear | Distinct supported attachment slots, possibly empty (§5.5). |
| acquire, portable | Acquisition class and permitted display. See §6. |
| origin | Public issuing experience, publisher, revision, credit and home link (§3.1). |
| proof, source | Proof discriminator and parameters, creator slug, game name and optional edition universe IDs. |

Optional title, blurb, habitat and rarity describe the companion. Optional dyeSlots names up to eight recolourable channels and optional colors.parts gives a colour per feature channel (§5.5). Size measures neutral nose-to-tail length in studs at scale one. Optional model identifies the base rig, any rig add-ons and a model asset (§5.3). Optional anatomy describes the body parts (§5.4), treats lists cosmetic snacks (§4.3) and voice requests sounds (§4.4). Each of these members is optional, and every omitted member takes a default derived from body, so a card without them means exactly what it meant before. Moves, behaviour and the optional remote pack are defined below. The optional `x` object maps registered creator slugs to opaque objects, e.g. `{"x":{"pennyfriends":{"displayTheme":"aurora"}}}`. Each namespace owner alone defines its keys. Issuers using another owner's namespace MUST follow its published definition. A namespace conflict follows the same reservation process as card IDs. Extensions MUST NOT alter admission, effects budgets or core meanings.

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
| bowl | ground, back, handL / handR | The host follower frame, or the backpack or hand attachment above |

Apply offset (three local X,Y,Z stud coordinates in −2…2, default zero) after computing the point frame. Scale the cosmetic about its root by scale (0.25…2, default one) relative to its neutral art size. Never resize or move the avatar. Use the wearable already present when possible. A host SHOULD avoid duplicate backpack geometry.

bowl carries the critter inside a vessel. vessel is required with bowl and forbidden with every other mode. It gives kind (bowl, tank, terrarium, jar, shell, basket or pouch), water (default false) and the idle loop inside (swim, float, coil, burrow, bask, hide or perch). swim and float need water. The host draws its own vessel art sized to the critter, and the card carries no vessel asset. OPC defines no legless rig and no fin rig. A fish, snake or other critter whose anatomy plan is none (§5.4) travels in a vessel, or at the host's swim or hover height, and is never walked along the ground. A card with anatomy whose plan resolves to none MUST NOT request follow or a reaction with during=follow. A reader without bowl support degrades to follow as above and SHOULD show a plan-none critter at swim or hover height.

behaviour.reactions maps event names to a common base and show. Hosts declare the event names and carry modes they support. The nine core events are playerIdle (enters rest), playerJumps, playerSits, playerEmotes, petNearby (a visiting pet enters proximity), day, night, entersWater and afterMove (completed explicit move). Games add prefixed events under §4.5. Idle loops use separated, host-paced invocations while idle. A host MUST ignore unknown or unoffered events, coalesce repeated signals and allow at most one active show per follower. A reaction cannot emit another event. Optional during=follow temporarily dismounts for the show and then restores the requested carry mode. attached uses the ordinary carry frame. Chip, common base, curves and cues follow the same level rules as moves. Querb greets nearby pets, naps when idle, stargazes at night and glows after moving. Penny peeks at an emote, raises a paw on a jump and hops down at rest. [Penny Backpack](../../examples/penny-backpack.json)

### 4.2 Remote behaviour packs

A card MAY include pack and MUST then include complete offline moves and behaviour. The exact HTTPS URL, lowercase SHA-256 digest of the uncompressed JSON bytes, and cache lifetime (1–3600 seconds) pin a version. Publish a new card revision for a changed digest. A detached pack has format opc-pack-1, moves in the same order with identical non-show fields, behaviour and optional overrides identical to the origin's declarations. Only rendering data may change. Each remote signature MUST include portable frames. The host MUST validate the [pack document](behaviour-pack.schema.json) and its projected card. Reject malformed core data. In this profile unknown well-formed unprefixed remote cue kinds are discarded before playing, and a prefixed custom cue plays its core fallback unless the host registered it (§4.5). Inline card cues use the core vocabulary or prefixed custom kinds.

1. Admit the card and verify the catalog first. Fetch on the server only, at most once per outstanding digest. Use HttpService only for an independently approved, issuer-operated public HTTPS endpoint serving at most 16 KiB. Never accept a client URL, redirect to another destination, credentials, user identifiers, compressed payloads or unbounded retries. Hosts unable to enforce these constraints MUST use the inline copy.
2. Bound raw bytes before decoding. Verify SHA-256 before parsing, then use the same strict UTF-8, duplicate-key and depth checks as cards. Cache by exact URL and digest until TTL expires. Recheck current trust and host limits even on a cache hit. Failed, expired, mismatched or unavailable data MUST immediately select inline, including when HTTP is disabled.
3. Compile by resolving the declared bases, narrowing scopes, selecting supported cues/curves and binding only approved local assets. Enforce §6 budgets and host-specific limits. A valid plan changes neither origin nor proof. No third-party Luau, loadstring, remote module require, plugins or executable model scripts may enter this process. A compromised issuer would otherwise gain execution in every adopting game. Endpoints MUST treat reads as public. Request headers do not attest to a genuine Roblox server. [Attestation feature request](https://devforum.roblox.com/t/4989252)

### 4.3 Treats

Optional treats describes snacks a host MAY offer a pet as a cosmetic gesture. treats.diet gives up to four diet tags for the pet. Each of up to eight items has a card-local ID (unique on the card), a name, an optional plain-text icon and one to four diet tags. bodies and mouths optionally list the body labels and mouth kinds the treat suits; absent means any. eat optionally selects the eating animation, color optionally tints the host's local treat prop from the palette, and at most one of reaction (a key of behaviour.reactions) or move (a move ID on the card) names what plays after eating. Without either the host plays beg and then the eat animation. Diet tags are herbivore, carnivore, omnivore, insectivore, seed, nectar, fish, fruit, vegetable, grass, leaf, nut, meat, bug, plankton and pellet. A host matches its own snack to a visiting pet by any shared diet tag and MAY show a polite refusal otherwise.

| Default | Rule |
| --- | --- |
| diet | quad, crab and other omnivore. upright, turtle herbivore. bird seed. snake carnivore. lizard, frog insectivore. fish pellet. sloth leaf. |
| eat | trunk → trunk (curl and lift), beak or bill → peck, a long or forked tongue → lick, snout or muzzle → chomp, mandibles → nibble, otherwise gulp. sip is available for nectar and drinking. |

Treats are strictly cosmetic and extend the §6 rule. No price, purchase, currency, stock, inventory, consumption, hunger, health, experience, stat, reward or trade attaches to a treat or to offering, accepting or declining one. The treat object is closed, so these members fail validation, and extensions MUST NOT add them. A host MUST NOT charge for, sell or grant anything through feeding a visiting pet.

### 4.4 Voice and body sounds

Optional voice requests sounds. voice.kind names the local voice family (silent, bark, yip, howl, meow, purr, chirp, squawk, hoot, quack, honk, trill, squeak, snort, grunt, bleat, hiss, croak, click, bubble, trumpet, chitter, hum, whistle or roar) that a host MAY render with its own licensed sounds when no card asset is approved. voice.events maps up to sixteen voice events to entries. The core voice events are greet, happy, sad, hungry, eat, drink, sleep (including a snore), alert, curious, trickDone, chatter (idle) and petted. Other names MUST be prefixed (§4.5). voice.body maps body sounds to entries: footstep, wingFlap, tailThump, splash, shellClack, rattle and shake. Each body sound needs its feature: footstep a plan other than none, wingFlap wings, tailThump a tail of at least small, shellClack a shell, rattle a rattle tail and shake fur, feathers, wool or quills. Footsteps follow the foot kind (pads and paws patter, hooves clop, talons and claws click, webbed feet and flippers slap). A silent voice declares no events.

An entry has a sound asset ID, volume 0–1 (default 0.5), an optional pitch range [low, high] within 0.5–2 (default [1, 1], the host picks uniformly per play) and cooldownMs, the minimum gap between plays (voice 500–60000, default 2000; body 100–60000, default 250). perMinute (1–12, default 6) requests a ceiling on voice plays per minute. The host decides when each event fires, for example greet on spawn or petNearby, trickDone on afterMove, eat during a treat and chatter while idle.

| Default voice.kind | Rule, first match |
| --- | --- |
| forked tongue | hiss |
| trunk | trumpet |
| beak | hiss with a shell, otherwise chirp |
| bill | quack |
| muzzle | meow |
| snout | snort when flat or short, otherwise bark |
| mandibles | click |
| plain mouth | croak with a long tongue, otherwise bubble |

Readers MUST check the §5.1 permission for every sound and mute any entry they cannot play. Rate limits protect the host's soundscape. A reader MUST play at most one voice sound per pet at a time, separate voice plays of one pet by at least 750 ms and the entry's cooldown, and play no more voice sounds per pet per rolling minute than the lowest of perMinute, its own limit and twelve. A show's sound counts toward that minute. Body sounds play only within 24 studs of the listener, footsteps at most eight per second per pet. A visiting pet MUST NOT be louder than the host's own pets, its RollOffMaxDistance MUST NOT exceed 24 studs, and at most four visiting pets are audible to one listener at once. Provide a local mute.

### 4.5 Custom events and effects

A game MAY register its own reaction events and cue kinds (effects) as `creator:name`. creator is a registered slug (§2). name starts with an ASCII letter and continues with letters and digits, 64 code points in total. The slug owner publishes each meaning, as for x. Anyone using another owner's name follows that definition, and the prefix need not match the card's creator. Hosts offer custom events like core events. A reader MUST ignore every custom event and effect it does not support and keeps reacting to the nine core events.

A custom reaction MAY name fallback, one core event. A host that does not offer the custom event MAY play that reaction for the fallback event when the card has no reaction of its own for it. Ties resolve to the lowest event name in code-point order. Only a prefixed event can declare a fallback. An unprefixed name outside the core nine remains valid in this draft for compatibility. It has no registered meaning, so only a host that deliberately offers that exact name plays it. Writers SHOULD prefix new events. A custom cue kind MUST name fallback, one core cue kind, which hosts that have not registered the effect play instead. A core cue MUST NOT declare a fallback. Custom effects obey every §6 budget, scope and consent rule. As with x, a custom name MUST NOT change the meaning of a core event, cue, budget or admission rule. Voice events use the same names and rules.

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

Packs implementing this rig MUST supply uniquely named Animation objects idle, run and jump under an Animations folder of the model. Signature clips follow §4. Use an Animator bound to the rig. §5.2 defines opc-biped-0 and §5.3 the opc-wing-0 add-on. Other rig names, including the launch labels opc-upright-0, opc-bird-0 and opc-sloth-0, are identifiers for future profiles with no bones defined. New upright, bird and sloth packs SHOULD implement opc-biped-0. Readers lacking a rig or permission for any dependency MUST use local art or the chip. Permission to view a model page does not confer rights to use its meshes, textures, audio or animations in another universe. Test the receiving experience with the owner's grants. [Roblox asset privacy](https://create.roblox.com/docs/projects/assets/privacy) · [Package permissions](https://create.roblox.com/docs/projects/assets/packages)

### 5.1 Asset permissions and portable poses

| Asset | What a different studio can render |
| --- | --- |
| Animation | Roblox permits playback across owners when the receiving experience has permission. Verify the destination universe grant. Otherwise use licensed frames locally or republish permitted art under the host. [Animation permissions](https://devforum.roblox.com/t/3852101) |
| Model/package | InsertService:LoadAsset requires creation/ownership by the experience creator, sharing by the owner, or Roblox ownership, with exceptions for open-use avatar items. Review and strip scripts offline. Pack permissions alone do not cover dependencies. [InsertService](https://create.roblox.com/docs/reference/engine/classes/InsertService) · [Packages](https://create.roblox.com/docs/projects/assets/packages) |
| Mesh and texture | Optional model.mesh and model.texture identify a moderated mesh and image for a host-owned MeshPart. Open Use assets can be used across games. Restricted meshes, images and decals need independent grants. Inspect both dependencies. [Asset privacy](https://create.roblox.com/docs/projects/assets/privacy) |
| Sound | Use a reviewed Creator Store sound or obtain a grant for private audio in the receiving experience. Mute if unavailable. [Audio assets](https://create.roblox.com/docs/audio/assets) |

Optional show.frames supplies up to 32 portable rotation keys for the bones of §5 and §§5.2–5.4. Each key has a bone, integer atMs and three XYZ Euler angles in degrees (−180…180). These are local rotations relative to bind pose, with no translation or avatar joints. Per bone, times MUST strictly increase and end within the show. At t=0 start neutral unless a zero key is present. Interpolate each degree component linearly to the next key, compose in XYZ order, hold the final pose until show end, then restore the host pose. Missing mapped bones are skipped. If none can animate, play the common base. All seven Querb signatures include curves. Test in an independently owned universe before claiming L2 or L3 interoperability.

### 5.2 Biped profile

opc-biped-0 covers critters that stand on two legs: penguins, meerkats, birds, kangaroos, upright sloths. It uses the opc-quad-0 axes, sides and parenting rules. Arms branch from Chest and exist only when anatomy feet.fore is not none; a bird has none because wings replace them. Toe is optional (a perching grip). Hips sits at the leg sockets with Spine and Chest above, leaning as the neutral sculpt leans.

```
Root → Hips → Spine → Chest → Neck → Head → Jaw
Head → EarL / EarR
Chest → ArmUp{L,R} → ArmLo{L,R} → Hand{L,R}
Hips → LegUp{L,R} → LegLo{L,R} → Foot{L,R} → Toe{L,R}
Hips → Tail1 → Tail2
```

Place OPC_head on the crown, OPC_face at eye midpoint in front of the muzzle or beak base, OPC_neck at the collar centre, OPC_back between the shoulder blades and OPC_body at torso centre. feet requires OPC_footL and OPC_footR at sole centres. hands requires OPC_handL and OPC_handR at palm centres. Local +Y points up and −Z forward in the neutral pose. Packs MUST supply idle, run and jump; run is the critter's own gait (waddle, hop or walk). A reader lacking this profile uses local art or the chip and MUST NOT retarget biped clips onto a quad rig.

### 5.3 Wing add-on and rig composition

A rig is one base profile plus optional add-ons. model.rig names the base and model.addons lists up to four add-ons. On a card with anatomy, a known base must match the plan (§5.5). opc-wing-0 attaches to opc-quad-0 or opc-biped-0 (bird, bat, griffin, flying dog, dragon) and requires wings other than none. WingUp roots at the shoulder blade: above ForeUp on a quad, at the arm socket on an armless biped and behind ArmUp on a biped with arms. Bind the wings folded along the body as sculpted. Spreading swings each wing outward about the model Y axis (negative degrees for L, positive for R), and flapping then lifts it about Z. Feather bones (0–3 per side, anatomy wings.feathers) fan the primaries. Place OPC_wingL and OPC_wingR on each WingUp near its root.

```
Chest → WingUp{L,R} → WingLo{L,R} → WingTip{L,R}
WingTip{L,R} → WingFeather{L,R}{1,2,3}
```

| Composition | Required Animation objects | Reader without it |
| --- | --- | --- |
| opc-quad-0 | idle, run, jump | Local art or the chip |
| opc-biped-0 | idle, run, jump | Local art or the chip, never a quad retarget |
| base + opc-wing-0, flight fly, glide or flap | base clips plus flap and glide; fold optional | Play the base clips, skip wing bones in frames, use jump for flap and idle at hover height for glide |
| base + opc-wing-0, flight none (flipper, tiny) | base clips plus flap | Base clips, wave for flap |
| plan none (no rig) | none; an optional idle loop for the vessel | The vessel idle of §4.1 |

A winged card carried in hover SHOULD glide or flap. A reader ignores an unknown add-on and every bone it adds. The base profile always decides the slots and fallbacks that remain.

### 5.4 Anatomy features

Optional anatomy describes visible body parts so a reader can choose poses, slots, sounds and eat styles without a pack. Every member is optional. An omitted member takes the body default below. Core values are closed enums, and unknown values fail validation. A game adds its own features through anatomy.custom: up to eight distinct `creator:name` IDs (§4.5), each with like, the core feature whose fallback a reader applies: ears, horns, antlers, crest, comb, mane, frill, antennae, whiskers, wattle, trunk, tongue, tail, wings, one of the extras, or none to ignore it. Explicit members MUST NOT contradict each other: a beak shape needs a beak or bill, a mouth length a snout, muzzle or trunk, tail bones a tail and a tail at least one bone, flight and feather bones wings (feathers only feathered ones), and flippers and tiny wings cannot fly. A quad plan needs four feet, a biped plan two, and covering length is for fur or wool.

| body | plan | mouth | ears | tail | feet fore / hind | wings | covering |
| --- | --- | --- | --- | --- | --- | --- | --- |
| quad, other | quad | snout medium | pointy | medium | paws / paws | none | fur short |
| upright | biped | snout short | rounded | medium | paws / paws | none | fur short |
| bird | biped | beak short | none | fan | none / talons | feathered, fly | feathers |
| snake | none | snout short, forked tongue | none | long | none / none | none | scales |
| lizard | quad | snout medium, forked tongue | none | long | claws / claws | none | scales |
| turtle | quad | beak short | none | stub | claws / claws | none | shell, extra shell |
| frog | quad | plain mouth, long tongue, big eyes | none | none | webbed / webbed | none | skin |
| fish | none | plain mouth | none | fin | none / none | none | scales |
| crab | quad | mandibles, eye stalks | none | none | claws / claws | none | shell, extra shell |
| sloth | biped | snout flat | tiny | stub | claws / claws | none | fur long |

A crab walks on the quad chains, its claws on the fore chains and its walking legs on the hind chains. Unlisted defaults are two normal eyes, nose wet (nares for birds, slit for reptiles and frogs, none for fish and crabs), no horns, antlers, crest, comb, mane, frill or antennae, teeth small and tongue normal (none for beaks, bills, mandibles and plain mouths), whiskers only on a muzzle, and no wattle, jowls, patterns or other extras. Mouth kinds default to snout length medium, muzzle length short with whiskers, trunk length long, beak shape short and bill shape wide. Wool defaults to curly. Feathered, membrane and insect wings default to flight fly, flippers and tiny wings to none, and feather bones to 0. Feet on a plan-none pet describe appendages only, with no rig and no footsteps. An explicit plan that differs from the body's takes that plan's feet (paws for quad and biped, none for none). An explicit mouth kind that differs takes that kind's defaults. A tail kind sets the default bone count and length: none 0, stub 1 (0.1 body lengths), small 2 (0.25), medium 2 (0.45), long 4 (0.8), fluffy 2 (0.6), curled 3 (0.35), prehensile 6 (1), fan 2 (0.5), flat 2 (0.4), club 3, rattle 4, plume 3 and thick 4 (0.8 each), fin 2 (0.3).

Each feature lists the optional bones it adds, the slot it offers, the shared moves that adapt to it and what a reader that does not know it does. Every added bone is optional. A reader maps the bones it knows and skips the rest, as §5.1 already requires for frames.

| Feature | Values | Optional bones | Slot | Moves that adapt | Unknown to reader |
| --- | --- | --- | --- | --- | --- |
| plan | quad, biped, none | §5 or §5.2 chains | paws, saddle / feet, hands | Every move uses the plan's column of §4 | none: vessel or swim height, never walked |
| mouth snout, muzzle | length flat, short, medium, long; whiskers, jowls | Jaw, WhiskerL/R | – | speak opens the jaw; chomp | Jaw only |
| mouth beak, bill | short, hooked, long, wide, spoon, crossed, cone | Jaw is the lower mandible | – | speak; peck; beg tips the beak up | Open the jaw |
| mouth trunk | length | Trunk1→Trunk4 from Head | – | speak raises it; trunk curl; wave swings it without hands | Nod the head |
| mouth mandibles, plain mouth | – | MandibleL/R from Head, or Jaw | – | nibble, gulp; speak clicks or opens | Jaw only |
| tongue | none, normal, long, forked | Tongue1→Tongue2 from Jaw | – | lick; speak flicks or pants | Skip |
| teeth, wattle | none, small, buck, fangs, tusks; wattle | Wattle from Jaw | – | Wattle wobbles on speak and dance | Skip |
| ears | none, tiny, small, pointy, big, rounded, floppy, long, lop, tufted, fins | EarL/R; EarL2/R2 for floppy, long, lop | – | Perk on alert, droop on sad, flap on shake | Rigid with Head |
| horns, antlers | horns none, nubs, short, curled, long, single; antlers none, nubs, branched, palmate | HornL/R, Horn (single), AntlerL/R | horns | playbow lowers them | Rigid with Head |
| crest, comb | none, feather, spiky, fin, casque; comb | Crest | – | Raised on alert and speak | Rigid |
| mane, frill | none, short, long, ruff; frill | Mane, Frill from Neck | – | Mane swings on shake and dance; frill flares on alert and speak | Rigid, frill folded |
| antennae | none, short, long, feathery | AntennaL1→L2, AntennaR1→R2 | – | Twitch on curious | Rigid |
| eyes, nose | count 0–8, size small, normal, big, huge, stalks; nose none, button, wet, pig, slit, nares | – | – | Blink, close for sleep, sniff on curious and treats | Host eyes |
| tail | none, stub, small, medium, long, fluffy, curled, prehensile, fan, flat, club, rattle, plume, thick, fin; bones 0–8; length 0–3 | Tail1…TailN, TailTip for fan, club and rattle | tail | Wag and swish; dance; rattle shakes TailTip; fan spreads on display | Tail1 and Tail2 only |
| feet | paws, pads, hooves, talons, claws, webbed, hands, flippers, none | ToeL/R for biped talons | paws / feet / hands | beg and wave use the fore feet; footsteps follow the kind | The rig's feet |
| wings | kind none, feathered, membrane, insect, flipper, tiny; flight none, flap, glide, fly; feathers 0–3 | opc-wing-0 chains | wings | jump flaps, wave sweeps a wing, spin banks, sit folds | Folded, wing bones skipped |
| covering | fur, feathers, scales, shell, quills, skin, wool; length short, long, curly; up to four of spots, stripes, patches, gradient, rings, mask, socks, tip, speckles, bands | – | – | shake for fur, feathers, wool and quills | Coat colour |
| extras | pouch, hump, belly, shell, glow, gills, spines, dewlap, cheeks | Pouch, Hump, Belly, Shell, GillL/R, Dewlap | pouch | rollover shows the belly; lie and sleep hide in the shell; gills flutter; dewlap flares on alert; cheeks puff on eat | Rigid; no light for glow |

A wag or swish spreads its total sweep evenly over the tail bones and slows with tail length, so a stub flicks and a long tail sways. Small means any tail other than none and stub. Glow parts use OPC_glow1 and OPC_glow2 attachments. Each counts against the §6 light budget, at most two per pet. Shared moves choose by feature: wave uses a hand, otherwise a wing tip, the trunk or the tail. speak uses the mouth together with any frill or crest. A winged jump adds a flap. sleep hides a shelled pet in its shell and coils or floats a plan-none pet inside its vessel. A biped beg stands tall.

### 5.5 Wear slots and dye channels

Each rig declares its slots and features add more. A card MUST NOT list a slot its resolved anatomy does not offer. For compatibility, a card without anatomy keeps the 0.1 meaning of the six original slots and of every rig name on every body. Including an anatomy object, even an empty one, opts the card into the anatomy rules: paws needs plan quad, model.rig opc-quad-0 or opc-biped-0 must match the plan, and a plan-none pet cannot follow on foot (§4.1). Every newer slot always needs its rig or feature, using the defaults when anatomy is absent.

| Slot | Attachments | Offered when |
| --- | --- | --- |
| head, face, neck, back, body | OPC_head, OPC_face, OPC_neck, OPC_back, OPC_body | Every plan |
| paws | OPC_pawFL, OPC_pawFR, OPC_pawBL, OPC_pawBR | quad |
| saddle | OPC_saddle at mid-back over Spine, behind any hump | quad |
| feet | OPC_footL, OPC_footR | biped |
| hands | OPC_handL, OPC_handR | biped with fore feet |
| wings | OPC_wingL, OPC_wingR | wings other than none |
| tail | OPC_tail on top of Tail1, a third of the way along | a tail of at least small |
| horns | OPC_hornL, OPC_hornR, or OPC_horn for a single horn | horns or antlers |
| pouch | OPC_pouch at the pouch opening | the pouch extra |

dyeSlots lists at most eight of coat, accent, belly, muzzle, nose, eyes, ears, mane, crest, horns, beak, wing, tail, tailTip, feet, shell, pattern and glow. colors.parts gives up to twelve colours for channels other than coat and accent; an absent part uses coat. Every pattern on the covering shares the pattern channel. Coat, accent and belly are always available. Each other channel needs its feature: muzzle a snout, muzzle or trunk, nose a nose, eyes at least one eye, ears, mane, crest (or comb), horns (or antlers), beak a beak or bill, wing wings, tail any tail, tailTip a tail of at least small, feet any feet, shell a shell, pattern a pattern and glow the glow extra. Cue palettes stay coat, accent and extra1–extra8.

## 6. Security considerations and platform policy

Paid pets MUST have portable set to none. Any paid route counts, including a purchase with currency obtainable for Robux, a mixed free/paid entitlement or an indirect randomized purchase. Classify that route as robux or softCurrency even if a particular player paid nothing. Free means universal. Earned and event mean play or event acquisition without a paid route. A receiver MUST decline local-only and untrusted cards. A visiting pet MUST be cosmetic and session-only. No purchase prompt, trade, inventory grant, stats, rewards or currency follows from admission, from feeding a treat (§4.3) or from any voice, anatomy or custom event.

Roblox documents the end of cross-game pass sales and imposes odds disclosure and eligibility requirements on paid random items, including indirect purchases. OPC excludes all paid acquisition to avoid transporting the associated benefits and proof obligations. This protocol choice goes beyond the platform rules on those specific transactions. [Pass sales](https://create.roblox.com/docs/production/monetization/passes) · [Paid random item policy](https://create.roblox.com/docs/production/monetization/paid-random-items)

A copied card can describe any badge. Before onboarding, the reader MUST verify issuer control, the issuer's exact pet-to-badge and acquisition mapping, and each badge's awardingUniverse.id using Roblox badge metadata. Independently pin those bindings on the server. A badge from the right universe may still represent a different achievement. Validate the card against the trusted binding before any ownership query. For badge proof the server MUST query BadgeService for the currently connected player's Player.User value and a pinned badge (use that connection's Player.UserId only on old engines lacking User). One confirmed match is sufficient. A timeout, throttle, disabled mapping, missing player or unavailable service MUST deny the visit. Coalesce concurrent checks, bound retries with backoff and clear session state on departure. Never persist a positive client response or accept a screenshot, copied card or prior session as evidence. Remove revoked mappings and invalidate active visitors. Where refunds or revocation can invalidate a badge's meaning, decline that route unless fresh issuer evidence independently resolves it. [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService) · [Example badge metadata](https://badges.roblox.com/v1/badges/2033495139849322)

The May 29, 2026 cross-game sales change covers passes and developer products. Avatar Marketplace items remain a cross-experience channel. OPC readers MAY implement the experimental wearable profile and SHOULD explore it with consenting partners. Verify the catalog's asset-to-card mapping and the accessory creator's kind and ID against origin.creator. Independently observe a listed asset on the connected player's server-applied avatar, such as the applied HumanoidDescription accessory list. The host MUST remove the overlay on unequip, appearance replacement or departure. UGC accessories carry no behaviour scripts. The host plays the cosmetic overlay from the card. Here acquire describes the overlay on an already worn accessory, never a transferable paid pet, pass or product. No purchase or inventory scan is permitted. Rarity is display only. Cards and extensions MUST NOT carry roll odds, luck boosts, hatch rewards or saleable randomized outcomes. [Sales change](https://devforum.roblox.com/t/4618396) · [Paid random item clarification](https://devforum.roblox.com/t/4654622)

None proof is eligible only for a trusted universal free card. UGC and token descriptors are reserved for experimentation. Readers of this profile MUST decline them for visits. Do not fetch a token issuer URL from input. Consumers MUST load only independently reviewed, Roblox-moderated, permitted assets. Configure assets locally. Never execute a pack script or load arbitrary code. Treat client events as untrusted requests. Effects MUST NOT influence shared Lighting, physics on players, camera control, health, currency or stats. Reader limits per active show are eight cues, up to eight emitted particles per cue, eight temporary lights maximum (glow parts included), one sound and eight seconds elapsed. Voice and body sounds follow the §4.4 rate limits. Area renderings SHOULD stay within eight studs. Limit concurrent shows across pets and stop on despawn. Provide local mute/reduced-effects controls.

## 7. Privacy considerations

Cards and extensions MUST NOT contain player IDs, account names, receipts, ownership histories, tokens, or per-player tracking URLs. Treat names and icons as display text. Bind player identity inside the receiving server using the active connection. Send only the lookup required by the configured proof mechanism. Do not disclose the visiting roster to the issuer. A user ID from another game means nothing here. Readers MUST NOT perform cross-game user-keyed DataStore lookups, fingerprint players or use visits for cross-game analytics. Public author identity in origin denotes the publisher only. An issuer publishing its own OPC catalog consents to official checks of the badges it lists. Obtain the visiting player’s consent before lookup. Verify owner authorization separately for mirrors and variants. A card sent by a player conveys neither consent. For optional persistent per-player display caches, use host-local keys covered by an automated RTBF deletion template containing `{UserId}`. Cache entries never authorize admission. [Data Stewardship Principles](https://devforum.roblox.com/t/4579220) · [RTBF templates](https://devforum.roblox.com/t/4568086)

Keep temporary eligibility results in session memory and discard them on departure. Aggregate diagnostics without recording badge/user pairs.

## 8. Implementing and reviewing the draft

The schema validates individual JSON objects. The checker additionally enforces wire syntax and relationships; neither can establish that an issuer controls a universe or that a badge holder is entitled. Implementers should run the same valid and invalid documents against their parser, test denial with a simulated service error and report their proof methods and display level when listing a game. [API contract](../../docs/API.md) · [Vectors](../../vectors/) · [Change process](../../GOVERNANCE.md)

### 8.1 Open partner test

Roblox announced scoped IDs for new players and a planned consent-based account-linking API. Ban Lists were announced for January 29, 2027 before scoped IDs. Hosts retain their usual moderation controls. No OPC reader relies on account linking. Current BadgeService documentation permits cross-universe checks for a player recently in the requesting server. **Unverified after rollout:** will a newly scoped player visiting a different universe receive the expected badge result? In two independently owned opt-in experiences, earn a listed badge in A, explicitly request the cosmetic in B with Player.User, repeat with a new nonholder and a returning holder, then simulate throttle and disconnection. Record only aggregate pass/fail, engine version and opt-in state. If the positive control fails, disable that proof route. [Scoped IDs](https://devforum.roblox.com/t/4677155) · [Ban Lists timetable](https://devforum.roblox.com/t/4984348) · [BadgeService](https://create.roblox.com/docs/reference/engine/classes/BadgeService)

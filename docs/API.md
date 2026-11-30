# Reader API 1.1.0

This module release targets wire draft 0.1. Pin the reviewed Git commit in Studio or Lune. A schema match checks structure. Ownership and art grants require independent server evidence. Keep the original card separate from the compiled display plan.

## Stable validation API

Install opc, schema and json as sibling ModuleScripts. In Lune use relative requires. json returns the decoder function. Input is UTF-8 bytes in a Luau string. The decoder throws on malformed JSON, duplicate members or wire limits. Use pcall at an untrusted boundary. It preserves array/object metatables and a null sentinel. Native JSONDecode loses these distinctions. Hand-built tables with no keys are ambiguous. Use setmetatable({}, opc.object) or opc.array for wire construction.

| Call | Input and result |
| --- | --- |
| decode(bytes) | Strict card, catalog or envelope value. Throws on wire errors. |
| opc.check(card) | List of diagnostic strings, empty on success. Messages and ordering can change. |
| opc.checkAll(cards) | Validates an array, including duplicate identities. Same result type. |
| opc.document(value) | Returns normalized card array and errors. A malformed envelope yields nil and errors. |
| opc.encode(value, order?) | Pretty UTF-8 JSON string for acyclic JSON-shaped values. Optional "card" orders card members. No cryptographic canonicalization. Hash the original bytes. |
| opc.playerSubject(player) | Connected Player.User, or the host-local UserId when the property is unavailable on old engines. Never serialize it. |
| opc.canVisitBadge(card, trust, hasBadge) | Boolean. trust.card is the complete server-pinned catalog card and trust.badges maps badge IDs to independently verified awarding universe IDs. Rejects any content mismatch before lookup. For each listed badge, invokes hasBadge(id), bound to the consenting, connected player. Any error or nonboolean result denies. A confirmed true admits. |
| opc.anatomy(card) | Resolved anatomy of a validated card: plan, mouth, head (with eyes), tail {kind, bones, length}, feet {fore, hind}, wings {kind, flight, feathers}, covering {kind, length, patterns}, extras as a set and custom. Every member is filled from the §5.4 body defaults. Pure and allocation-only. |
| opc.slots(card) | Ordered list of wear slots the resolved anatomy offers (§5.5). A card without anatomy may still list legacy slots outside it. |
| opc.diet(card), opc.eatStyle(card, treat?), opc.voiceKind(card) | The pet's diet tags, the eat animation for a treat (its own eat, else by mouth) and the local voice family, with the §4.3 and §4.4 defaults. |
| opc.isPrefixed(name), opc.CORE_EVENTS | Whether a name is a `creator:name` custom identifier, and the set of nine core reaction events. |
| opc.VERSION, opc.API_VERSION | Wire marker and independent module SemVer strings. |

```luau
local ok, value = pcall(decode, bytes)
if not ok then return end
local cards, errors = opc.document(value)
if #errors > 0 then return end
print(cards[1].origin.game)
```

check.luau accepts one or more paths, reports per-file results, and exits 0 for success, 1 for invalid/unreadable input, 2 for missing arguments. Schema release URLs and the accepted documents are part of the API contract. [Language-neutral vectors](../vectors/) · [Server admission example](../README.md)

## Experimental rendering and wearable APIs

| Call | Input and result |
| --- | --- |
| opc.canWear(card, trust, worn) | Boolean. trust.card is the reviewed card. trust.creators maps each listed asset ID to its verified public creator {kind,id}. worn maps current server-observed accessory IDs to true. Re-evaluate on appearance changes. |
| packs.new(fetch, sha256, now?) | Returns resolve(card, hostUniverse, maximumScope, pin). Supply a bounded issuer-only byte fetcher and lowercase hex SHA-256 function. The optional monotonic clock returns seconds. One resolver per server. |
| resolve(...) | Returns a plain playback card and "inline" or "remote", or nil,"invalid" for an invalid card or scope. pin is a trusted {url,sha256} or nil to stay offline. A concurrent request for an in-flight digest uses the inline plan. The host applies its outbound rate limit. Expiry, IO errors, digest mismatch and invalid remote data select the valid offline plan. Record the host, revision, selected digest and effective scope with the plan. Never use a compiled plan to authorize a player. |
| cues.play(root, plan, moveId, host) | Client presentation on a cosmetic BasePart. Returns idempotent stop(), or nil and "invalid", "unknown", "busy" or "chip". Display the chip if the move cannot play. |
| cues.ambient(root, plan, event, host) | Plays the declared reaction with the same result convention. Returns nil,"ignored" for unoffered or unrecognized host events. |
| cues.reactionFor(plan, event, host) | The reaction ambient would play, or nil. For an offered core event without its own reaction it returns a prefixed custom reaction that names it as fallback and that the host does not offer, lowest name first. |
| cues.carry(plan, avatar, groundFrame, supportedModes, during?) | On a validated plan returns world CFrame, relative scale and effective mode. Missing point/mode falls back to groundFrame, 1, "follow". Move only the cosmetic model. |

host.pack(name) plays an approved named local clip. host.bones maps standard bone names to receiver-owned Bones for portable curves. host.base(id) implements the twelve common moves. host.during(mode) temporarily changes carry state. Each callback starts synchronously and returns cleanup, or nil to decline. host.events and host.sounds are sets of locally enabled event names (core or prefixed) and reviewed sound IDs. Optional host.effects maps registered prefixed cue kinds to functions (root, cue, color, radius) returning cleanup; any other custom cue plays its core fallback. The player tries pack, curves, common base, then chip. Set sounds empty for mute. The host may suppress cues for reduced effects. The player restricts wide cues to six studs and caps active timelines at twelve per client. Keep stop() and call it on unequip or removal.

```luau
local resolve = packs.new(fetchApproved, hashHex)
local plan, source = resolve(card, game.GameId, "area", approvedPin)
local stop, reason = cues.play(root, plan, "skypaint", host)
```

For a Roblox server adapter, fetchApproved can call HttpService:GetAsync on the exact reviewed, nonredirecting issuer endpoint with no player parameters. Only enable it for a deployment that enforces the endpoint and response-size contract, for example via a host-controlled size-limiting relay. Return the original bytes. For hashHex use EncodingService:ComputeStringHash(bytes, Enum.HashAlgorithm.Sha256), converting each binary output byte with string.format("%02x", byte). The default installation can pass nil as pin and works without HTTP. [EncodingService](https://create.roblox.com/docs/reference/engine/classes/EncodingService) · [Pack format](../spec/0.1/README.md#42-remote-behaviour-packs)

## Compatibility and deprecation

Stable module changes use SemVer independently of card revisions and format releases. Compatible additions bump minor, corrections bump patch, and removals or changed contracts bump major. Announce a stable deprecation in a public PR, the changelog and this document with a replacement. Keep it working for at least two minor releases and 90 days, then remove only in a major release. The same minimum applies to deprecated wire fields before a new major removes them. For an unsafe proof, revoke trust immediately while preserving syntax. Experimental rendering APIs may change in a documented minor release after normative review. Run the shared wire vectors, round trips, proof denial, wearable, pack, anatomy-default and custom-event assertions for each API change. Module 1.1.0 adds the anatomy, slot, diet, eat, voice and custom-event helpers without changing any 1.0.0 call.

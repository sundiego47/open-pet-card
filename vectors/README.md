# Running the contract

Each UTF-8 file in valid/ must decode and pass card/catalog validation. Each file in invalid/ must fail. Start from the original bytes to retain duplicate members and object/array distinctions. A single-card JSON Schema validator covers the structural subset. Cross-field references, dates, end times, uniqueness across cards, wire limits and runtime eligibility require the semantic checks described in the spec.

packs/demo.json is a detached pack for valid/remote.json. The exact bytes including its trailing newline determine the digest. It includes a future cue that a host discards. Run lune run tools/vectors.luau at repository root to check classification, round trips, server trust and fallbacks. Synthetic IDs and example.org URLs in these fixtures are never production trust anchors. The OPC-0002 fixtures (anatomy, rigs, bowl, slots, dye channels, treats, voice and custom events) start from minimal.json and change only the member under test.

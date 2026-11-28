# Contributing

Start with one card from your game and describe what another game should be able to render. Share synthetic examples or released public assets with permission. Exclude player data. Report an untrusted proof bypass privately through the repository owner's GitHub contact before disclosing player data.

1. Open a public PR for every spec or API change. Mark normative/editorial, api and breaking as applicable. For normative changes add a numbered proposal and allow at least seven calendar days of review. Editorial corrections have no minimum window.
2. Edit spec/0.1 and its schema together. Run python3 tools/sync-schema.py to refresh the discovery copy and embedded checker schema. Add focused language-neutral vectors and a CHANGELOG entry. Keep API documentation and migration instructions current.
3. Run lune run tools/vectors.luau and lune run tools/check.luau examples/*.json. Include results and the supported host capabilities. Directory additions should document the real deployment and evidence of issuer control.

Contributions use the terms for their destination files. Include credit and reuse terms for contributed artwork. [Governance](GOVERNANCE.md) · [Licensing](LICENSING.md) · [Code of conduct](CODE_OF_CONDUCT.md)

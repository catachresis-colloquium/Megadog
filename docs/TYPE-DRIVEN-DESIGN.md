# Type-driven design practices for MegaDog

These practices are *inspired by* Echo Types, CNO/OND, Choreographic Types, cut-calculus, Occupancy Types, linear-resource disciplines, and epistemic warrant work. They are engineering specifications and test models, not a formal verification of MegaDog. A model test only covers the modeled behavior; it is not evidence that production Pony/Kotlin/Vyper code implements the model unless a tested connection is added.

## Loss maps, fibres, and residue

For a non-injective function `f : X -> Y`, the fibre `Echo_f(y) = {x in X | f(x)=y}` lists all possible inputs behind an output. A summary with multiple possible inputs cannot be used to reconstruct authoritative state.

| Research idea | MegaDog boundary | Invariant | Executable check | Out-of-scope residue |
|---|---|---|---|---|
| Echo / exactness | Authoritative treat/merge counts: integer source to integer wire/storage values | No logarithmic, floating, rounded, truncated, or lossy encoding of authoritative counts; overflow/underflow rejects | Long-session exact integer reference regression; contract and server integration tests are still required | No representation may exceed its declared integer range |
| Echo / batch | Ordered valid events and batch encoding -> Merkle root / batch summary | A root commits to canonical encoded leaves but cannot itself recover them or prove omitted events absent | Collision/property tests for toy lossy digests; production must use cryptographic hash + published leaf/proof checks | Leaf order, canonical encoding, proof/data availability, omitted events, and server correctness are not implied by a root |
| Echo / art | Merge-history inputs -> fixed-width dogtag seed and rendered pixels | Seed/image are derived art only, never authoritative balance, ownership, or outcome evidence | Distinct histories producing the same deliberately lossy toy seed are tested; never reverse-map seed to history | Exact parent order/history and source parameters may be lost; image renderer/version differences remain |
| Echo / reconnect | Complete server ledger/state -> bounded reconnect snapshot | Snapshot is a current-state view, not an event history; only exact fields can be authoritative | Snapshot projection test verifies only declared exact fields survive | Intermediate events, old nonce outcomes, and explanatory history may be omitted |
| Echo / WebSocket summary | Internal state/events -> notification/message summary | Message is advisory; server transition and durable evidence determine acceptance | Test identical summaries from distinct details; no summary may recreate authoritative state | Omitted details, timing, ordering, delivery, and retry identity |
| CNO | Action transition over observable state | Rejected actions preserve dogs, balances, ownership, event log, pending batches, and nonce state | Python reference tests cover rejected actions and duplicates; Pony implementation parity remains required | Process-level logs/metrics are not game state |
| OND | Secret input -> pre-reveal transcript | No secret randomness currently drives game odds; if introduced, commit-reveal/VRF and explicit observer model required | Transcript equality tests over the reference observation model | Timing, packet size, cache/power behavior, logs, operator access, and other side channels |
| Choreography / cut | Client ↔ server ↔ chain adapter | A cut is causally consistent; `minted` requires checked chain confirmation | State-machine tests reject minted-before-confirmation and inconsistent cuts | Network delay, reorg policy, availability, and external chain finality assumptions |
| Cut-calculus | Sequence of finite gameplay epochs | At every cut, balances/ownership/merges/pending rewards equal exact valid prior events | 50,000-step large-balance regression | Runtime uses ordinary finite counters; no ordinal/transfinite machinery |
| Occupancy | Queue, batch, connection buffers | Enforce configured high-water limits; never silently drop authoritative actions | Slow-chain queue model stays under caps and rejects/backpressures | Occupancy bound is not total-cost bound or a type-level grade |
| Linear resources / WF-OF | Session owns connection; batch owns buffer; adapter owns subscription | Ranked ownership is acyclic; close exactly once; teardown reaches zero residue | Reference teardown tests; production resource handles need Pony/Kotlin integration tests | OS/GPU/runtime callbacks and native leaks are not modeled by reference tests |
| Sound warrants | UI/server/chain claims | Evidence is claim-specific; warrant is evidence, not truth | Protocol transition tests; on-chain verification and proof tooling required | Chain reorgs, key compromise, false upstream data, and coercion remain trust concerns |

### Loss maps and residue list

* **Treat encoding:** current contract fields use `uint256` exact integers. The source-level server still uses logarithmic `I128` fields, so the end-to-end authoritative path is not yet exact. Do not bridge these formats by approximation. Before deploying a changed contract schema, establish deployment status and choose a migration/versioning path.
* **Batch aggregation / root:** `events -> canonical leaves -> root` discards convenient access to individual events. The root preserves a cryptographic commitment only if the hash, encoding, tree rules, and leaves are sound and available. It does not prove that all expected events were submitted. Server implementation currently contains a simplified XOR hash and placeholder chain submission; these are not production warrants.
* **Dogtag seed:** full merge history and block input map to fixed-width seed/art. Collisions are inevitable by pigeonhole principle and may also arise from simplified/XOR seed logic. Seed/art are derived, not authoritative. Never recover balances, ownership, or game history from art.
* **Reconnect snapshot:** snapshot is a projection of current state, not a replayable event log. Preserve exact balance/owner/level fields and a version/cut identifier; document omitted history and pending action identifiers.
* **WebSocket summaries:** notifications may omit details or be duplicated/reordered. Carry request IDs and explicit `pending/accepted/rejected/confirmed` states; use authenticated server transitions and proofs for stronger claims.

### CNO: rejected action is a no-op

Define observable game state as the structural tuple `(dogs, owner-index, exact balances, merge counts, accepted-event sequence, per-player nonce/request IDs, pending batch records, confirmed cut)`. For action `a`, if validation rejects `a`, the post-state must equal the pre-state structurally. Validate ownership, existence, same-level eligibility, distinct dog IDs, nonce freshness, capacity, and arithmetic bounds before mutation. Multi-step mutations must commit atomically or restore a prior immutable snapshot. Operational logs can record rejection but must not change the observable game-state tuple.

### OND: secrets and observation model

There is no supported hidden-randomness outcome protocol in the current code. Dogtag seeds are deterministic art inputs, not secret randomness. If hidden randomness is added, specify `O(pre-reveal)` for client, server, and chain observers; commit to a secret before accepting actions, reveal/verifiably derive it after the commitment point, and test equal pre-reveal transcripts for different secrets under that declared model. Nothing on Polygon is secret: contract storage, events, and calldata are public. The model explicitly excludes timing, packet size, cache behavior, power, process logs, and operator access; this is not physical non-interference or side-channel protection.

### Cut exactness and failure classes

At each finite action/epoch cut `n`, authoritative state must equal the exact fold of valid events through `n`: balances, dog ownership, merge count, and pending rewards. **Leak** means small silent per-step error (rounding, truncation, swallowed message, off-by-one); exact arithmetic and long-session tests are intended to make leaks impossible on authoritative values. **Catastrophe** means total/irrecoverable loss (dropped batch, lost key, destroyed authoritative record); it requires explicit failure visibility and recovery/reconciliation, never silent repair. No ordinals or transfinite ranks belong in runtime code.

### Warrants and truth

A UI message, server signature, token, or pending receipt is evidence, not fact. The claim-specific warrants are:

| Claim | Required warrant | Does not establish |
|---|---|---|
| Move accepted | Successful server state transition with request ID/cut | Chain inclusion or permanence |
| Included in batch | Leaf plus canonical Merkle proof against published root | That the server included every valid event |
| Minted | Checked transaction receipt and configured confirmation threshold | Ownership at a later block or immunity to chain reorganization |
| Owned by player | On-chain ownership lookup at a named block | Fair server behavior or future ownership |
| Dogtag image matches dog | Deterministic seed inputs + renderer/version + content hash check | Ownership, rarity, or outcome fairness |

Trusted base: until proof publication and independent client verification exist, clients trust the Pony server for ordering, validation, and availability of off-chain state. They can independently inspect public contract state, transaction receipts, ownership, and any batch root/proof whose encoding and data are available. A server signature authenticates who made a statement; it does not make the statement true.

## Ranked ownership and teardown

Design ownership edges from shorter-lived child to longer-lived owner: `process rank 0 > player session rank 1 > connection rank 2 > request callback rank 3`; separately `process > chain adapter > subscription`, `process > pending batch > encoded buffer`, and `process > renderer session > GPU handle > export file`. Child rank must be strictly greater than parent rank in this displayed lifetime ordering (equivalently, numeric teardown rank decreases toward children); no resource may own an ancestor. Teardown goes children-first and terminates at `perp`: zero open handles, callbacks, subscriptions, and unconfirmed buffers. These are design targets, not a claim that TS-1..TS-7 or a linear type system is implemented.

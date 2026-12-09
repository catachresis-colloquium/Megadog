# MegaDog occupancy bounds

These are initial operational limits for implementation and load-test configuration; they are not yet enforced by all production paths. A measured live-byte count is not a type-level occupancy grade, and an occupancy bound is not a bound on total CPU, gas, storage, or lifetime cost.

| Resource | Initial hard high-water mark | At limit |
|---|---:|---|
| Pending moves per player | 100 | Backpressure/reject new action as retryable; never silently drop accepted move |
| Pending moves server-wide | 10,000 | Stop accepting new moves; alert; retain accepted moves durably |
| Encoded batch | 256 KiB | Split before submission at event boundaries; reject a single oversized event explicitly |
| In-flight unconfirmed batches | 4 | Pause batch creation/submission and retain accepted moves until confirmation |
| WebSocket outbound frames per connection | 128 | Pause reads/backpressure; disconnect with resumable cursor if prolonged |
| WebSocket outbound bytes per connection | 1 MiB | Same as above; discard only replaceable derived notifications, never state transitions |
| Retained batch history | 64 confirmed batches / 24 hours, whichever is larger | Archive proof/data before pruning; never prune unconfirmed batches |
| Android 4K export renderer memory | 256 MiB target cap | Cancel export cleanly with explicit message; preserve game state |

Values are capacity defaults to be validated against measured workloads and supported devices. Update this table only alongside config and slow-consumer tests. `max_pending_moves_per_player`, `max_pending_moves_server`, `max_batch_bytes`, `max_inflight_unconfirmed_batches`, `max_ws_send_frames`, `max_ws_send_bytes`, `confirmed_batch_history_count`, `confirmed_batch_history_seconds`, and `android_4k_export_memory_bytes` are the config keys proposed for implementation. They are not wired into every server component yet.

## Reclamation frontier

**Protocol frontier = reclamation.** A submitted batch and its encoded buffer remain owned and retained until a checked confirmation cut arrives. Only then may retry/recovery buffers be freed, and only after required leaves/proofs are archived. The current `BatchAggregator` source clears pending diffs immediately after placeholder submission; that violates this rule and must be replaced before production use. A chain outage should fill bounded queues and trigger explicit backpressure, not erase authoritative work.

## Classification

* Authoritative move queue, unconfirmed batch, nonce/idempotency record: reject/backpressure or durable spill; never drop silently.
* Derived art preview, analytics, replaceable snapshot notification: may be coalesced or dropped with a visible gap marker.
* No occupancy number constrains cumulative lifetime history or chain cost. Those need separate retention, cost, and rate policies.

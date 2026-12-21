# Changelog

## 0.1.0 (2026-12-21)

First version, extracted from the caches in the Ruby Spins Campfire port.

- `SpinMemo::Cache`: bounded by entries and bytes, oldest out first, emptied when its
  version moves or after a fork, with `read(key, version)` for blockless lookups that
  can share one version check.
- `SpinMemo::Slots`: one value per `id % count`, with snapshot batches.
- `SpinMemo::PerSecond`: a value recomputed at most once per second per thread.
- RBS signatures in `sig/spin_memo.rbs`, shipped in the gem.

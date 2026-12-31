# Changelog

## Unreleased

- `bin/strict` refuses new dynamic calls when the gem is compiled. The gem's behavior does not change.
- Needs Ruby 3.4 or later. Ruby 3.2 has reached the end of its life, and 3.3 does in March 2027.

## 0.1.4 (2026-12-31)

- The gem's files have no `# frozen_string_literal: true`: run Ruby with `--enable-frozen-string-literal` to freeze string literals, as Spinel does.

## 0.1.3 (2026-12-30)

- Keep `SpinMemo::Cache#bytesize`, `SpinMemo::Cache#size`, and `SpinMemo::Slots` size
  checks inferred as `Integer` in Spinel native builds without `--rbs`, even when other
  classes define an untyped `#to_i` or `#length`.

## 0.1.2 (2026-12-28)

- The code is formatted with [spin-lint](https://github.com/rubyspins/spin-lint). The gem's behavior does not change.

## 0.1.1 (2026-12-25)

- Checked with [Spinel 2026.12.22.1](https://github.com/matz/spinel/releases/tag/2026.12.22.1), the official
  release, instead of our fork. The gem's behavior does not change.

## 0.1.0 (2026-12-21)

First version, extracted from the caches in the Ruby Spins Campfire port.

- `SpinMemo::Cache`: bounded by entries and bytes, oldest out first, emptied when its
  version moves or after a fork, with `read(key, version)` for blockless lookups that
  can share one version check.
- `SpinMemo::Slots`: one value per `id % count`, with snapshot batches.
- `SpinMemo::PerSecond`: a value recomputed at most once per second per thread.
- RBS signatures in `sig/spin_memo.rbs`, shipped in the gem.

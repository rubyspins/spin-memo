# SpinMemo

Small, bounded caches kept in the process's memory. The same code runs on CRuby and
compiles to a native binary with [Spinel](https://github.com/matz/spinel). No
dependencies. Every cache is safe to share between threads.

```ruby
# Gemfile: gem "spin-memo"
require "spin_memo"
```

## Cache

Values by key, at most `entries` of them and `bytes` of their `bytesize`. The oldest
goes first.

```ruby
AVATARS = SpinMemo::Cache.new(entries: 64, bytes: 4 * 1024 * 1024) { DATA.version }

avatar = AVATARS.fetch(token) { render_avatar(token) }
```

- A value must respond to `bytesize`. A Struct can define it.
- A nil value, or one larger than `bytes`, is returned but not kept.
- The optional block gives a version, such as an Integer that changes with the data. It
  is asked before the lookup and again before keeping a value. When it moves, the cache
  empties, and a value computed while it moved is not kept.
- A forked child starts empty.
- Two threads that miss the same key may both run the block. The first value kept wins.
- `read(key, version = ...)`, `delete(key)`, `clear`, `size` and `bytesize`. Pass a
  freshly read `version` to `read` to share one check across caches.

Keys are not counted in `bytes`. Keep them small.

## Slots

A fixed number of slots, one value each, chosen by `id % count`. A value stays until
another id lands in its slot. With a key too, a hit also needs the kept key to be `==`.

```ruby
TOKENS = SpinMemo::Slots.new(1024, bytes: 256)
TOKENS.fetch(user.id) { sign(user.id) }

FRAGMENTS = SpinMemo::Slots.new(256, bytes: 8 * 1024)
FRAGMENTS.batch do |batch|
  messages.map { |m| batch.fetch(m.id, [m.updated_at, m.body]) { render(m) } }.join
end
```

`batch` takes one snapshot, so reads in it take no lock. What it computed is written
under the lock once, when the block returns. Ids must be 0 or more. A nil value, or one
larger than `bytes`, is not kept.

## PerSecond

A value recomputed at most once per wall-clock second in each thread, with no lock.

```ruby
HOUR_AGO = SpinMemo::PerSecond.new { |now| Time.at(now - 3600).utc.strftime("%F %T.%6N") }
HOUR_AGO.value
```

## Development

`./bin/verify` runs the test on CRuby and Spinel, with and without the signatures in
`sig/`, and checks the gem installs and loads both ways. See
[CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT

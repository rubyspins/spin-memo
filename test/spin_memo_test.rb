# frozen_string_literal: true

require "spin_memo"

puts "version=#{SpinMemo::VERSION}"
puts "init_count=#{SpinMemo.init_count}"

# Cache: fetch keeps, a hit skips the block.
cache = SpinMemo::Cache.new(entries: 3, bytes: 10)
puts "cache_empty=#{cache.size} bytes=#{cache.bytesize}"
calls = [0]
puts "cache_miss=#{cache.fetch("a") do
  calls[0] += 1
  "one"
end}"
puts "cache_hit=#{cache.fetch("a") do
  calls[0] += 1
  "two"
end}"
puts "cache_calls=#{calls[0]}"
puts "cache_size=#{cache.size} bytes=#{cache.bytesize}"

# Oldest dropped first, by count and by bytes.
cache.fetch("b") { "bb" }
cache.fetch("c") { "cc" }
cache.fetch("d") { "dd" }
puts "evict_count=#{cache.fetch("a") { "new" }} size=#{cache.size} bytes=#{cache.bytesize}"
cache.fetch("e") { "eeeeeeee" }
puts "evict_bytes=#{cache.fetch("c") { "C" }} size=#{cache.size} bytes=#{cache.bytesize}"

# Too large or nil: returned, not kept.
puts "too_large=#{cache.fetch("big") { "x" * 11 }} kept=#{cache.fetch("big") { "small" }}"
nothing = cache.fetch("nil") { nil }
puts "nil_value=#{nothing.nil?} size=#{cache.size}"

puts "delete=#{cache.delete("big")} again=#{cache.delete("big")} bytes=#{cache.bytesize}"
puts "clear_size=#{cache.clear.size} bytes=#{cache.bytesize}"

# Any value with bytesize, any key with hash and eql?.
Avatar = Struct.new(:content_type, :body) do
  def bytesize = body.bytesize
end
avatars = SpinMemo::Cache.new(entries: 2, bytes: 100)
avatars.fetch(["user", 1]) { Avatar.new("image/svg+xml", "<svg/>") }
puts "struct_hit=#{avatars.fetch(["user", 1]) { Avatar.new("image/png", "") }.content_type} size=#{avatars.size} bytes=#{avatars.bytesize}"
avatars.delete(["user", 1])
puts "struct_deleted_size=#{avatars.size} bytes=#{avatars.bytesize}"

# A moving version empties the cache, and a value computed while it moved isn't kept.
version = [1]
versioned = SpinMemo::Cache.new(entries: 4, bytes: 100) { version[0] }
versioned.fetch("k") { "v1" }
puts "version_hit=#{versioned.fetch("k") { "v1b" }}"
puts "version_read=#{versioned.read("k")} shared=#{versioned.read("k", 1)} miss=#{versioned.read("missing").nil?}"
version[0] = 2
puts "version_read_moved=#{versioned.read("k", 2).nil?} size=#{versioned.size}"
puts "version_moved=#{versioned.fetch("k") { "v2" }}"
puts "version_race=#{versioned.fetch("r") do
  version[0] = 3
  "raced"
end} kept=#{versioned.fetch("r") { "fresh" }}"
puts "version_size=#{versioned.size}"

# Threads share one cache.
shared = SpinMemo::Cache.new(entries: 100, bytes: 1000)
threads = []
4.times do |t|
  threads << Thread.new do
    10.times { |i| shared.fetch("k#{i}") { "v#{i}" } }
    t
  end
end
threads.each(&:join)
puts "threads_size=#{shared.size} bytes=#{shared.bytesize}"

# A forked child starts empty.
forked = SpinMemo::Cache.new(entries: 4, bytes: 100)
forked.fetch("k") { "parent" }
reader, writer = IO.pipe
pid = fork do
  reader.close
  writer.write(forked.fetch("k") { "child" })
  writer.close
end
writer.close
Process.wait(pid)
puts "fork_child=#{reader.read} parent=#{forked.fetch("k") { "again" }}"
reader.close

begin
  SpinMemo::Cache.new(entries: 0, bytes: 1)
  puts "entries_error=missed"
rescue ArgumentError => e
  puts "entries_error=#{e.message}"
end

# Slots: one value per id % count, a key that must match, a nil or large value not kept.
slots = SpinMemo::Slots.new(4, bytes: 8)
puts "slot_miss=#{slots.fetch(1) { "one" }} hit=#{slots.fetch(1) { "uno" }}"
puts "slot_key=#{slots.fetch(2, ["v1"]) { "two" }} same=#{slots.fetch(2, ["v1"]) { "x" }} changed=#{slots.fetch(2, ["v2"]) { "deux" }}"
puts "slot_collide=#{slots.fetch(5) { "five" }} evicted=#{slots.fetch(1) { "one again" }}"
puts "slot_large=#{slots.fetch(3) { "x" * 9 }} kept=#{slots.fetch(3) { "three" }}"
puts "slot_nil=#{slots.fetch(0) { nil }.nil?} kept=#{slots.fetch(0) { "zero" }}"
puts "slot_struct=#{slots.fetch(3, "avatar") { Avatar.new("image/svg+xml", "<svg/>") }.content_type} hit=#{slots.fetch(3, "avatar") { Avatar.new("image/png", "") }.content_type}"

# A batch reads one snapshot and writes when it ends.
outside = ""
inside = slots.batch do |b|
  first = b.fetch(6) { "six" }
  again = b.fetch(6) { "six?" }
  outside = slots.fetch(6) { "not yet" }
  "#{first},#{again},#{b.fetch(0) { "zero?" }}"
end
puts "batch=#{inside} outside=#{outside} after=#{slots.fetch(6) { "late" }}"

tokens = SpinMemo::Slots.new(1024, bytes: 64)
ids = [3, 1027, 3, 2051]
puts "tokens=#{ids.map { |id| tokens.fetch(id) { "t#{id}" } }.join(",")}"
puts "clear=#{slots.clear.fetch(0) { "fresh" }}"

begin
  slots.fetch(-1) { "neg" }
  puts "negative_error=missed"
rescue ArgumentError => e
  puts "negative_error=#{e.message}"
end

# PerSecond: once per second per thread. Calls may straddle a second, so count seconds.
seconds = []
per_second = SpinMemo::PerSecond.new do |now|
  seconds << now
  "at #{now}"
end
values = []
3.times { values << per_second.value }
puts "per_second_calls_match_seconds=#{seconds.length == values.uniq.length}"
puts "per_second_value=#{values.last == "at #{seconds.last}"}"
before = seconds.length
Thread.new { per_second.value }.join
puts "per_second_other_thread=#{seconds.length == before + 1}"
other_calls = [0]
other = SpinMemo::PerSecond.new do |now|
  other_calls[0] += 1
  now
end
other.value
puts "per_second_separate=#{other_calls[0] == 1}"

begin
  SpinMemo::PerSecond.new
  puts "per_second_error=missed"
rescue ArgumentError => e
  puts "per_second_error=#{e.message}"
end

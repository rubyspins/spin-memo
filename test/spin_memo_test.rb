# frozen_string_literal: true

require "spin_memo"

puts "version=#{SpinMemo::VERSION}"
puts "init_count=#{SpinMemo.init_count}"

# Cache: fetch keeps, a hit skips the block.
cache = SpinMemo::Cache.new(entries: 3, bytes: 10)
calls = [0]
puts "cache_miss=#{cache.fetch("a") { calls[0] += 1; "one" }}"
puts "cache_hit=#{cache.fetch("a") { calls[0] += 1; "two" }}"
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
puts "struct_hit=#{avatars.fetch(["user", 1]) { Avatar.new("image/png", "") }.content_type}"

# A moving version empties the cache, and a value computed while it moved isn't kept.
version = [1]
versioned = SpinMemo::Cache.new(entries: 4, bytes: 100) { version[0] }
versioned.fetch("k") { "v1" }
puts "version_hit=#{versioned.fetch("k") { "v1b" }}"
version[0] = 2
puts "version_moved=#{versioned.fetch("k") { "v2" }}"
puts "version_race=#{versioned.fetch("r") { version[0] = 3; "raced" }} kept=#{versioned.fetch("r") { "fresh" }}"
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

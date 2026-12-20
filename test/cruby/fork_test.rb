# frozen_string_literal: true

# CRuby only: the pinned Spinel release can't compile fork. CI runs it next to bin/verify.
require "spin_memo"

cache = SpinMemo::Cache.new(entries: 4, bytes: 100)
cache.fetch("k") { "parent" }
reader, writer = IO.pipe
pid = fork do
  reader.close
  writer.write(cache.fetch("k") { "child" })
  writer.close
end
writer.close
Process.wait(pid)
child = reader.read
reader.close
parent = cache.fetch("k") { "again" }
raise "forked child saw #{child.inspect}" unless child == "child"
raise "parent lost its value: #{parent.inspect}" unless parent == "parent"
puts "fork ok"

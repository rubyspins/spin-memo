# frozen_string_literal: true

require "spin_memo"

puts "version=#{SpinMemo::VERSION}"
puts "init_count=#{SpinMemo.init_count}"
puts "ascii=#{SpinMemo.label("ruby")}"
puts "trimmed=#{SpinMemo.label("  spinel  ")}"
puts "unicode=#{SpinMemo.label("ルビー ruby")}"
puts "tags=#{SpinMemo.join_tags(["ruby", "", "  ", "ルビー", nil, "native"])}"
puts "empty_tags=#{SpinMemo.join_tags([])}"

begin
  SpinMemo.label("   ")
  puts "blank_error=missed"
rescue ArgumentError => e
  puts "blank_error=#{e.message}"
end

begin
  SpinMemo.label(nil)
  puts "nil_error=missed"
rescue ArgumentError => e
  puts "nil_error=#{e.message}"
end

# frozen_string_literal: true

module SpinMemo
  VERSION = "0.1.1"

  @init_count = (@init_count || 0) + 1

  def self.init_count
    @init_count
  end
end

require_relative "spin_memo/cache"
require_relative "spin_memo/per_second"
require_relative "spin_memo/slots"

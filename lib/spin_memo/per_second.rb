# frozen_string_literal: true

module SpinMemo
  # A value recomputed at most once per wall-clock second in each thread, with no lock:
  #
  #   HOUR_AGO = SpinMemo::PerSecond.new { |now| Time.at(now - 3600).utc.strftime("%F %T") }
  #   HOUR_AGO.value
  #
  # The block gets the current second (Time.now.to_i).
  class PerSecond
    Held = Struct.new(:second, :value)

    def initialize(&block)
      raise ArgumentError, "PerSecond needs a block" if block.nil?

      @block = block
      @slot = :"spin_memo_per_second_#{object_id}"
    end

    def value
      now = Time.now.to_i
      held = Thread.current[@slot]
      return held.value if held && held.second == now

      fresh = @block.call(now)
      Thread.current[@slot] = Held.new(now, fresh)
      fresh
    end
  end
end

# frozen_string_literal: true

module SpinMemo
  # A fixed number of slots, one value each, chosen by an Integer id of 0 or more
  # (id % count). A value is kept until another id lands in its slot. Fetch with a key
  # too when the value depends on more than the id: it hits only while the key is == to
  # the one kept.
  #
  # #batch reads from one snapshot without taking the lock again, and writes what it
  # computed under the lock once, when the block returns.
  class Slots
    Slot = Struct.new(:id, :key, :value)
    EMPTY = Slot.new(-1, nil, nil).freeze

    # A snapshot of the slots, and the writes to make when the batch ends.
    class Batch
      def initialize(slots, count, bytes)
        @slots = slots
        @count = count
        @bytes = bytes
        @writes = [EMPTY].drop(1)
      end

      # The value kept for id and key in the snapshot, or the block's value, kept when
      # the batch ends if it is not nil and fits.
      def fetch(id, key = nil)
        raise ArgumentError, "id must not be negative" if id < 0

        index = id % @count
        slot = @slots[index]
        return slot.value if slot.id == id && slot.key == key

        value = yield
        unless value.nil? || Integer(value.bytesize) > @bytes
          saved = Slot.new(id, key, value)
          @slots[index] = saved
          @writes << saved
        end
        value
      end

      attr_reader :writes # :nodoc:
    end

    def initialize(count, bytes:)
      raise ArgumentError, "count must be a positive Integer" unless count.is_a?(Integer) && count > 0
      raise ArgumentError, "bytes must be a positive Integer" unless bytes.is_a?(Integer) && bytes > 0

      @count = Integer(count)
      @bytes = Integer(bytes)
      @lock = Mutex.new
      @slots = Array.new(@count, EMPTY)
    end

    # The value kept for id and key, or the block's value, kept when not nil and it fits.
    def fetch(id, key = nil)
      raise ArgumentError, "id must not be negative" if id < 0

      index = id % @count
      slot = @lock.synchronize { @slots[index] }
      return slot.value if slot.id == id && slot.key == key

      value = yield
      unless value.nil? || Integer(value.bytesize) > @bytes
        saved = Slot.new(id, key, value)
        @lock.synchronize { @slots[index] = saved }
      end
      value
    end

    # Yields a Batch and returns the block's value. Its writes are made when it returns.
    def batch
      current = Batch.new(@lock.synchronize { @slots.dup }, @count || 0, @bytes || 0)
      result = yield current
      writes = current.writes
      unless writes.empty?
        @lock.synchronize do
          writes.each { |slot| @slots[slot.id % @count] = slot }
        end
      end
      result
    end

    def clear
      @lock.synchronize { @slots = Array.new(@count, EMPTY) }
      self
    end
  end
end

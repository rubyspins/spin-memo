# frozen_string_literal: true

module SpinMemo
  # Values by key, at most `entries` of them and `bytes` of their bytesize, oldest
  # dropped first. A value is computed outside the lock, so two threads that miss the
  # same key may both compute it; the first one kept wins.
  #
  # Given a block, the cache asks it for a version before each lookup and again before
  # keeping a value. When the version moves, the cache empties, and a value computed
  # while it moved is returned but not kept. A forked child starts empty.
  class Cache
    Entry = Struct.new(:value, :bytes)

    def initialize(entries:, bytes:, &version)
      raise ArgumentError, "entries must be a positive Integer" unless entries.is_a?(Integer) && entries > 0
      raise ArgumentError, "bytes must be a positive Integer" unless bytes.is_a?(Integer) && bytes > 0

      @max_entries = Integer(entries)
      @max_bytes = Integer(bytes)
      @version = version
      @lock = Mutex.new
      @entries = {}
      @bytes = 0
      @pid = Process.pid
      @seen = 0
    end

    # The value kept for key, or nil without running a block. Pass version to reuse
    # one version check across caches that share a source.
    def read(key, version = nil)
      at = version.nil? ? current_version : version
      @lock.lock
      begin
        settle(at)
        held = @entries[key]
      ensure
        @lock.unlock
      end
      held&.value
    end

    # The value kept for key, or the block's value, kept when it is not nil and fits.
    def fetch(key)
      before = current_version
      held = @lock.synchronize do
        settle(before)
        @entries[key]
      end
      return held.value if held

      value = yield
      return value if value.nil?

      size = Integer(value.bytesize)
      return value if size > @max_bytes

      after = current_version
      @lock.synchronize do
        settle(after)
        keep(key, value, size) if before == after && !@entries.key?(key)
      end
      value
    end

    # Drops key. Returns whether it was kept.
    def delete(key)
      @lock.synchronize do
        held = @entries.delete(key)
        @bytes -= Integer(held.bytes) if held
        !held.nil?
      end
    end

    def clear
      @lock.synchronize { reset }
      self
    end

    # How many values are kept.
    def size
      @lock.lock
      begin
        Integer(@entries.length)
      ensure
        @lock.unlock
      end
    end

    # The bytesize of the values kept.
    def bytesize
      @lock.lock
      begin
        @bytes || 0
      ensure
        @lock.unlock
      end
    end

    private

    def current_version
      block = @version
      block.nil? ? 0 : block.call
    end

    def settle(version)
      return if version == @seen && @pid == Process.pid

      reset
      @seen = version
      @pid = Process.pid
    end

    def reset
      @entries = {}
      @bytes = 0
    end

    def keep(key, value, size)
      while !@entries.empty? && (@entries.length >= @max_entries || @bytes + size > @max_bytes)
        _, dropped = @entries.shift
        @bytes -= Integer(dropped.bytes)
      end
      @entries[key] = Entry.new(value, size)
      @bytes += size
    end
  end
end

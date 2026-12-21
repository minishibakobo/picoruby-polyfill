require "nio/monitor"
require "nio/selector"
require "nio/bytebuffer"

module NIO
  class Selector
    alias_method :__select_engine, :select

    def select(timeout = nil, &block)
      result = __select_engine(timeout, &block)
      result == 0 || result == [] ? nil : result
    end
  end

  class ByteBuffer
    alias_method :size, :capacity
    undef_method :put
  end
end

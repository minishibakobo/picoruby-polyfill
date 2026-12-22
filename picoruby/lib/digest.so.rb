require "mbedtls"

module Digest
  def hexencode(str)
    raise TypeError, "no implicit conversion of #{str.class} into String" unless str.is_a?(String)
    str.unpack("H*")[0]
  end
  module_function :hexencode

  module Instance
    def update(str)
      raise RuntimeError, "#{self.class} does not implement update()"
    end

    alias_method :<<, :update

    def reset
      raise RuntimeError, "#{self.class} does not implement reset()"
    end

    def new = clone.reset

    def digest(str = nil)
      if str
        reset
        update(str)
        value = finish
        reset
        value
      else
        clone.__send__(:finish)
      end
    end

    def digest!
      value = finish
      reset
      value
    end

    def hexdigest(str = nil) = Digest.hexencode(digest(str))

    def hexdigest! = Digest.hexencode(digest!)

    def to_s = hexdigest

    def inspect = "#<#{self.class}: #{hexdigest}>"

    def ==(other)
      if other.is_a?(Digest::Instance)
        digest == other.digest
      else
        return false unless other.respond_to?(:to_str)
        hexdigest == other.to_str
      end
    end

    def digest_length = digest.bytesize

    def length = digest_length

    def size = digest_length

    def block_length
      raise RuntimeError, "#{self.class} does not implement block_length()"
    end

    private

    def finish
      raise RuntimeError, "#{self.class} does not implement finish()"
    end
  end

  class Class
    include Instance

    def self.digest(str, *args) = new(*args).digest(str)

    def self.hexdigest(str, *args) = Digest.hexencode(digest(str, *args))

    private

    def initialize
    end
  end

  class Base < Class
    def initialize
      raise NotImplementedError, "Digest::Base is an abstract class" if instance_of?(Base)
      @buffer = +""
    end

    def update(str)
      raise TypeError, "no implicit conversion of #{str.class} into String" unless str.is_a?(String)
      @buffer << str
      self
    end

    def <<(str) = update(str)

    def reset
      @buffer = +""
      self
    end

    private

    def finish
      digest = MbedTLS::Digest.new(algorithm)
      digest.update(@buffer)
      digest.finish.force_encoding(Encoding::BINARY)
    end

    def initialize_copy(other)
      @buffer = other.instance_variable_get(:@buffer).dup
    end
  end
end

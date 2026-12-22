class PicorubyPolyfillMersenneTwister
  SIZE = 624
  SHIFT = 397
  WORD = 0xffffffff

  def initialize(seed)
    words = seed.abs.digits(1 << 32)
    if words.size == 1
      seed_word(words.first)
    else
      words.pop if words.last == 1
      seed_words(words)
    end
    @index = SIZE
  end

  def word
    twist if @index == SIZE
    y = @state[@index]
    @index += 1
    y ^= y >> 11
    y ^= (y << 7) & 0x9d2c5680
    y ^= (y << 15) & 0xefc60000
    y ^ (y >> 18)
  end

  def upto(limit)
    return 0 if limit == 0
    mask = (1 << limit.bit_length) - 1
    top = (limit.bit_length - 1) / 32 * 32
    loop do
      value = 0
      top.step(0, -32) do |shift|
        value = (value | word << shift) & mask
        break if value > limit
      end
      return value if value <= limit
    end
  end

  def real = ((word >> 5) * 67108864 + (word >> 6)) * (1.0 / 9007199254740992.0)

  def real_inclusive
    value = (word << 32) | word
    Math.ldexp(((value * ((1 << 53) | 1)) >> 64).to_f, -53)
  end

  def bytes(length)
    result = Array.new(length.ceildiv(4)) { word }.pack("V*")
    result.byteslice(0, length)
  end

  private

  def seed_word(seed)
    previous = seed
    @state = Array.new(SIZE) do |i|
      previous = (1812433253 * (previous ^ (previous >> 30)) + i) & WORD unless i == 0
      previous
    end
  end

  def seed_words(words)
    state = seed_word(19650218)
    i = 1
    [SIZE, words.size].max.times do |round|
      j = round % words.size
      previous = state[i - 1]
      state[i] = ((state[i] ^ ((previous ^ (previous >> 30)) * 1664525)) + words[j] + j) & WORD
      i = following(state, i)
    end
    (SIZE - 1).times do
      previous = state[i - 1]
      state[i] = ((state[i] ^ ((previous ^ (previous >> 30)) * 1566083941)) - i) & WORD
      i = following(state, i)
    end
    state[0] = 0x80000000
  end

  def following(state, index)
    return index + 1 if index < SIZE - 1
    state[0] = state[SIZE - 1]
    1
  end

  def twist
    state = @state
    i = 0
    while i < SIZE
      y = (state[i] & 0x80000000) | (state[i + 1 == SIZE ? 0 : i + 1] & 0x7fffffff)
      state[i] = state[(i + SHIFT) % SIZE] ^ (y >> 1) ^ ((y & 1) * 0x9908b0df)
      i += 1
    end
    @index = 0
  end
end

module PicorubyPolyfillRandom
  def self.rand(twister, limit = (absent = true))
    return twister.real if absent
    (number(twister, limit) unless limit.nil?) || raise(ArgumentError, "invalid argument - #{limit}")
  end

  def self.number(twister, limit)
    case limit
    when Float then twister.real * float(limit)
    when Range then range(twister, limit)
    else
      limit = PicorubyPolyfillConvert.integer(limit)
      twister.upto(limit - 1) if limit > 0
    end
  end

  def self.float(value)
    raise Errno::EDOM unless value.finite?
    value
  end

  def self.range(twister, range)
    first = range.begin
    last = range.end
    raise Errno::EDOM if first.nil? || last.nil?
    return integer_range(twister, first, last, range.exclude_end?) unless Float === first || Float === last
    span = float(last.to_f) - float(first.to_f)
    return if span < 0 || (span == 0 && range.exclude_end?)
    first + (range.exclude_end? ? twister.real : twister.real_inclusive) * span
  end

  def self.integer_range(twister, first, last, exclusive)
    span = last - first - (exclusive ? 1 : 0)
    first + twister.upto(span) unless span < 0
  end

  def self.index(random, size)
    return Random.__default.upto(size - 1) if random.nil? || random.equal?(Random)
    return random.__twister.upto(size - 1) if Random === random
    value = PicorubyPolyfillConvert.long(random.rand(size))
    raise RangeError, "random number too small #{value}" if value < 0
    raise RangeError, "random number too big #{value}" if value >= size
    value
  end
end

class Random
  class << self
    def __default = @default ||= PicorubyPolyfillMersenneTwister.new(seed)
    def seed = @seed ||= new_seed
    def new_seed = urandom(16).unpack("V4").each_with_index.sum { |word, i| word << (32 * i) }
    def bytes(length) = __default.bytes(PicorubyPolyfillConvert.long(length))
    def rand(*limit) = PicorubyPolyfillRandom.rand(__default, *limit)

    def srand(value = new_seed)
      previous = seed
      @seed = PicorubyPolyfillConvert.integer(value)
      @default = nil
      previous
    end
  end

  attr_reader :seed

  def initialize(seed = Random.new_seed)
    @seed = PicorubyPolyfillConvert.integer(seed)
  end

  def __twister = @twister ||= PicorubyPolyfillMersenneTwister.new(@seed)
  def bytes(length) = __twister.bytes(PicorubyPolyfillConvert.long(length))
  def rand(*limit) = PicorubyPolyfillRandom.rand(__twister, *limit)
end

module Kernel
  def rand(limit = nil)
    return Random.__default.real if limit.nil?
    return PicorubyPolyfillRandom.range(Random.__default, limit) if Range === limit
    limit = PicorubyPolyfillConvert.integer(limit).abs
    limit == 0 ? Random.__default.real : Random.__default.upto(limit - 1)
  end

  def srand(...) = Random.srand(...)

  module_function :rand, :srand
end

class Array
  def shuffle(random: Random) = dup.to_a.shuffle!(random:)

  def shuffle!(random: Random)
    raise FrozenError, "can't modify frozen #{self.class}: #{inspect}" if frozen?
    size.downto(1) do |remaining|
      i = PicorubyPolyfillRandom.index(random, remaining)
      self[i], self[remaining - 1] = self[remaining - 1], self[i]
    end
    self
  end

  def sample(count = (single = true; 1), random: Random)
    return size < 2 ? first : self[PicorubyPolyfillRandom.index(random, size)] if single
    count = PicorubyPolyfillConvert.long(count)
    raise ArgumentError, "negative sample number" if count < 0
    rest = to_a.dup
    count = size if count > size
    if count <= 10
      Array.new(count) { PicorubyPolyfillRandom.index(random, size - it) }.map { rest.delete_at(it) }
    else
      Array.new(count) do |i|
        j = PicorubyPolyfillRandom.index(random, size - i) + i
        rest[i], rest[j] = rest[j], rest[i]
        rest[i]
      end
    end
  end
end

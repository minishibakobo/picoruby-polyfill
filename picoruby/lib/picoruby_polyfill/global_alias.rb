module PicorubyPolyfillGlobalAlias
  OPTIONS = ([0] * 4 + [1, 0, 0, 0] + [0] * 16).pack("C*")
  ALIASES = { "$>" => "$stdout" }

  def self.varuint(bytes, position)
    value = 0
    shift = 0
    loop do
      byte = bytes.getbyte(position)
      position += 1
      value |= (byte & 0x7f) << shift
      return [value, position] if byte < 0x80
      shift += 7
    end
  end

  def self.tokens(source)
    bytes = PrismNative.lex(source, OPTIONS)
    tokens = []
    position = 0
    loop do
      type, position = varuint(bytes, position)
      return tokens if type == 0
      start, position = varuint(bytes, position)
      length, position = varuint(bytes, position)
      _, position = varuint(bytes, position)
      tokens << [type, start, length]
    end
  end

  KEYWORD, VARIABLE, BACK_REFERENCE = tokens("alias $a $&").map(&:first)
  SYMBOL_BEGIN = tokens(":$a").first.first

  def self.rewrite(source)
    Kernel.require("English") if source.include?("English") && source.match?(/^\s*require[ (]+["']English["']/)
    return source unless source.include?("alias $") || ALIASES.each_key.any? { |name| source.include?(name) }
    list = tokens(source)
    edits = []
    list.each_cons(3) do |keyword, new, old|
      next unless keyword[0] == KEYWORD && new[0] == VARIABLE && (old[0] == VARIABLE || old[0] == BACK_REFERENCE)
      target = source.byteslice(old[1], old[2])
      ALIASES[source.byteslice(new[1], new[2])] = ALIASES.fetch(target, target)
      edits << [keyword[1], old[1] + old[2], "nil"]
    end
    previous = nil
    list.each do |type, start, length|
      if type == VARIABLE && previous != SYMBOL_BEGIN && (target = ALIASES[source.byteslice(start, length)])
        edits << [start, start + length, target] unless edits.any? { |from, to, _| from <= start && start < to }
      end
      previous = type
    end
    apply(source, edits)
  end

  def self.apply(source, edits)
    result = "".b
    position = 0
    edits.sort_by(&:first).each do |from, to, text|
      result << source.byteslice(position, from - position).b << text
      position = to
    end
    result << source.byteslice(position, source.bytesize - position).b
    result.force_encoding(source.encoding)
  end

  def compile(source, **options)
    super(PicorubyPolyfillGlobalAlias.rewrite(source), **options)
  end
end

Sandbox.prepend(PicorubyPolyfillGlobalAlias)

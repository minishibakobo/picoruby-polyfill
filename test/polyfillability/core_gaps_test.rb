require_relative "check"

Convertible = Struct.new(:array) do
  def to_ary = array
end

Options = Struct.new(:hash_value) do
  def to_hash = hash_value
end

def keywords(**options) = options

def scan_names(names) = names.grep(/(\w+)=(\w+)/) { [$1, $~[2], $'] }

check("Hash double splat of nil", [{}, {a: 1}, {b: 2}]) { none = nil; [keywords(**none), {a: 1, **none}, keywords(b: 2, **none)] }
check("Hash double splat of to_hash", {a: 1, b: 2}) { keywords(a: 1, **Options.new({b: 2})) }
check_raises("Hash double splat of an Integer", TypeError) { one = 1; keywords(**one) }
check_raises("Hash#merge of nil", TypeError) { {}.merge(nil) }
check("Array#+ with to_ary", [1, 2]) { [1] + Convertible.new([2]) }
check_raises("Array#+ of nil", TypeError) { [1] + nil }
check("Array#- with to_ary", [1]) { [1, 2] - Convertible.new([2]) }
check("Array#grep sets the match of its block", [["k", "v", ";"]]) { scan_names(["k=v;", "z"]) }
check("Array#grep without a block", [["ab"], [1, 2]]) { [%w[ab cd].grep(/a/), [1, "a", 2].grep(Integer)] }
check("Array#grep with a block and a class", [2, 3]) { [1, "a", 2].grep(Integer) { it + 1 } }
check("Array#grep of arrays", [[[1, 2]], [3]]) { [[[1, 2]].grep(Array), [[1, 2]].grep(Array) { |a, b| a + b }] }

WIDE_TEXT = "aé😀"
WIDE_BYTES = {
  "UTF-16LE" => [97, 0, 233, 0, 61, 216, 0, 222],
  "UTF-16BE" => [0, 97, 0, 233, 216, 61, 222, 0],
  "UTF-32LE" => [97, 0, 0, 0, 233, 0, 0, 0, 0, 246, 1, 0],
  "UTF-32BE" => [0, 0, 0, 97, 0, 0, 0, 233, 0, 1, 246, 0]
}
WIDE_BYTES.each do |name, bytes|
  check("String#encode to #{name}", bytes) { WIDE_TEXT.encode(name).bytes }
  check("String#encode from #{name}", [WIDE_TEXT, Encoding::UTF_8]) { bytes.pack("C*").encode("UTF-8", name).then { [it, it.encoding] } }
end
check("String#encode to UTF-16 and UTF-32 with a byte order mark", [[254, 255, 0, 97], [0, 0, 254, 255, 0, 0, 0, 97]]) { ["a".encode("UTF-16").bytes, "a".encode("UTF-32").bytes] }
check_raises("String#encode from UTF-16LE with a lone surrogate", Encoding::InvalidByteSequenceError) { "\x00\xD8".b.encode("UTF-8", "UTF-16LE") }
check("String#encode from UTF-16LE with invalid: :replace", "\uFFFD") { "\x00\xD8".b.encode("UTF-8", "UTF-16LE", invalid: :replace) }
check_raises("String#encode of invalid bytes to UTF-16LE", Encoding::InvalidByteSequenceError) { "\xFF".encode("UTF-16LE") }

check_finish

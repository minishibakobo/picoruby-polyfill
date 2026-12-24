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

class Listed
  def initialize(*items) = @items = items

  def to_ary = @items
end

class Absent
  def nil? = true
end

def absent_in_if(object)
  if object.nil?
    :absent
  else
    :present
  end
end

listed = Listed.new(1, 2)
check("Array#| with to_ary", [0, 1, 2]) { [0] | listed }
check("Array#& with to_ary", [1]) { [1, 5] & listed }
check("Array#union with to_ary", [0, 1, 2]) { [0].union(listed) }
check("Array#difference with to_ary", [3]) { [1, 3].difference(listed) }
check("Array#intersection with to_ary", [1]) { [1, 3].intersection(listed) }
check("Array#concat with to_ary", [0, 1, 2, 3]) { [0].concat(listed, [3]) }
check_raises("Array#concat of an Integer", TypeError) { [0].concat(1) }
check("Array#replace with to_ary", [1, 2]) { [0].replace(listed) }
check("Array#flatten with to_ary", [[0, 1, 2], [0, 1, 2], [[0], 5]]) { [[[0], listed].flatten, [[[0]], [listed]].flatten(2), [[0], 5].flatten(0)] }
check("Array#flatten! with to_ary", [[0, 1, 2], nil]) { [[[0], listed].flatten!, [1].flatten!] }
check_raises("Array#flatten of a recursive Array", ArgumentError) { [1].tap { it << it }.flatten }
check("Enumerable#flat_map with to_ary", [1, 2, 1, 2]) { [[1].flat_map { listed }, (1..1).flat_map { listed }].flatten(1) }
check("Enumerable#flat_map without a block", [[5, 0]]) { [[5]].flat_map.with_index { |item, i| [item + [i]] } }
check("Object#nil? defined by a class, in if", [:absent, :present, :absent, 2, 1]) { [absent_in_if(Absent.new), absent_in_if(1), absent_in_if(nil), (Absent.new.nil? ? 2 : 3), (1 unless 5.nil?)] }

check_finish

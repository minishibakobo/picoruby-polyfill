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

check_finish

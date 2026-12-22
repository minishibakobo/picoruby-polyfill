require_relative "check"

SEEDS = [0, 1, 42, 2**31, 2**32 - 1, 2**32, 2**32 + 5, 2**33 + 7, 2**64, 2**64 + 2**33, -42, 3 * 2**32 + 1, 5.9]
SEEDS.each do |seed|
  observe("Random#rand of #{seed}") { random = Random.new(seed); [random.seed, random.rand, random.rand(100), random.rand(2.5), random.rand(3..9), random.rand(3...9), random.rand(1.0..2.0), random.rand(1.0...2.0), random.rand(2**40), random.rand(2**32), random.rand(2**70), random.bytes(7), random.rand] }
end
observe("Random#rand of a thousand numbers") { random = Random.new(7); Array.new(1000) { random.rand(1000) }.each_slice(100).map(&:sum) }
[0, -5, 5..1, 0.0...0.0].each { |limit| observe("Random#rand(#{limit})") { Random.new(1).rand(limit) } }
observe("Random#rand(nil)") { Random.new(1).rand(nil) }
observe("Random#bytes") { [Random.new(3).bytes(0), Random.new(3).bytes(4), Random.new(3).bytes(10), Random.new(3).bytes(4).encoding.name] }
observe("Random.srand") { [Random.srand(5).class, Random.srand(6), Random.seed, Random.rand, Random.rand(10), Random.rand(1..6), Random.bytes(3)] }
observe("Kernel#srand") { [srand(9).class, srand(10), rand, rand(100), rand(-100), rand(1..3), rand(0), rand(nil), rand(1.9), rand(3..1)] }
observe("Random.new_seed") { [Random.new_seed.class, Random.new_seed == Random.new_seed, Random.new.rand == Random.new.rand] }
observe("Array#shuffle") { [[1, 2, 3, 4, 5].shuffle(random: Random.new(42)), (1..40).to_a.shuffle(random: Random.new(42)), [].shuffle, [1].shuffle] }
observe("Array#shuffle! by the seed of Kernel#srand") { srand(1); list = (1..10).to_a; [list.shuffle!.equal?(list), list, list.shuffle] }
[nil, 0, 1, 2, 3, 4, 7, 10, 11, 30, 50].each do |count|
  observe("Array#sample #{count.inspect}") { [5, 30, 3000].map { |size| (0...size).to_a.sample(*count, random: Random.new(42)) } }
end
observe("Array#sample of an empty Array") { [[].sample, [].sample(3), [9].sample] }
observe("Array#sample of a negative number") { [1].sample(-1) }
random = Object.new
def random.rand(limit) = limit - 1
observe("Array#shuffle with another object") { [[1, 2, 3].shuffle(random:), [1, 2, 3].sample(random:), [1, 2, 3].sample(2, random:)] }
def random.rand(limit) = limit
observe("Array#sample with an object out of range") { [1, 2, 3].sample(random:) }

check_finish

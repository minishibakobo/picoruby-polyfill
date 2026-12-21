Object.__send__(:remove_const, :Set) if Object.const_defined?(:Set)

class Set
  include Enumerable

  @inspect_ids = []

  def self.[](*ary)
    new(ary)
  end

  def initialize(enum = nil, &block)
    @hash = {}
    return if enum.nil?
    if block
      __do_with_enum(enum) { |o| __add(block.call(o)) }
    else
      merge(enum)
    end
  end

  def initialize_copy(orig)
    super
    @hash = orig.instance_variable_get(:@hash).dup
  end

  def compare_by_identity
    __check_frozen
    @hash.compare_by_identity
    self
  end

  def compare_by_identity?
    @hash.compare_by_identity?
  end

  def size
    @hash.size
  end
  alias length size

  def empty?
    @hash.empty?
  end

  def clear
    __check_frozen
    @hash.clear
    self
  end

  def replace(enum)
    __check_frozen
    return self if equal?(enum)
    __do_with_enum(enum)
    clear
    merge(enum)
  end

  def to_a
    @hash.keys
  end

  def to_set(klass = Set, *args, &block)
    return self if instance_of?(Set) && klass == Set && block.nil? && args.empty?
    klass.new(self, *args, &block)
  end

  def flatten
    self.class.new.__send__(:__flatten_merge, self, [])
  end

  def flatten!
    replace(flatten) if any? { |o| o.is_a?(Set) }
  end

  def include?(o)
    @hash.key?(o)
  end
  alias member? include?
  alias === include?

  def superset?(set)
    raise ArgumentError, "value must be a set" unless set.is_a?(Set)
    size >= set.size && set.all? { |o| include?(o) }
  end
  alias >= superset?

  def proper_superset?(set)
    raise ArgumentError, "value must be a set" unless set.is_a?(Set)
    size > set.size && set.all? { |o| include?(o) }
  end
  alias > proper_superset?

  def subset?(set)
    raise ArgumentError, "value must be a set" unless set.is_a?(Set)
    size <= set.size && all? { |o| set.include?(o) }
  end
  alias <= subset?

  def proper_subset?(set)
    raise ArgumentError, "value must be a set" unless set.is_a?(Set)
    size < set.size && all? { |o| set.include?(o) }
  end
  alias < proper_subset?

  def <=>(set)
    return unless set.is_a?(Set)
    case size <=> set.size
    when -1 then -1 if proper_subset?(set)
    when +1 then +1 if proper_superset?(set)
    else 0 if self == set
    end
  end

  def intersect?(set)
    case set
    when Set
      if size < set.size
        any? { |o| set.include?(o) }
      else
        set.any? { |o| include?(o) }
      end
    when Enumerable
      set.any? { |o| include?(o) }
    else
      raise ArgumentError, "value must be enumerable"
    end
  end

  def disjoint?(set)
    !intersect?(set)
  end

  def each(&block)
    return to_enum(:each) { size } unless block
    @hash.each_key(&block)
    self
  end

  def add(o)
    __add(o)
    self
  end
  alias << add

  def add?(o)
    __check_frozen
    add(o) unless include?(o)
  end

  def delete(o)
    __check_frozen
    @hash.delete(o)
    self
  end

  def delete?(o)
    __check_frozen
    delete(o) if include?(o)
  end

  def delete_if
    return to_enum(:delete_if) { size } unless block_given?
    __check_frozen
    select { |o| yield o }.each { |o| @hash.delete(o) }
    self
  end

  def keep_if
    return to_enum(:keep_if) { size } unless block_given?
    __check_frozen
    reject { |o| yield o }.each { |o| @hash.delete(o) }
    self
  end

  def collect!
    return to_enum(:collect!) { size } unless block_given?
    __check_frozen
    set = self.class.new
    each { |o| set << yield(o) }
    replace(set)
  end
  alias map! collect!

  def reject!(&block)
    return to_enum(:reject!) { size } unless block
    __check_frozen
    n = size
    delete_if(&block)
    self if size != n
  end

  def select!(&block)
    return to_enum(:select!) { size } unless block
    __check_frozen
    n = size
    keep_if(&block)
    self if size != n
  end
  alias filter! select!

  def merge(*enums, **nil)
    __check_frozen
    enums.each do |enum|
      __do_with_enum(enum) { |o| @hash[o] = true }
    end
    self
  end

  def subtract(enum)
    __check_frozen
    __do_with_enum(enum) { |o| @hash.delete(o) }
    self
  end

  def |(enum)
    dup.merge(enum)
  end
  alias + |
  alias union |

  def -(enum)
    dup.subtract(enum)
  end
  alias difference -

  def &(enum)
    n = self.class.new
    if enum.is_a?(Set)
      if enum.size > size
        each { |o| n.add(o) if enum.include?(o) }
      else
        enum.each { |o| n.add(o) if include?(o) }
      end
    else
      __do_with_enum(enum) { |o| n.add(o) if include?(o) }
    end
    n
  end
  alias intersection &

  def ^(enum)
    n = dup
    __do_with_enum(enum) { |o| n.add(o) unless n.delete?(o) }
    n
  end

  def ==(other)
    if equal?(other)
      true
    elsif other.is_a?(Set) && size == other.size
      other.all? { |o| @hash.key?(o) }
    else
      false
    end
  end

  def hash
    @hash.keys.map(&:hash).sort.hash
  end

  def eql?(o)
    return false unless o.is_a?(Set)
    self == o
  end

  def reset
    __check_frozen
    @hash.rehash
    self
  end

  def classify
    return to_enum(:classify) { size } unless block_given?
    h = {}
    each { |i| (h[yield(i)] ||= self.class.new).add(i) }
    h
  end

  def divide(&func)
    return to_enum(:divide) { size } unless func
    if func.arity == 2
      elems = to_a
      parent = Array.new(elems.size) { |i| i }
      root = lambda do |i|
        i = parent[i] while parent[i] != i
        i
      end
      elems.each_with_index do |u, i|
        (i + 1).upto(elems.size - 1) do |j|
          if func.call(u, elems[j]) && func.call(elems[j], u)
            parent[root.call(j)] = root.call(i)
          end
        end
      end
      groups = {}
      elems.each_with_index { |e, i| (groups[root.call(i)] ||= []) << e }
      Set.new(groups.values.map { |members| self.class.new(members) })
    else
      Set.new(classify(&func).values)
    end
  end

  def join(separator = nil)
    to_a.join(separator)
  end

  def inspect
    ids = Set.instance_variable_get(:@inspect_ids)
    if ids.include?(object_id)
      return instance_of?(Set) ? "Set[...]" : "#<#{self.class}: {...}>"
    end
    ids << object_id
    begin
      items = to_a.map(&:inspect).join(", ")
      instance_of?(Set) ? "Set[#{items}]" : "#<#{self.class}: {#{items}}>"
    ensure
      ids.pop
    end
  end
  alias to_s inspect

  private

  def __check_frozen
    raise FrozenError, "can't modify frozen #{self.class}: #{inspect}" if frozen?
  end

  def __add(o)
    __check_frozen
    @hash[o] = true
  end

  def __do_with_enum(enum, &block)
    if enum.respond_to?(:each_entry)
      enum.each_entry(&block) if block
    elsif enum.respond_to?(:each)
      enum.each(&block) if block
    else
      raise ArgumentError, "value must be enumerable"
    end
  end

  def __flatten_merge(set, seen)
    set.each do |e|
      if e.is_a?(Set)
        if seen.include?(e.object_id)
          raise ArgumentError, "tried to flatten recursive Set"
        end
        seen.push(e.object_id)
        __flatten_merge(e, seen)
        seen.pop
      else
        add(e)
      end
    end
    self
  end

end

module Enumerable
  def to_set(*args, &block)
    klass = if args.empty?
      Set
    else
      warn "passing arguments to Enumerable#to_set is deprecated"
      args.shift
    end
    klass.new(self, *args, &block)
  end
end

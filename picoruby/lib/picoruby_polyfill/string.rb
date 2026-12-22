class String
  def insert(index, other)
    index = index.to_int
    raise FrozenError, "can't modify frozen String: #{inspect}" if frozen?
    position = index < 0 ? index + length + 1 : index
    raise IndexError, "index #{index < 0 ? index + 1 : index} out of string" if position < 0 || position > length
    self[position, 0] = other
    self
  end
end

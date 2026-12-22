module PicorubyPolyfillGlob
  LIMIT = 1000
  BRACES = {}
  COMPILED = {}

  def self.remember(memo, pattern, flags)
    memo.clear if memo.size > LIMIT
    memo[[pattern, flags]] ||= yield
  end

  private

  def __glob_braces(pattern, flags, found)
    return super unless found.empty?
    found.concat(PicorubyPolyfillGlob.remember(BRACES, pattern, flags) { super(pattern, flags, []) })
  end

  def __glob_compile(pattern, flags) = PicorubyPolyfillGlob.remember(COMPILED, pattern, flags) { super }
end

Dir.singleton_class.prepend(PicorubyPolyfillGlob)

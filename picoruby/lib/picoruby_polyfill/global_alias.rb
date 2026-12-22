module PicorubyPolyfillGlobalAlias
  ALIASES = {"$>" => "$stdout"}

  def self.rewrite(source)
    Kernel.require("English") if source.include?("English") && source.match?(/^\s*require[ (]+["']English["']/)
    return source unless source.include?("alias $") || ALIASES.each_key.any? { source.include?(it) }
    variables = PrismNative.global_variable_tokens(source)
    variables.each_cons(2) do |(role, new), (_, old)|
      ALIASES[new] = ALIASES.fetch(old, old) if role == :alias
    end
    result = "".b
    copied = 0
    variables.each do |role, name, from, to|
      text = {alias: "nil", original: "", variable: ALIASES[name]}[role] or next
      result << source.byteslice(copied, from - copied).b << text
      copied = to
    end
    result << source.byteslice(copied..).b
    result.force_encoding(source.encoding)
  end

  def compile(source, **)
    super(PicorubyPolyfillGlobalAlias.rewrite(source), **)
  end
end

Sandbox.prepend(PicorubyPolyfillGlobalAlias)

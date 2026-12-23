module Kernel
  module_function :require
end

module StdlibOnBuiltin
  NAMES = %w[time]
  POLYFILLS = {}
  POLYFILLS["skiptrace/location"] = %w[picoruby_polyfill/skiptrace_native] if defined?(FrameNative)
  REPLACEMENTS = {}
  REPLACEMENTS.update("prism/ffi" => "picoruby_polyfill/prism_ffi") if defined?(PrismNative)
  REPLACEMENTS.update("herb/herb" => "picoruby_polyfill/herb_native") if defined?(HerbNative)
  REPLACEMENTS.update("nokogiri/nokogiri" => "picoruby_polyfill/nokogiri_native") if defined?(NokogiriNative)
  REPLACEMENTS.update("fiddle/ffi_backend" => "picoruby_polyfill/fiddle_native") if defined?(FiddleNative)
  REPLACEMENTS.update("psych.so" => "picoruby_polyfill/psych_native") if defined?(PsychNative)
  REPLACEMENTS.update("racc/cparse" => "picoruby_polyfill/racc_native") if defined?(RaccNative)
  REPLACEMENTS.update("bcrypt_ext" => "picoruby_polyfill/bcrypt_native") if defined?(BcryptNative)
  REPLACEMENTS.update("libll" => "picoruby_polyfill/ruby_ll_native") if defined?(RubyLLNative)
  REPLACEMENTS.update("liboga" => "picoruby_polyfill/oga_native") if defined?(OgaNative)
  REPLACEMENTS.update("date_core" => "picoruby_polyfill/date_native") if defined?(DateNative)
  REPLACEMENTS.update("json/ext/parser" => "picoruby_polyfill/json_parser_native", "json/ext/generator" => "picoruby_polyfill/json_generator_native") if defined?(JsonNative)
  REPLACEMENTS.update("syslog_ext" => "picoruby_polyfill/syslog_native") if defined?(SyslogNative)
  REPLACEMENTS.update("sqlite3/sqlite3_native" => "picoruby_polyfill/sqlite3_native") if defined?(Sqlite3Native)
  PicorubyBundler.const_set(:EXTENSIONS, REPLACEMENTS.keys.map { it.delete_suffix(".so") }) if defined?(PicorubyBundler)
  LOADED = {}

  def self.load_over_builtin(name)
    return false if LOADED[name]
    LOADED[name] = true
    path = $LOAD_PATH.map { File.join(it, "#{name}.rb") }.find { File.file?(it) }
    raise LoadError, "cannot load such file -- #{name}" unless path
    load(path)
  end

  def self.require(name)
    replaced = REPLACEMENTS.keys.find { name == it || name.end_with?("/#{it}") }
    return yield REPLACEMENTS[replaced] if replaced
    result = yield name
    POLYFILLS[name]&.each { Kernel.require it }
    NAMES.include?(name) ? load_over_builtin(name) : result
  end

  private

  def require(name) = StdlibOnBuiltin.require(name) { super(it) }
end

Object.prepend(StdlibOnBuiltin)

class << Kernel
  alias __builtin_require require

  def require(name) = StdlibOnBuiltin.require(name) { __builtin_require(it) }
end

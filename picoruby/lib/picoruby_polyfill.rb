unless defined?(CRubyCoreConvert) && defined?(PosixNative)
  raise LoadError, "picoruby-polyfill needs a PicoRuby built with picoruby-bundler's examples/build_config/host-bundler.rb"
end

FrameNative.core_paths << "#{__dir__}/" if defined?(FrameNative.core_paths)

require "picoruby_polyfill/require_relative"
require "picoruby_polyfill/stdlib_on_builtin"

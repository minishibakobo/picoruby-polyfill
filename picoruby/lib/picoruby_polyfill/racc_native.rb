require "picoruby_polyfill/native_extension"
require "racc/info"

PicorubyPolyfillNativeExtension.load(RaccNative, "racc", Racc::VERSION)

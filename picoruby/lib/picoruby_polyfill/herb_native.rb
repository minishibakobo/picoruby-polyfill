require "picoruby_polyfill/native_extension"
require "herb/version"

PicorubyPolyfillNativeExtension.load(HerbNative, "herb", Herb::VERSION)

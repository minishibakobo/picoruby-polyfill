require "picoruby_polyfill/native_extension"
require "fiddle/version"

PicorubyPolyfillNativeExtension.load(FiddleNative, "fiddle", Fiddle::VERSION)

module Fiddle
  module FFI
    def self.errno = Thread.current[:__FIDDLE_LAST_ERROR__]
    def self.errno=(error)
      Thread.current[:__FIDDLE_LAST_ERROR__] = error
    end
  end
end

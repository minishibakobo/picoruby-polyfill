require "picoruby_polyfill/native_extension"

PicorubyPolyfillNativeExtension.load(RubyLLNative, "ruby-ll", LL::VERSION)

require "picoruby_polyfill/native_extension"
require "nokogiri/version/constant"

PicorubyPolyfillNativeExtension.load(NokogiriNative, "nokogiri", Nokogiri::VERSION)

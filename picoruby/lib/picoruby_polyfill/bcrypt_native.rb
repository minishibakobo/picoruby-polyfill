require "picoruby_polyfill/native_extension"

PicorubyPolyfillNativeExtension.load(BcryptNative, "bcrypt", Gem.loaded_specs["bcrypt"]&.version.to_s)

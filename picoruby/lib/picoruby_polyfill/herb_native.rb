require "herb/version"

unless Herb::VERSION == HerbNative::VERSION
  raise LoadError, "herb #{Herb::VERSION} needs a PicoRuby built with its parser, and this one has the parser of herb #{HerbNative::VERSION}"
end

HerbNative.load

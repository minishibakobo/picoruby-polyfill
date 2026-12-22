require "herb/version"

unless Herb::VERSION == HerbNative::VERSION
  raise LoadError, "herb #{Herb::VERSION} needs a PicoRuby built with its parser, and this one has the parser of herb #{HerbNative::VERSION}"
end

module HerbNative
  def self.new_with_keywords(klass, options)
    klass.new(**options)
  end
end

HerbNative.load

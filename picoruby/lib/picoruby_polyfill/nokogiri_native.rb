require "nokogiri/version/constant"

unless Nokogiri::VERSION == NokogiriNative::VERSION
  raise LoadError, "nokogiri #{Nokogiri::VERSION} needs a PicoRuby built with its extension, and this one has the extension of nokogiri #{NokogiriNative::VERSION}"
end

NokogiriNative.load

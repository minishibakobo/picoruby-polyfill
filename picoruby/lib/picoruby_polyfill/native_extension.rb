module PicorubyPolyfillNativeExtension
  def self.load(extension, name, version)
    unless version == extension::VERSION
      raise LoadError, "#{name} #{version} needs a PicoRuby built with its extension, and this one has the extension of #{name} #{extension::VERSION}"
    end
    extension.load
  end
end

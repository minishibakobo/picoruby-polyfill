require_relative "check"
require "openssl"

SEEN = []

def describe(mod)
  parent = mod.superclass if mod.is_a?(Class)
  included = mod.included_modules - (parent ? parent.included_modules : [])
  "#{mod.class}#{" < #{parent}" if parent} #{included.inspect}"
end

def walk(mod)
  mod.constants(false).sort.each do |name|
    value = mod.const_get(name)
    next unless value.is_a?(Module)
    full = "#{mod}::#{name}"
    if value.name != full || SEEN.include?(value)
      puts "ok #{full} is #{value}"
    else
      SEEN << value
      puts "ok #{full} #{describe(value)}"
      walk(value)
    end
  end
end

walk(OpenSSL)

%w[bn buffering cipher digest hmac marshal pkcs5 pkey ssl version x509].each do |name|
  check("OpenSSL.require of openssl/#{name} after openssl", false) { require "openssl/#{name}" }
end
check_raises("OpenSSL::Digest.new of an unknown name", OpenSSL::Digest::DigestError) { OpenSSL::Digest.new("nonesuch") }

check_finish

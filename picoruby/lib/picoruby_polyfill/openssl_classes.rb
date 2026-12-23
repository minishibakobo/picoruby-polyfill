module OpenSSL
  def self.define_errors(owner, *names) = names.each { owner.const_set(it, Class.new(OpenSSLError)) }

  def self.define_classes(owner, *names, superclass: Object)
    names.each do |name|
      klass = Class.new(superclass)
      klass.define_method(:initialize) do |*|
        raise NotImplementedError, "#{self.class.name} needs a function of OpenSSL that picoruby-openssl does not have"
      end
      owner.const_set(name, klass)
    end
  end
  private_class_method :define_errors, :define_classes

  module ASN1; end
  module Buffering; end
  module PKey; end
  module X509; end

  module SSL
    VERIFY_NONE = 0
    VERIFY_PEER = 1
    VERIFY_FAIL_IF_NO_PEER_CERT = 2
    VERIFY_CLIENT_ONCE = 4

    class SSLError < OpenSSLError
    end

    class SSLErrorWaitReadable < SSLError
      include IO::WaitReadable
    end

    class SSLErrorWaitWritable < SSLError
      include IO::WaitWritable
    end
  end

  define_errors(self, :BNError)
  define_classes(self, :BN)
  define_errors(PKey, :PKeyError)
  define_classes(PKey, :PKey)
  define_classes(PKey, :DH, :DSA, :EC, :RSA, superclass: PKey::PKey)
  define_classes(SSL, :SSLContext, :SSLServer, :SSLSocket, :Session)
  define_errors(X509, :CertificateError, :StoreError)
  define_classes(X509, :Certificate, :Name, :Store)

  class Cipher
    def iv_len=(length)
      raise CipherError, "cipher does not support AEAD" unless authenticated?
      raise CipherError, "the IV length is fixed at #{iv_len} bytes for #{name}" unless length == iv_len
      length
    end
  end
end

require "io/wait"

module OpenSSL
  module Marshal
    module ClassMethods
      def _load(string)
        new(string)
      end
    end

    def self.included(base)
      base.extend(ClassMethods)
    end

    def _dump(_level)
      to_der
    end
  end

  def self.define_errors(owner, *names)
    names.each { |name| owner.const_set(name, Class.new(OpenSSLError)) }
  end

  def self.define_classes(owner, *names, superclass: Object, include: [])
    names.each do |name|
      klass = Class.new(superclass)
      klass.include(*include) unless include.empty?
      klass.define_method(:initialize) do |*|
        raise NotImplementedError, "#{self.class.name} needs a function of OpenSSL that picoruby-mbedtls does not have"
      end
      owner.const_set(name, klass)
    end
  end
  private_class_method :define_errors, :define_classes

  module ASN1; end
  module Buffering
    include Enumerable

    Buffer = Class.new(String)
  end
  module KDF; end
  module Netscape; end
  module OCSP; end
  module PKey; end
  module Random; end
  module SSL
    module SocketForwarder; end
  end
  module Timestamp; end
  module X509; end

  define_errors(self, :BNError, :ConfigError)
  define_classes(self, :BN, include: [Comparable])
  define_classes(self, :Config, include: [Enumerable])
  define_classes(self, :PKCS12, :PKCS7, :Provider)
  define_errors(PKCS12, :PKCS12Error)
  define_errors(PKCS7, :PKCS7Error)
  define_errors(Provider, :ProviderError)
  define_classes(PKCS7, :RecipientInfo, :SignerInfo)
  PKCS7::Signer = PKCS7::SignerInfo

  define_errors(ASN1, :ASN1Error)
  define_classes(ASN1, :ASN1Data)
  define_classes(ASN1, :Primitive, :EndOfContent, superclass: ASN1::ASN1Data)
  define_classes(ASN1, :Constructive, superclass: ASN1::ASN1Data, include: [Enumerable])
  define_classes(ASN1, :Sequence, :Set, superclass: ASN1::Constructive)
  define_classes(ASN1, :BMPString, :BitString, :Boolean, :Enumerated, :GeneralString, :GeneralizedTime, :GraphicString, :IA5String, :ISO64String, :Integer, :Null, :NumericString, :ObjectId, :OctetString, :PrintableString, :T61String, :UTCTime, :UTF8String, :UniversalString, :VideotexString, superclass: ASN1::Primitive)

  define_errors(KDF, :KDFError)
  define_errors(Netscape, :SPKIError)
  define_classes(Netscape, :SPKI)
  define_errors(OCSP, :OCSPError)
  define_classes(OCSP, :BasicResponse, :CertificateId, :Request, :Response, :SingleResponse)
  define_errors(Timestamp, :TimestampError)
  define_classes(Timestamp, :Factory, :Request, :Response, :TokenInfo)

  define_errors(PKey, :PKeyError)
  define_classes(PKey, :PKey)
  define_classes(PKey, :DH, :DSA, :EC, :RSA, superclass: PKey::PKey, include: [Marshal])
  define_classes(PKey::EC, :Group, :Point)
  define_errors(PKey::EC::Group, :Error)
  define_errors(PKey::EC::Point, :Error)
  PKey::DHError = PKey::PKeyError
  PKey::DSAError = PKey::PKeyError
  PKey::ECError = PKey::PKeyError
  PKey::RSAError = PKey::PKeyError

  define_errors(Random, :RandomError)

  module Random
    def self.random_bytes(length)
      ::Random.urandom(length)
    end
  end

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
  define_classes(SSL, :SSLContext, :Session)
  define_classes(SSL, :SSLServer, include: [SSL::SocketForwarder])
  define_classes(SSL, :SSLSocket, include: [SSL::SocketForwarder, Buffering])
  define_errors(SSL::Session, :SessionError)

  define_errors(X509, :AttributeError, :CRLError, :CertificateError, :ExtensionError, :NameError, :RequestError, :RevokedError, :StoreError)
  define_classes(X509, :Attribute, :Extension, :Request, include: [Marshal])

  class X509::Extension
    module Helpers; end

    %i[AuthorityInfoAccess AuthorityKeyIdentifier CRLDistributionPoints SubjectKeyIdentifier].each do |name|
      const_set(name, Module.new { include Helpers })
    end
  end

  define_classes(X509, :CRL, include: [X509::Extension::AuthorityKeyIdentifier, Marshal])
  define_classes(X509, :Certificate, include: [X509::Extension::AuthorityInfoAccess, X509::Extension::CRLDistributionPoints, X509::Extension::AuthorityKeyIdentifier, X509::Extension::SubjectKeyIdentifier, Marshal])
  define_classes(X509, :Name, include: [Marshal, Comparable])
  module X509::Name::RFC2253DN; end
  define_classes(X509, :ExtensionFactory, :Revoked, :Store, :StoreContext)

  class Digest
    Digest = Class.new(self)
  end

  class Cipher
    Cipher = Class.new(self)

    %w[AES CAST5 BF DES IDEA RC2 RC4 RC5].each do |name|
      const_set(name, Class.new(self) do
        define_method(:initialize) { |*args| super(args.inject(name) { |cipher, arg| "#{cipher}-#{arg}" }.downcase) }
      end)
    end

    %w[128 192 256].each do |length|
      const_set("AES#{length}", Class.new(self) do
        define_method(:initialize) { |mode = "CBC"| super("aes-#{length}-#{mode}".downcase) }
      end)
    end
  end
end

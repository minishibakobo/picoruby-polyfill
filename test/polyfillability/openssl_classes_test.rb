require_relative "check"
require "openssl"

%w[
  BN BNError PKey::DH PKey::DSA PKey::EC PKey::PKey PKey::PKeyError PKey::RSA
  SSL::SSLContext SSL::SSLError SSL::SSLErrorWaitReadable SSL::SSLErrorWaitWritable SSL::SSLServer SSL::SSLSocket SSL::Session
  X509::Certificate X509::CertificateError X509::Name X509::Store X509::StoreError
].each do |name|
  observe("OpenSSL::#{name}") do
    klass = Object.const_get("OpenSSL::#{name}")
    [klass.name, klass.superclass.name, klass.include?(IO::WaitReadable), klass.include?(IO::WaitWritable)]
  end
end
observe("OpenSSL modules") { [OpenSSL::ASN1, OpenSSL::Buffering, OpenSSL::PKey, OpenSSL::SSL, OpenSSL::X509].map(&:class) }
observe("OpenSSL::SSL verify modes") { [OpenSSL::SSL::VERIFY_NONE, OpenSSL::SSL::VERIFY_PEER, OpenSSL::SSL::VERIFY_FAIL_IF_NO_PEER_CERT, OpenSSL::SSL::VERIFY_CLIENT_ONCE] }

check("OpenSSL::Cipher#iv_len=", [12, "body"]) do
  enc = OpenSSL::Cipher.new("aes-256-gcm").encrypt
  enc.key = key = "k" * 32
  enc.iv_len = 12
  iv = enc.random_iv
  enc.auth_data = ""
  body = enc.update("body") + enc.final
  dec = OpenSSL::Cipher.new("aes-256-gcm").decrypt
  dec.iv_len = 12
  dec.key = key
  dec.iv = iv
  dec.auth_tag = enc.auth_tag
  dec.auth_data = ""
  [iv.bytesize, dec.update(body) + dec.final]
end
check_raises("OpenSSL::Cipher#iv_len= of a cipher without AEAD", OpenSSL::Cipher::CipherError) { OpenSSL::Cipher.new("aes-256-cbc").encrypt.iv_len = 12 }

check_finish

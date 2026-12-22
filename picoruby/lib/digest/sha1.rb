require "digest"

module Digest
  class SHA1 < Base
    def digest_length = 20

    def block_length = 64

    private

    def algorithm = :sha1
  end
end

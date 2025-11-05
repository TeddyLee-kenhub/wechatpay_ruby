# frozen_string_literal: true

require 'digest'

module WeChatPay
  module Crypto
    # Hash utility methods
    class Hash
      class << self
        # Generate MD5 hash
        #
        # @param [String] data - Data to hash
        # @return [String] Hex encoded hash
        def md5(data)
          Digest::MD5.hexdigest(data)
        end

        # Generate SHA1 hash
        #
        # @param [String] data - Data to hash
        # @return [String] Hex encoded hash
        def sha1(data)
          Digest::SHA1.hexdigest(data)
        end

        # Generate SHA256 hash
        #
        # @param [String] data - Data to hash
        # @return [String] Hex encoded hash
        def sha256(data)
          Digest::SHA256.hexdigest(data)
        end

        # Generate HMAC-SHA256
        #
        # @param [String] data - Data to sign
        # @param [String] key - Secret key
        # @return [String] Hex encoded HMAC
        def hmac_sha256(data, key)
          OpenSSL::HMAC.hexdigest(OpenSSL::Digest.new('SHA256'), key, data)
        end
      end
    end
  end
end

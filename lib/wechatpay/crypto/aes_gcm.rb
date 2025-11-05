# frozen_string_literal: true

require 'openssl'
require 'base64'
require_relative 'aes_interface'

module WeChatPay
  module Crypto
    # AES encrypt/decrypt using aes-256-gcm algorithm with additional authenticated data (aad)
    class AesGcm
      include AesInterface

      ALGO = ALGO_AES_256_GCM

      class << self
        # Pre-condition check for GCM support
        def pre_condition!
          available_ciphers = OpenSSL::Cipher.ciphers
          return if available_ciphers.include?(ALGO)

          raise "It looks like the OpenSSL library missing the '#{ALGO}' cipher method."
        end

        # Encrypt given data with given key, iv and aad, returns a base64 encoded string
        #
        # @param [String] plaintext - Text to encode
        # @param [String] key - The secret key, 32 bytes string
        # @param [String] iv - The initialization vector, 16 bytes string
        # @param [String] aad - The additional authenticated data, maybe empty string
        # @return [String] The base64-encoded ciphertext
        def encrypt(plaintext, key, iv, aad = '')
          pre_condition!

          cipher = OpenSSL::Cipher.new(ALGO)
          cipher.encrypt
          cipher.key = key
          cipher.iv = iv
          cipher.auth_data = aad unless aad.empty?

          encrypted = cipher.update(plaintext) + cipher.final
          tag = cipher.auth_tag

          Base64.strict_encode64(encrypted + tag)
        end

        # Decrypt given data with given key, iv and aad, returns the plaintext
        #
        # @param [String] ciphertext - Base64 encoded ciphertext
        # @param [String] key - The secret key, 32 bytes string
        # @param [String] iv - The initialization vector, 16 bytes string
        # @param [String] aad - The additional authenticated data, maybe empty string
        # @return [String] The plaintext
        def decrypt(ciphertext, key, iv, aad = '')
          pre_condition!

          decoded = Base64.strict_decode64(ciphertext)

          # Split encrypted data and auth tag (last 16 bytes)
          encrypted_data = decoded[0..-17]
          tag = decoded[-16..-1]

          cipher = OpenSSL::Cipher.new(ALGO)
          cipher.decrypt
          cipher.key = key
          cipher.iv = iv
          cipher.auth_tag = tag
          cipher.auth_data = aad unless aad.empty?

          cipher.update(encrypted_data) + cipher.final
        end
      end
    end
  end
end

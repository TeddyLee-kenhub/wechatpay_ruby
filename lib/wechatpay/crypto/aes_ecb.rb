# frozen_string_literal: true

require 'openssl'
require 'base64'
require_relative 'aes_interface'

module WeChatPay
  module Crypto
    # AES encrypt/decrypt using aes-256-ecb algorithm
    class AesEcb
      include AesInterface

      ALGO = ALGO_AES_256_ECB

      class << self
        # Pre-condition check for ECB support
        def pre_condition!
          available_ciphers = OpenSSL::Cipher.ciphers
          return if available_ciphers.include?(ALGO)

          raise "It looks like the OpenSSL library missing the '#{ALGO}' cipher method."
        end

        # Encrypt given data with given key, returns a base64 encoded string
        #
        # @param [String] plaintext - Text to encode
        # @param [String] key - The secret key, 32 bytes string
        # @param [String] iv - Not used in ECB mode, kept for interface compatibility
        # @param [String] aad - Not used in ECB mode, kept for interface compatibility
        # @return [String] The base64-encoded ciphertext
        def encrypt(plaintext, key, iv = nil, aad = '')
          pre_condition!

          cipher = OpenSSL::Cipher.new(ALGO)
          cipher.encrypt
          cipher.key = key

          encrypted = cipher.update(plaintext) + cipher.final
          Base64.strict_encode64(encrypted)
        end

        # Decrypt given data with given key, returns the plaintext
        #
        # @param [String] ciphertext - Base64 encoded ciphertext
        # @param [String] key - The secret key, 32 bytes string
        # @param [String] iv - Not used in ECB mode, kept for interface compatibility
        # @param [String] aad - Not used in ECB mode, kept for interface compatibility
        # @return [String] The plaintext
        def decrypt(ciphertext, key, iv = nil, aad = '')
          pre_condition!

          decoded = Base64.strict_decode64(ciphertext)

          cipher = OpenSSL::Cipher.new(ALGO)
          cipher.decrypt
          cipher.key = key

          cipher.update(decoded) + cipher.final
        end
      end
    end
  end
end

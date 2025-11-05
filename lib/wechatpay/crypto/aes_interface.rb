# frozen_string_literal: true

module WeChatPay
  module Crypto
    module AesInterface
      ALGO_AES_256_GCM = 'aes-256-gcm'
      ALGO_AES_256_ECB = 'aes-256-ecb'

      # Encrypt plaintext
      #
      # @param [String] plaintext - Text to encrypt
      # @param [String] key - The secret key
      # @param [String] iv - The initialization vector (optional for ECB)
      # @param [String] aad - Additional authenticated data (for GCM only)
      # @return [String] Base64 encoded ciphertext
      def encrypt(plaintext, key, iv = nil, aad = '')
        raise NotImplementedError, 'Subclass must implement encrypt method'
      end

      # Decrypt ciphertext
      #
      # @param [String] ciphertext - Base64 encoded ciphertext
      # @param [String] key - The secret key
      # @param [String] iv - The initialization vector (optional for ECB)
      # @param [String] aad - Additional authenticated data (for GCM only)
      # @return [String] Decrypted plaintext
      def decrypt(ciphertext, key, iv = nil, aad = '')
        raise NotImplementedError, 'Subclass must implement decrypt method'
      end
    end
  end
end

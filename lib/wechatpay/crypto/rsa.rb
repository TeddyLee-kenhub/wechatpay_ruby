# frozen_string_literal: true

require 'openssl'
require 'base64'

module WeChatPay
  module Crypto
    # RSA PKEY loader and encrypt/decrypt/sign/verify methods.
    class Rsa
      KEY_TYPE_PUBLIC = 'public'
      KEY_TYPE_PRIVATE = 'private'

      LOCAL_FILE_PROTOCOL = 'file://'
      PKEY_PEM_NEEDLE = ' KEY-'
      PKEY_PEM_FORMAT = "-----BEGIN %s KEY-----\n%s\n-----END %s KEY-----"
      PKEY_PEM_FORMAT_PATTERN = /-{5}BEGIN ((?:RSA )?(?:PUBLIC|PRIVATE)) KEY-{5}\r?\n([^-]+)\r?\n-{5}END \1 KEY-{5}/
      CHR_CR = "\r"

      class << self
        # Load a key from various sources
        #
        # @param [String, OpenSSL::PKey::RSA] thing - The key content, file path, or key object
        # @param [String] type - The key type (public/private)
        # @return [OpenSSL::PKey::RSA] The loaded key
        def from(thing, type = KEY_TYPE_PRIVATE)
          return thing if thing.is_a?(OpenSSL::PKey::RSA)

          raise WeChatPay::Exception::InvalidArgumentException, 'Unsupported key type' unless thing.is_a?(String)

          # Check if it's a file path
          if thing.start_with?(LOCAL_FILE_PROTOCOL)
            file_path = thing.sub(LOCAL_FILE_PROTOCOL, '')
            content = File.read(file_path)
          else
            content = thing
          end

          if type == KEY_TYPE_PRIVATE
            # If content doesn't contain PEM format, wrap it
            content = format_pem(content, type) unless content.include?(PKEY_PEM_NEEDLE)
            OpenSSL::PKey::RSA.new(content)
          else
            # For public key, handle both certificate and public key formats
            if content.include?('-----BEGIN CERTIFICATE-----')
              # Extract public key from certificate
              cert = OpenSSL::X509::Certificate.new(content)
              cert.public_key
            else
              # If content doesn't contain PEM format, wrap it
              content = format_pem(content, type) unless content.include?(PKEY_PEM_NEEDLE)
              OpenSSL::PKey::RSA.new(content)
            end
          end
        end

        # Sign message using RSA-SHA256
        #
        # @param [String] message - The message to sign
        # @param [OpenSSL::PKey::RSA, String] private_key - Private key for signing
        # @return [String] Base64 encoded signature
        def sign(message, private_key)
          key = from(private_key, KEY_TYPE_PRIVATE)
          signature = key.sign(OpenSSL::Digest.new('SHA256'), message)
          Base64.strict_encode64(signature)
        end

        # Verify signature using RSA-SHA256
        #
        # @param [String] message - The original message
        # @param [String] signature - Base64 encoded signature
        # @param [OpenSSL::PKey::RSA, String] public_key - Public key for verification
        # @return [Boolean] Verification result
        def verify(message, signature, public_key)
          key = from(public_key, KEY_TYPE_PUBLIC)
          decoded_signature = Base64.strict_decode64(signature)
          key.verify(OpenSSL::Digest.new('SHA256'), decoded_signature, message)
        end

        # Encrypt data using RSA OAEP
        #
        # @param [String] plaintext - Data to encrypt
        # @param [OpenSSL::PKey::RSA, String] public_key - Public key for encryption
        # @return [String] Base64 encoded encrypted data
        def encrypt(plaintext, public_key)
          key = from(public_key, KEY_TYPE_PUBLIC)
          encrypted = key.public_encrypt(plaintext, OpenSSL::PKey::RSA::PKCS1_OAEP_PADDING)
          Base64.strict_encode64(encrypted)
        end

        # Decrypt data using RSA OAEP
        #
        # @param [String] ciphertext - Base64 encoded encrypted data
        # @param [OpenSSL::PKey::RSA, String] private_key - Private key for decryption
        # @return [String] Decrypted plaintext
        def decrypt(ciphertext, private_key)
          key = from(private_key, KEY_TYPE_PRIVATE)
          decoded_ciphertext = Base64.strict_decode64(ciphertext)
          key.private_decrypt(decoded_ciphertext, OpenSSL::PKey::RSA::PKCS1_OAEP_PADDING)
        end

        private

        # Format key content as PEM
        #
        # @param [String] content - The key content
        # @param [String] type - The key type
        # @return [String] PEM formatted key
        def format_pem(content, type)
          # Remove any existing formatting
          clean_content = content.gsub(/[\r\n\s]/, '')

          # Split into 64-character lines
          wrapped_content = clean_content.scan(/.{1,64}/).join("\n")

          key_label = type == KEY_TYPE_PRIVATE ? 'PRIVATE' : 'PUBLIC'
          format(PKEY_PEM_FORMAT, key_label, wrapped_content, key_label)
        end
      end
    end
  end
end

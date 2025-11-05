# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Crypto::AesEcb do
  let(:key) { '12345678901234567890123456789012' } # 32 bytes key
  let(:plaintext) { 'Hello, WeChat Pay!' }

  describe '.pre_condition!' do
    it 'does not raise error when AES-256-ECB is supported' do
      expect { described_class.pre_condition! }.not_to raise_error
    end

    it 'raises error when AES-256-ECB is not supported' do
      allow(OpenSSL::Cipher).to receive(:ciphers).and_return([])
      expect { described_class.pre_condition! }.to raise_error(RuntimeError, /missing the 'aes-256-ecb' cipher method/)
    end
  end

  describe '.encrypt' do
    it 'encrypts plaintext with key' do
      result = described_class.encrypt(plaintext, key)

      expect(result).to be_a(String)
      expect(result.length).to be > 0
      expect(result).not_to eq(plaintext)
      expect { Base64.strict_decode64(result) }.not_to raise_error
    end

    it 'ignores iv parameter (ECB mode)' do
      result1 = described_class.encrypt(plaintext, key, 'ignored_iv')
      result2 = described_class.encrypt(plaintext, key, nil)

      # Should be same since ECB doesn't use IV
      expect(result1).to eq(result2)
    end

    it 'ignores aad parameter (ECB mode)' do
      result1 = described_class.encrypt(plaintext, key, nil, 'ignored_aad')
      result2 = described_class.encrypt(plaintext, key)

      # Should be same since ECB doesn't use AAD
      expect(result1).to eq(result2)
    end

    it 'produces same ciphertext with same input (deterministic)' do
      result1 = described_class.encrypt(plaintext, key)
      result2 = described_class.encrypt(plaintext, key)

      # ECB is deterministic - same input should produce same output
      expect(result1).to eq(result2)
    end

    it 'handles empty plaintext' do
      result = described_class.encrypt('', key)
      expect(result).to be_a(String)
    end

    it 'raises error with invalid key length' do
      short_key = 'short'
      expect { described_class.encrypt(plaintext, short_key) }.to raise_error(ArgumentError)
    end

    it 'handles plaintext requiring padding' do
      # ECB uses PKCS7 padding
      short_text = 'short'
      result = described_class.encrypt(short_text, key)
      expect(result).to be_a(String)
      expect(result.length).to be > 0
    end
  end

  describe '.decrypt' do
    it 'decrypts ciphertext back to original plaintext' do
      encrypted = described_class.encrypt(plaintext, key)
      decrypted = described_class.decrypt(encrypted, key)

      expect(decrypted).to eq(plaintext)
    end

    it 'ignores iv parameter during decryption' do
      encrypted = described_class.encrypt(plaintext, key)
      decrypted1 = described_class.decrypt(encrypted, key, 'ignored_iv')
      decrypted2 = described_class.decrypt(encrypted, key, nil)

      expect(decrypted1).to eq(plaintext)
      expect(decrypted2).to eq(plaintext)
      expect(decrypted1).to eq(decrypted2)
    end

    it 'ignores aad parameter during decryption' do
      encrypted = described_class.encrypt(plaintext, key)
      decrypted1 = described_class.decrypt(encrypted, key, nil, 'ignored_aad')
      decrypted2 = described_class.decrypt(encrypted, key)

      expect(decrypted1).to eq(plaintext)
      expect(decrypted2).to eq(plaintext)
      expect(decrypted1).to eq(decrypted2)
    end

    it 'fails to decrypt with wrong key' do
      encrypted_data = described_class.encrypt(plaintext, key)
      wrong_key = 'wrongkey' + '0' * 24

      # ECB with wrong key will either raise error or produce garbage
      # We expect either an OpenSSL error or a different result
      begin
        decrypted = described_class.decrypt(encrypted_data, wrong_key)
        # If no exception, result should be different from original
        expect(decrypted).not_to eq(plaintext)
      rescue OpenSSL::Cipher::CipherError
        # This is also acceptable behavior
        expect(true).to be true
      end
    end

    it 'handles empty ciphertext' do
      encrypted = described_class.encrypt('', key)
      decrypted = described_class.decrypt(encrypted, key)

      expect(decrypted).to eq('')
    end

    it 'raises error with invalid base64 ciphertext' do
      invalid_ciphertext = 'not_base64!'
      expect { described_class.decrypt(invalid_ciphertext, key) }.to raise_error(ArgumentError)
    end

    it 'raises error with corrupted ciphertext' do
      encrypted = described_class.encrypt(plaintext, key)
      corrupted = Base64.strict_encode64('corrupted_data')

      expect { described_class.decrypt(corrupted, key) }.to raise_error(OpenSSL::Cipher::CipherError)
    end
  end

  describe 'round trip encryption/decryption' do
    it 'handles various plaintext sizes' do
      test_cases = [
        '',
        'a',
        'Hello World',
        'A' * 15,  # One byte short of block size
        'A' * 16,  # Exactly one block
        'A' * 17,  # One byte over block size
        'A' * 100, # Multiple blocks
        '特殊字符测试',
        JSON.generate({ 'key' => 'value', 'number' => 123 })
      ]

      test_cases.each do |test_plaintext|
        encrypted = described_class.encrypt(test_plaintext, key)
        decrypted = described_class.decrypt(encrypted, key)

        # Ensure consistent encoding for comparison
        expected = test_plaintext.dup.force_encoding('UTF-8')
        actual = decrypted.dup.force_encoding('UTF-8')
        expect(actual).to eq(expected), "Failed for: #{test_plaintext.inspect}"
      end
    end

    it 'handles binary data' do
      binary_data = "\x00\x01\x02\xFF\xFE\xFD".dup.force_encoding('ASCII-8BIT')
      encrypted = described_class.encrypt(binary_data, key)
      decrypted = described_class.decrypt(encrypted, key)

      expect(decrypted.dup.force_encoding('ASCII-8BIT')).to eq(binary_data)
    end

    it 'demonstrates ECB weakness (same blocks produce same ciphertext)' do
      # ECB weakness: same plaintext blocks produce same ciphertext blocks
      repeated_block = 'A' * 16 + 'A' * 16 # Two identical 16-byte blocks
      encrypted = described_class.encrypt(repeated_block, key)
      decoded = Base64.strict_decode64(encrypted)

      # First and second 16-byte blocks should be identical in ciphertext
      first_block = decoded[0, 16]
      second_block = decoded[16, 16]
      expect(first_block).to eq(second_block)
    end
  end

  describe 'compatibility with interface' do
    it 'includes AesInterface' do
      expect(described_class.ancestors).to include(WeChatPay::Crypto::AesInterface)
    end

    it 'responds to interface methods' do
      expect(described_class).to respond_to(:encrypt)
      expect(described_class).to respond_to(:decrypt)
    end
  end
end

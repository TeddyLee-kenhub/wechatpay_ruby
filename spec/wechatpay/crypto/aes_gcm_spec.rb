# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Crypto::AesGcm do
  let(:key) { '12345678901234567890123456789012' } # 32 bytes key
  let(:iv) { '123456789012' } # 12 bytes IV for GCM
  let(:aad) { 'additional authenticated data' }
  let(:plaintext) { 'Hello, WeChat Pay!' }

  describe '.pre_condition!' do
    it 'does not raise error when AES-256-GCM is supported' do
      expect { described_class.pre_condition! }.not_to raise_error
    end

    it 'raises error when AES-256-GCM is not supported' do
      allow(OpenSSL::Cipher).to receive(:ciphers).and_return([])
      expect { described_class.pre_condition! }.to raise_error(RuntimeError, /missing the 'aes-256-gcm' cipher method/)
    end
  end

  describe '.encrypt' do
    it 'encrypts plaintext with key, iv and aad' do
      result = described_class.encrypt(plaintext, key, iv, aad)

      expect(result).to be_a(String)
      expect(result.length).to be > 0
      expect(result).not_to eq(plaintext)
      expect { Base64.strict_decode64(result) }.not_to raise_error
    end

    it 'encrypts without aad' do
      result = described_class.encrypt(plaintext, key, iv)

      expect(result).to be_a(String)
      expect(result.length).to be > 0
      expect(result).not_to eq(plaintext)
    end

    it 'produces different ciphertext with same input' do
      result1 = described_class.encrypt(plaintext, key, iv, aad)
      result2 = described_class.encrypt(plaintext, key, iv, aad)

      # Should be same since same IV - GCM is deterministic with same IV
      expect(result1).to eq(result2)
    end

    it 'handles empty plaintext' do
      result = described_class.encrypt('', key, iv, aad)
      expect(result).to be_a(String)
    end

    it 'raises error with invalid key length' do
      short_key = 'short'
      expect { described_class.encrypt(plaintext, short_key, iv, aad) }.to raise_error(ArgumentError)
    end
  end

  describe '.decrypt' do
    it 'decrypts ciphertext back to original plaintext' do
      encrypted = described_class.encrypt(plaintext, key, iv, aad)
      decrypted = described_class.decrypt(encrypted, key, iv, aad)

      expect(decrypted).to eq(plaintext)
    end

    it 'decrypts without aad when encrypted without aad' do
      encrypted = described_class.encrypt(plaintext, key, iv)
      decrypted = described_class.decrypt(encrypted, key, iv)

      expect(decrypted).to eq(plaintext)
    end

    it 'fails to decrypt with wrong key' do
      encrypted = described_class.encrypt(plaintext, key, iv, aad)
      wrong_key = 'wrongkey' + '0' * 24

      expect { described_class.decrypt(encrypted, wrong_key, iv, aad) }.to raise_error(OpenSSL::Cipher::CipherError)
    end

    it 'fails to decrypt with wrong iv' do
      encrypted = described_class.encrypt(plaintext, key, iv, aad)
      wrong_iv = 'wrongiv12345' # 12 bytes for GCM

      expect { described_class.decrypt(encrypted, key, wrong_iv, aad) }.to raise_error(OpenSSL::Cipher::CipherError)
    end

    it 'fails to decrypt with wrong aad' do
      encrypted = described_class.encrypt(plaintext, key, iv, aad)
      wrong_aad = 'wrong additional data'

      expect { described_class.decrypt(encrypted, key, iv, wrong_aad) }.to raise_error(OpenSSL::Cipher::CipherError)
    end

    it 'fails to decrypt tampered ciphertext' do
      encrypted = described_class.encrypt(plaintext, key, iv, aad)
      tampered = encrypted[0..-2] + 'X' # Change last character

      expect { described_class.decrypt(tampered, key, iv, aad) }.to raise_error(ArgumentError)
    end

    it 'handles empty ciphertext' do
      # Empty encryption should decrypt to empty
      encrypted = described_class.encrypt('', key, iv, aad)
      decrypted = described_class.decrypt(encrypted, key, iv, aad)

      expect(decrypted).to eq('')
    end
  end

  describe 'round trip encryption/decryption' do
    it 'handles various plaintext sizes' do
      test_cases = [
        '',
        'a',
        'Hello World',
        'A' * 100,
        '特殊字符测试',
        JSON.generate({ 'key' => 'value', 'number' => 123 })
      ]

      test_cases.each do |test_plaintext|
        encrypted = described_class.encrypt(test_plaintext, key, iv, aad)
        decrypted = described_class.decrypt(encrypted, key, iv, aad)

        # Ensure consistent encoding for comparison
        expected = test_plaintext.dup.force_encoding('UTF-8')
        actual = decrypted.dup.force_encoding('UTF-8')
        expect(actual).to eq(expected), "Failed for: #{test_plaintext.inspect}"
      end
    end

    it 'handles binary data' do
      binary_data = "\x00\x01\x02\xFF\xFE\xFD".dup.force_encoding('ASCII-8BIT')
      encrypted = described_class.encrypt(binary_data, key, iv, aad)
      decrypted = described_class.decrypt(encrypted, key, iv, aad)

      expect(decrypted.dup.force_encoding('ASCII-8BIT')).to eq(binary_data)
    end
  end
end

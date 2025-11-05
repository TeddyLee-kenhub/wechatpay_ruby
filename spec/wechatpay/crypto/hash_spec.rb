# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Crypto::Hash do
  let(:test_data) { 'Hello, WeChat Pay!' }
  let(:secret_key) { 'secret_key_for_hmac' }

  describe '.md5' do
    it 'generates MD5 hash correctly' do
      result = described_class.md5(test_data)

      expect(result).to be_a(String)
      expect(result.length).to eq(32) # MD5 produces 32 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/) # Only hex characters
    end

    it 'produces consistent results' do
      result1 = described_class.md5(test_data)
      result2 = described_class.md5(test_data)

      expect(result1).to eq(result2)
    end

    it 'produces different hashes for different inputs' do
      result1 = described_class.md5('input1')
      result2 = described_class.md5('input2')

      expect(result1).not_to eq(result2)
    end

    it 'handles empty string' do
      result = described_class.md5('')
      expect(result).to be_a(String)
      expect(result.length).to eq(32)
    end

    it 'handles unicode characters' do
      unicode_data = '测试数据 🎉'
      result = described_class.md5(unicode_data)

      expect(result).to be_a(String)
      expect(result.length).to eq(32)
    end

    it 'matches expected MD5 for known input' do
      # MD5 of "hello" should be "5d41402abc4b2a76b9719d911017c592"
      result = described_class.md5('hello')
      expect(result).to eq('5d41402abc4b2a76b9719d911017c592')
    end
  end

  describe '.sha1' do
    it 'generates SHA1 hash correctly' do
      result = described_class.sha1(test_data)

      expect(result).to be_a(String)
      expect(result.length).to eq(40) # SHA1 produces 40 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'produces consistent results' do
      result1 = described_class.sha1(test_data)
      result2 = described_class.sha1(test_data)

      expect(result1).to eq(result2)
    end

    it 'produces different hashes for different inputs' do
      result1 = described_class.sha1('input1')
      result2 = described_class.sha1('input2')

      expect(result1).not_to eq(result2)
    end

    it 'handles empty string' do
      result = described_class.sha1('')
      expect(result).to be_a(String)
      expect(result.length).to eq(40)
    end

    it 'matches expected SHA1 for known input' do
      # SHA1 of "hello" should be "aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d"
      result = described_class.sha1('hello')
      expect(result).to eq('aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d')
    end
  end

  describe '.sha256' do
    it 'generates SHA256 hash correctly' do
      result = described_class.sha256(test_data)

      expect(result).to be_a(String)
      expect(result.length).to eq(64) # SHA256 produces 64 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'produces consistent results' do
      result1 = described_class.sha256(test_data)
      result2 = described_class.sha256(test_data)

      expect(result1).to eq(result2)
    end

    it 'produces different hashes for different inputs' do
      result1 = described_class.sha256('input1')
      result2 = described_class.sha256('input2')

      expect(result1).not_to eq(result2)
    end

    it 'handles empty string' do
      result = described_class.sha256('')
      expect(result).to be_a(String)
      expect(result.length).to eq(64)
    end

    it 'handles binary data' do
      binary_data = "\x00\x01\x02\xFF\xFE\xFD"
      result = described_class.sha256(binary_data)

      expect(result).to be_a(String)
      expect(result.length).to eq(64)
    end

    it 'matches expected SHA256 for known input' do
      # SHA256 of "hello" should be "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"
      result = described_class.sha256('hello')
      expect(result).to eq('2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824')
    end
  end

  describe '.hmac_sha256' do
    it 'generates HMAC-SHA256 correctly' do
      result = described_class.hmac_sha256(test_data, secret_key)

      expect(result).to be_a(String)
      expect(result.length).to eq(64) # HMAC-SHA256 produces 64 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'produces consistent results with same key' do
      result1 = described_class.hmac_sha256(test_data, secret_key)
      result2 = described_class.hmac_sha256(test_data, secret_key)

      expect(result1).to eq(result2)
    end

    it 'produces different HMACs for different keys' do
      result1 = described_class.hmac_sha256(test_data, 'key1')
      result2 = described_class.hmac_sha256(test_data, 'key2')

      expect(result1).not_to eq(result2)
    end

    it 'produces different HMACs for different data' do
      result1 = described_class.hmac_sha256('data1', secret_key)
      result2 = described_class.hmac_sha256('data2', secret_key)

      expect(result1).not_to eq(result2)
    end

    it 'handles empty data' do
      result = described_class.hmac_sha256('', secret_key)
      expect(result).to be_a(String)
      expect(result.length).to eq(64)
    end

    it 'handles empty key' do
      result = described_class.hmac_sha256(test_data, '')
      expect(result).to be_a(String)
      expect(result.length).to eq(64)
    end

    it 'handles unicode characters in data and key' do
      unicode_data = '测试数据 🎉'
      unicode_key = '密钥 🔑'

      result = described_class.hmac_sha256(unicode_data, unicode_key)
      expect(result).to be_a(String)
      expect(result.length).to eq(64)
    end

    it 'matches expected HMAC for known input' do
      # Known test case
      data = 'The quick brown fox jumps over the lazy dog'
      key = 'key'
      expected = 'f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8'

      result = described_class.hmac_sha256(data, key)
      expect(result).to eq(expected)
    end
  end

  describe 'hash comparison' do
    it 'produces different results for different algorithms' do
      md5_result = described_class.md5(test_data)
      sha1_result = described_class.sha1(test_data)
      sha256_result = described_class.sha256(test_data)

      expect(md5_result).not_to eq(sha1_result)
      expect(sha1_result).not_to eq(sha256_result)
      expect(md5_result).not_to eq(sha256_result)
    end

    it 'shows avalanche effect (small input change causes large output change)' do
      original = 'Hello World'
      modified = 'Hello world' # Just changed 'W' to 'w'

      md5_original = described_class.md5(original)
      md5_modified = described_class.md5(modified)

      expect(md5_original).not_to eq(md5_modified)

      # Count different characters (should be significant)
      different_chars = md5_original.chars.zip(md5_modified.chars).count { |a, b| a != b }
      expect(different_chars).to be > 10 # Expect significant difference
    end
  end
end

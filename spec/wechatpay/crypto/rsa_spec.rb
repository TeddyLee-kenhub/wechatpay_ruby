# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Crypto::Rsa do
  let(:private_key) { OpenSSL::PKey::RSA.generate(2048) }
  let(:public_key) { private_key.public_key }
  let(:private_key_pem) { private_key.to_pem }
  let(:public_key_pem) { public_key.to_pem }

  describe '.from' do
    it 'loads private key from PEM string' do
      loaded_key = described_class.from(private_key_pem, described_class::KEY_TYPE_PRIVATE)
      expect(loaded_key).to be_a(OpenSSL::PKey::RSA)
      expect(loaded_key.private?).to be true
    end

    it 'loads public key from PEM string' do
      loaded_key = described_class.from(public_key_pem, described_class::KEY_TYPE_PUBLIC)
      expect(loaded_key).to be_a(OpenSSL::PKey::RSA)
      expect(loaded_key.private?).to be false
    end

    it 'returns key object as-is' do
      result = described_class.from(private_key)
      expect(result).to eq(private_key)
    end
  end

  describe '.sign and .verify' do
    let(:message) { 'test message for signing' }

    it 'signs and verifies message correctly' do
      signature = described_class.sign(message, private_key)

      expect(signature).to be_a(String)
      expect(signature.length).to be > 0

      is_valid = described_class.verify(message, signature, public_key)
      expect(is_valid).to be true
    end

    it 'fails verification with wrong message' do
      signature = described_class.sign(message, private_key)
      is_valid = described_class.verify('wrong message', signature, public_key)
      expect(is_valid).to be false
    end

    it 'fails verification with wrong key' do
      signature = described_class.sign(message, private_key)
      other_key = OpenSSL::PKey::RSA.generate(2048).public_key

      is_valid = described_class.verify(message, signature, other_key)
      expect(is_valid).to be false
    end
  end

  describe '.encrypt and .decrypt' do
    let(:plaintext) { 'sensitive data to encrypt' }

    it 'encrypts and decrypts data correctly' do
      encrypted = described_class.encrypt(plaintext, public_key)

      expect(encrypted).to be_a(String)
      expect(encrypted.length).to be > 0
      expect(encrypted).not_to eq(plaintext)

      decrypted = described_class.decrypt(encrypted, private_key)
      expect(decrypted).to eq(plaintext)
    end

    it 'produces different ciphertext each time' do
      encrypted1 = described_class.encrypt(plaintext, public_key)
      encrypted2 = described_class.encrypt(plaintext, public_key)

      expect(encrypted1).not_to eq(encrypted2)

      # But both should decrypt to same plaintext
      decrypted1 = described_class.decrypt(encrypted1, private_key)
      decrypted2 = described_class.decrypt(encrypted2, private_key)
      expect(decrypted1).to eq(plaintext)
      expect(decrypted2).to eq(plaintext)
    end
  end
end

# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Crypto::AesInterface do
  # Create a test class that includes the interface
  let(:test_class) do
    Class.new do
      include WeChatPay::Crypto::AesInterface
    end
  end

  let(:test_instance) { test_class.new }

  describe 'constants' do
    it 'defines AES-256-GCM algorithm constant' do
      expect(described_class::ALGO_AES_256_GCM).to eq('aes-256-gcm')
    end

    it 'defines AES-256-ECB algorithm constant' do
      expect(described_class::ALGO_AES_256_ECB).to eq('aes-256-ecb')
    end
  end

  describe 'interface methods' do
    describe '#encrypt' do
      it 'raises NotImplementedError when not overridden' do
        expect do
          test_instance.encrypt('plaintext', 'key', 'iv', 'aad')
        end.to raise_error(NotImplementedError, 'Subclass must implement encrypt method')
      end

      it 'can be called with minimum parameters' do
        expect do
          test_instance.encrypt('plaintext', 'key')
        end.to raise_error(NotImplementedError)
      end

      it 'can be called with all parameters' do
        expect do
          test_instance.encrypt('plaintext', 'key', 'iv', 'aad')
        end.to raise_error(NotImplementedError)
      end
    end

    describe '#decrypt' do
      it 'raises NotImplementedError when not overridden' do
        expect do
          test_instance.decrypt('ciphertext', 'key', 'iv', 'aad')
        end.to raise_error(NotImplementedError, 'Subclass must implement decrypt method')
      end

      it 'can be called with minimum parameters' do
        expect do
          test_instance.decrypt('ciphertext', 'key')
        end.to raise_error(NotImplementedError)
      end

      it 'can be called with all parameters' do
        expect do
          test_instance.decrypt('ciphertext', 'key', 'iv', 'aad')
        end.to raise_error(NotImplementedError)
      end
    end
  end

  describe 'implementation testing' do
    let(:implemented_class) do
      Class.new do
        include WeChatPay::Crypto::AesInterface

        def encrypt(plaintext, key, iv = nil, aad = '')
          "encrypted_#{plaintext}_with_#{key}"
        end

        def decrypt(ciphertext, key, iv = nil, aad = '')
          ciphertext.gsub('encrypted_', '').split('_with_').first
        end
      end
    end

    let(:implemented_instance) { implemented_class.new }

    it 'allows proper implementation of encrypt method' do
      result = implemented_instance.encrypt('hello', 'secret_key')
      expect(result).to eq('encrypted_hello_with_secret_key')
    end

    it 'allows proper implementation of decrypt method' do
      encrypted = 'encrypted_hello_with_secret_key'
      result = implemented_instance.decrypt(encrypted, 'secret_key')
      expect(result).to eq('hello')
    end

    it 'supports round-trip encryption/decryption' do
      plaintext = 'test message'
      key = 'secret_key'

      encrypted = implemented_instance.encrypt(plaintext, key)
      decrypted = implemented_instance.decrypt(encrypted, key)

      expect(decrypted).to eq(plaintext)
    end
  end

  describe 'module inclusion' do
    it 'can be included in a class' do
      expect(test_class.ancestors).to include(WeChatPay::Crypto::AesInterface)
    end

    it 'provides interface methods to including class' do
      expect(test_instance).to respond_to(:encrypt)
      expect(test_instance).to respond_to(:decrypt)
    end

    it 'makes constants available to including class' do
      expect(test_class::ALGO_AES_256_GCM).to eq('aes-256-gcm')
      expect(test_class::ALGO_AES_256_ECB).to eq('aes-256-ecb')
    end
  end

  describe 'parameter flexibility' do
    let(:flexible_class) do
      Class.new do
        include WeChatPay::Crypto::AesInterface

        def encrypt(plaintext, key, iv = nil, aad = '')
          params = { plaintext: plaintext, key: key, iv: iv, aad: aad }
          "encrypted:#{params.to_json}"
        end

        def decrypt(ciphertext, key, iv = nil, aad = '')
          # Simple mock implementation
          ciphertext.gsub('encrypted:', '')
        end
      end
    end

    let(:flexible_instance) { flexible_class.new }

    it 'handles optional iv parameter' do
      result = flexible_instance.encrypt('text', 'key')
      expect(result).to include('"iv":null')
    end

    it 'handles optional aad parameter' do
      result = flexible_instance.encrypt('text', 'key')
      expect(result).to include('"aad":""')
    end

    it 'handles explicit iv parameter' do
      result = flexible_instance.encrypt('text', 'key', 'initialization_vector')
      expect(result).to include('"iv":"initialization_vector"')
    end

    it 'handles explicit aad parameter' do
      result = flexible_instance.encrypt('text', 'key', 'iv', 'additional_data')
      expect(result).to include('"aad":"additional_data"')
    end
  end

  describe 'interface contract validation' do
    it 'ensures encrypt method signature is correct' do
      method = test_instance.method(:encrypt)
      expect(method.arity).to eq(-3) # Required: 2, Optional: 2
    end

    it 'ensures decrypt method signature is correct' do
      method = test_instance.method(:decrypt)
      expect(method.arity).to eq(-3) # Required: 2, Optional: 2
    end
  end

  describe 'usage with actual implementations' do
    it 'works with AesGcm implementation' do
      expect(WeChatPay::Crypto::AesGcm.ancestors).to include(WeChatPay::Crypto::AesInterface)
      expect(WeChatPay::Crypto::AesGcm).to respond_to(:encrypt)
      expect(WeChatPay::Crypto::AesGcm).to respond_to(:decrypt)
    end

    it 'works with AesEcb implementation' do
      expect(WeChatPay::Crypto::AesEcb.ancestors).to include(WeChatPay::Crypto::AesInterface)
      expect(WeChatPay::Crypto::AesEcb).to respond_to(:encrypt)
      expect(WeChatPay::Crypto::AesEcb).to respond_to(:decrypt)
    end

    it 'provides consistent interface across implementations' do
      key = '12345678901234567890123456789012'
      iv = '123456789012'  # 12 bytes for AES-GCM
      plaintext = 'test message'

      # Both should respond to the same interface
      expect { WeChatPay::Crypto::AesGcm.encrypt(plaintext, key, iv) }.not_to raise_error
      expect { WeChatPay::Crypto::AesEcb.encrypt(plaintext, key) }.not_to raise_error
    end
  end

  describe 'documentation and contract' do
    it 'provides clear method documentation through interface' do
      # The interface serves as documentation for implementers
      encrypt_method = test_instance.method(:encrypt)
      decrypt_method = test_instance.method(:decrypt)

      expect(encrypt_method).to be_a(Method)
      expect(decrypt_method).to be_a(Method)
    end

    it 'establishes expected parameter names and types' do
      # Interface defines the contract for parameter names
      # This helps ensure consistency across implementations
      expect(test_instance.method(:encrypt).parameters).to eq([
                                                                %i[req plaintext],
                                                                %i[req key],
                                                                %i[opt iv],
                                                                %i[opt aad]
                                                              ])
    end
  end
end

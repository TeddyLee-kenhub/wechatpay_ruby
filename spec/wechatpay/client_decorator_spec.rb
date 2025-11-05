# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::ClientDecorator do
  let(:config) do
    {
      mchid: '1900000001',
      serial: 'test_serial',
      private_key: generate_test_private_key,
      certs: {
        'platform_serial' => generate_test_public_key
      }
    }
  end

  let(:client) { described_class.new(config) }

  describe '#initialize' do
    it 'initializes with config' do
      expect(client.config).to include(:mchid, :serial, :private_key, :certs)
      expect(client.config[:mchid]).to eq('1900000001')
    end

    it 'sets default values' do
      simple_client = described_class.new
      expect(simple_client.config[:timeout]).to be_a(Integer)
      expect(simple_client.config[:timeout]).to eq(30)
    end

    it 'creates v2 and v3 clients' do
      expect(client.v2_client).to be_a(Hash)
      expect(client.v3_client).to be_a(Hash)
    end
  end

  describe 'HTTP method delegation' do
    it 'responds to get method' do
      expect(client).to respond_to(:get)
    end

    it 'responds to post method' do
      expect(client).to respond_to(:post)
    end

    it 'responds to put method' do
      expect(client).to respond_to(:put)
    end

    it 'responds to patch method' do
      expect(client).to respond_to(:patch)
    end

    it 'responds to delete method' do
      expect(client).to respond_to(:delete)
    end
  end

  describe 'configuration validation' do
    it 'handles empty config gracefully' do
      empty_client = described_class.new({})
      expect(empty_client.config).to be_a(Hash)
    end

    it 'handles nil config gracefully' do
      expect { described_class.new(nil) }.to raise_error(TypeError)
    end

    it 'merges provided config with defaults' do
      custom_client = described_class.new(timeout: 10)
      expect(custom_client.config[:timeout]).to eq(10)
      expect(custom_client.config[:base_url_v2]).to eq('https://api.mch.weixin.qq.com')
    end
  end

  describe 'private methods' do
    describe '#with_defaults' do
      it 'merges default configuration' do
        simple_config = { mchid: 'test' }
        merged = client.send(:with_defaults, simple_config)

        expect(merged[:mchid]).to eq('test')
        expect(merged[:timeout]).to be_a(Integer)
        expect(merged[:base_url_v2]).to eq('https://api.mch.weixin.qq.com')
      end

      it 'preserves original config values' do
        custom_config = { mchid: 'test', timeout: 15 }
        merged = client.send(:with_defaults, custom_config)

        expect(merged[:mchid]).to eq('test')
        expect(merged[:timeout]).to eq(15)
      end

      it 'handles nil input' do
        expect { client.send(:with_defaults, nil) }.to raise_error(TypeError)
      end
    end

    describe '#build_v2_client' do
      it 'creates configuration hash for v2 API' do
        v2_client = client.send(:build_v2_client)
        expect(v2_client).to be_a(Hash)
        expect(v2_client[:base_url]).to eq('https://api.mch.weixin.qq.com')
      end
    end

    describe '#build_v3_client' do
      it 'creates configuration hash for v3 API' do
        v3_client = client.send(:build_v3_client)
        expect(v3_client).to be_a(Hash)
        expect(v3_client[:base_url]).to eq('https://api.mch.weixin.qq.com')
      end
    end
  end

  describe 'constants' do
    it 'defines user agent format constant' do
      expect(described_class::WECHATPAY_USER_AGENT_FORMAT).to be_a(String)
      expect(described_class::WECHATPAY_USER_AGENT_FORMAT).to include('WeChatPay-Ruby-SDK')
    end
  end

  describe 'configuration defaults' do
    let(:default_client) { described_class.new }

    it 'sets reasonable timeout defaults' do
      expect(default_client.config[:timeout]).to be > 0
      expect(default_client.config[:timeout]).to eq(30)
    end

    it 'includes base URL configurations' do
      expect(default_client.config).to have_key(:base_url_v2)
      expect(default_client.config).to have_key(:base_url_v3)
    end
  end

  describe 'error handling setup' do
    it 'initializes with proper error handling structure' do
      expect { client }.not_to raise_error
    end

    it 'handles malformed private key gracefully during initialization' do
      bad_config = config.merge(private_key: 'invalid_key')
      expect { described_class.new(bad_config) }.not_to raise_error
    end
  end

  describe '#verify_response_signature' do
    let(:response_body) { '{"foo":"bar"}' }
    let(:response_headers) do
      {
        'Wechatpay-Timestamp' => '1234567890',
        'Wechatpay-Nonce' => 'test_nonce',
        'Wechatpay-Signature' => 'test_signature',
        'Wechatpay-Serial' => 'platform_serial'
      }
    end

    let(:mock_response) do
      response = double('Response')
      allow(response).to receive(:[]).with('Wechatpay-Timestamp').and_return(response_headers['Wechatpay-Timestamp'])
      allow(response).to receive(:[]).with('Wechatpay-Nonce').and_return(response_headers['Wechatpay-Nonce'])
      allow(response).to receive(:[]).with('Wechatpay-Signature').and_return(response_headers['Wechatpay-Signature'])
      allow(response).to receive(:[]).with('Wechatpay-Serial').and_return(response_headers['Wechatpay-Serial'])
      allow(response).to receive(:body).and_return(response_body)
      response
    end

    before do
      # Mock the required modules
      stub_const('WeChatPay::Formatter', Class.new do
        def self.response(timestamp, nonce, body)
          "#{timestamp}\n#{nonce}\n#{body}"
        end
      end)

      stub_const('WeChatPay::Crypto', Module.new)
      stub_const('WeChatPay::Crypto::Rsa', Class.new do
        def self.verify(sign_data, signature, cert)
          true
        end
      end)

      stub_const('WeChatPay::Exception', Module.new)
      stub_const('WeChatPay::Exception::WeChatPayException', Class.new(StandardError))
    end

    context 'when all required headers are present and signature is valid' do
      it 'does not raise error' do
        allow(WeChatPay::Crypto::Rsa).to receive(:verify).and_return(true)
        expect { client.verify_response_signature(mock_response) }.not_to raise_error
      end
    end

    context 'when signature verification fails' do
      it 'raises WeChatPayException' do
        allow(WeChatPay::Crypto::Rsa).to receive(:verify).and_return(false)
        
        expect {
          client.verify_response_signature(mock_response)
        }.to raise_error(WeChatPay::Exception::WeChatPayException, 'Signature verification failed')
      end
    end

    context 'when required headers are missing' do
      let(:incomplete_response) do
        response = double('Response')
        allow(response).to receive(:[]).with('Wechatpay-Timestamp').and_return(nil)
        allow(response).to receive(:[]).with('Wechatpay-Nonce').and_return(nil)
        allow(response).to receive(:[]).with('Wechatpay-Signature').and_return(nil)
        allow(response).to receive(:[]).with('Wechatpay-Serial').and_return(nil)
        allow(response).to receive(:body).and_return('{}')
        response
      end

      it 'returns nil without verification' do
        expect(client.verify_response_signature(incomplete_response)).to be_nil
      end
    end

    context 'when certificate is not found' do
      let(:unknown_serial_response) do
        response = double('Response')
        allow(response).to receive(:[]).with('Wechatpay-Timestamp').and_return('1234567890')
        allow(response).to receive(:[]).with('Wechatpay-Nonce').and_return('test_nonce')
        allow(response).to receive(:[]).with('Wechatpay-Signature').and_return('test_signature')
        allow(response).to receive(:[]).with('Wechatpay-Serial').and_return('unknown_serial')
        allow(response).to receive(:body).and_return('{}')
        response
      end

      it 'returns nil without verification' do
        expect(client.verify_response_signature(unknown_serial_response)).to be_nil
      end
    end

    context 'when verifying the signature construction' do
      it 'passes correct parameters to Crypto::Rsa.verify' do
        expected_sign_data = "1234567890\ntest_nonce\n#{response_body}"
        
        expect(WeChatPay::Crypto::Rsa).to receive(:verify).with(
          expected_sign_data,
          'test_signature',
          config[:certs]['platform_serial']
        ).and_return(true)

        client.verify_response_signature(mock_response)
      end
    end
  end

  private

  def generate_test_private_key
    key = OpenSSL::PKey::RSA.generate(2048)
    key.to_pem
  end

  def generate_test_public_key
    private_key = OpenSSL::PKey::RSA.generate(2048)
    private_key.public_key.to_pem
  end
end

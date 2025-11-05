# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Builder do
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

  let(:client) { described_class.factory(config) }

  describe '.factory' do
    it 'creates a new builder instance' do
      expect(client).to be_a(described_class)
      expect(client.client).to be_a(WeChatPay::ClientDecorator)
    end
  end

  describe '#chain' do
    it 'adds segment to path' do
      chained = client.chain('test')
      expect(chained.path_segments).to eq(['test'])
      expect(chained).to be_a(described_class)
    end

    it 'chains multiple segments' do
      chained = client.chain('v3').chain('pay').chain('transactions')
      expect(chained.path_segments).to eq(%w[v3 pay transactions])
    end
  end

  describe 'method_missing' do
    it 'converts method calls to URI segments' do
      chained = client.v3.pay.transactions
      expect(chained.path_segments).to eq(%w[v3 pay transactions])
    end

    it 'converts CamelCase to snake_case' do
      chained = client.merchantService
      expect(chained.path_segments).to eq(['merchant_service'])
    end
  end

  describe '#uri_path' do
    it 'builds correct URI path' do
      builder = client.v3.pay.transactions.jsapi
      expect(builder.uri_path).to eq('v3/pay/transactions/jsapi')
    end
  end

  describe 'convenience methods' do
    it 'provides v2 accessor' do
      v2_client = client.v2
      expect(v2_client.path_segments).to eq(['v2'])
    end

    it 'provides v3 accessor' do
      v3_client = client.v3
      expect(v3_client.path_segments).to eq(['v3'])
    end
  end

  private

  def generate_test_private_key
    key = OpenSSL::PKey::RSA.generate(2048)
    key.to_pem
  end

  describe '#verify_webhook_signature' do
    let(:mock_request) do
      request = double('Request')
      allow(request).to receive(:headers).and_return({
        'Wechatpay-Timestamp' => '1234567890',
        'Wechatpay-Nonce' => 'test_nonce',
        'Wechatpay-Signature' => 'test_signature',
        'Wechatpay-Serial' => 'platform_serial'
      })
      allow(request).to receive(:body).and_return(double('Body', read: '{"result":"success"}'))
      request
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

    it 'delegates to client verify_request_signature method' do
      expect(client.client).to receive(:verify_request_signature).with(mock_request)
      client.verify_webhook_signature(mock_request)
    end

    it 'returns the result from client verify_request_signature' do
      allow(client.client).to receive(:verify_request_signature).and_return(true)
      expect(client.verify_webhook_signature(mock_request)).to be true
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

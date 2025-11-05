# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Formatter do
  describe '.nonce' do
    it 'generates a random string of default length 32' do
      result = described_class.nonce
      expect(result).to be_a(String)
      expect(result.length).to eq(32)
      expect(result).to match(/\A[0-9A-Za-z]+\z/)
    end

    it 'generates a random string of specified length' do
      result = described_class.nonce(16)
      expect(result).to be_a(String)
      expect(result.length).to eq(16)
      expect(result).to match(/\A[0-9A-Za-z]+\z/)
    end

    it 'raises error for invalid size' do
      expect { described_class.nonce(0) }.to raise_error(ArgumentError)
      expect { described_class.nonce(-1) }.to raise_error(ArgumentError)
    end
  end

  describe '.timestamp' do
    it 'returns current unix timestamp' do
      result = described_class.timestamp
      expect(result).to be_a(Integer)
      expect(result).to be > 0
      expect(result).to be_within(2).of(Time.now.to_i)
    end
  end

  describe '.authorization' do
    it 'formats authorization header correctly' do
      mchid = '1900000001'
      nonce = 'abc123'
      signature = 'signature123'
      timestamp = '1234567890'
      serial = 'serial123'

      result = described_class.authorization(mchid, nonce, signature, timestamp, serial)

      expected = 'WECHATPAY2-SHA256-RSA2048 mchid="1900000001",serial_no="serial123",timestamp="1234567890",nonce_str="abc123",signature="signature123"'
      expect(result).to eq(expected)
    end
  end

  describe '.request' do
    it 'formats request signature data correctly' do
      method = 'POST'
      uri = '/v3/pay/transactions/jsapi'
      timestamp = '1234567890'
      nonce = 'abc123'
      body = '{"appid":"test"}'

      result = described_class.request(method, uri, timestamp, nonce, body)

      expected = "POST\n/v3/pay/transactions/jsapi\n1234567890\nabc123\n{\"appid\":\"test\"}\n"
      expect(result).to eq(expected)
    end

    it 'handles empty body' do
      result = described_class.request('GET', '/v3/certificates', '1234567890', 'abc123')
      expected = "GET\n/v3/certificates\n1234567890\nabc123\n\n"
      expect(result).to eq(expected)
    end
  end

  describe '.response' do
    it 'formats response verification data correctly' do
      timestamp = '1234567890'
      nonce = 'abc123'
      body = '{"result":"success"}'

      result = described_class.response(timestamp, nonce, body)

      expected = "1234567890\nabc123\n{\"result\":\"success\"}\n"
      expect(result).to eq(expected)
    end
  end

  describe '.query_string_like' do
    it 'formats parameters correctly' do
      params = { 'key1' => 'value1', 'key2' => 'value2' }
      result = described_class.query_string_like(params)

      expected = 'key1=value1&key2=value2'
      expect(result).to eq(expected)
    end

    it 'excludes nil and empty values' do
      params = { 'key1' => 'value1', 'key2' => nil, 'key3' => '', 'key4' => 'value4' }
      result = described_class.query_string_like(params)

      expected = 'key1=value1&key4=value4'
      expect(result).to eq(expected)
    end

    it 'sorts parameters alphabetically' do
      params = { 'z' => 'last', 'a' => 'first', 'm' => 'middle' }
      result = described_class.query_string_like(params)

      expected = 'a=first&m=middle&z=last'
      expect(result).to eq(expected)
    end
  end
end

# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Exception::WeChatPayException do
  describe '#initialize' do
    it 'creates exception with message only' do
      exception = described_class.new('Test error message')

      expect(exception.message).to eq('Test error message')
      expect(exception.code).to be_nil
    end

    it 'creates exception with message and code' do
      exception = described_class.new('Test error message', 'ERROR_CODE_001')

      expect(exception.message).to eq('Test error message')
      expect(exception.code).to eq('ERROR_CODE_001')
    end

    it 'creates exception with no parameters' do
      exception = described_class.new

      expect(exception.message).to be_nil
      expect(exception.code).to be_nil
    end

    it 'creates exception with nil message and code' do
      exception = described_class.new(nil, nil)

      expect(exception.message).to be_nil
      expect(exception.code).to be_nil
    end

    it 'creates exception with empty string message' do
      exception = described_class.new('', 'EMPTY_MSG')

      expect(exception.message).to eq('')
      expect(exception.code).to eq('EMPTY_MSG')
    end
  end

  describe 'inheritance' do
    it 'inherits from StandardError' do
      expect(described_class.ancestors).to include(StandardError)
    end

    it 'can be raised and caught as StandardError' do
      expect do
        raise described_class.new('Test error')
      end.to raise_error(StandardError)
    end

    it 'can be raised and caught as WeChatPayException' do
      expect do
        raise described_class.new('Test error', 'TEST_CODE')
      end.to raise_error(described_class) do |error|
        expect(error.message).to eq('Test error')
        expect(error.code).to eq('TEST_CODE')
      end
    end
  end

  describe 'attributes' do
    let(:exception) { described_class.new('API Error', 'API_001') }

    it 'has readable message attribute' do
      expect(exception.message).to eq('API Error')
    end

    it 'has readable code attribute' do
      expect(exception.code).to eq('API_001')
    end

    it 'message attribute matches StandardError message' do
      standard_message = begin
        raise exception
      rescue StandardError => e
        e.message
      end

      expect(standard_message).to eq('API Error')
    end
  end

  describe 'real-world usage scenarios' do
    it 'handles API response errors' do
      api_error = described_class.new('Invalid request parameters', 'PARAM_ERROR')

      expect do
        raise api_error
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Invalid request')
        expect(error.code).to eq('PARAM_ERROR')
      end
    end

    it 'handles network errors' do
      network_error = described_class.new('Connection timeout', 'NETWORK_TIMEOUT')

      expect do
        raise network_error
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('timeout')
        expect(error.code).to eq('NETWORK_TIMEOUT')
      end
    end

    it 'handles authentication errors' do
      auth_error = described_class.new('Invalid signature', 'AUTH_FAILED')

      expect do
        raise auth_error
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('signature')
        expect(error.code).to eq('AUTH_FAILED')
      end
    end

    it 'can be used in rescue blocks with pattern matching' do
      result = nil

      begin
        raise described_class.new('Test error', 'TEST_CODE')
      rescue described_class => e
        result = "Caught WeChatPayException: #{e.code}"
      rescue StandardError => e
        result = "Caught StandardError: #{e.message}"
      end

      expect(result).to eq('Caught WeChatPayException: TEST_CODE')
    end
  end

  describe 'edge cases' do
    it 'handles very long error messages' do
      long_message = 'A' * 10_000
      exception = described_class.new(long_message, 'LONG_MSG')

      expect(exception.message).to eq(long_message)
      expect(exception.message.length).to eq(10_000)
    end

    it 'handles Unicode characters in message and code' do
      unicode_message = '支付错误 💸'
      unicode_code = '错误代码_001'

      exception = described_class.new(unicode_message, unicode_code)

      expect(exception.message).to eq(unicode_message)
      expect(exception.code).to eq(unicode_code)
    end

    it 'handles special characters in code' do
      special_code = 'ERROR-001.SUB_001:CRITICAL'
      exception = described_class.new('Special code test', special_code)

      expect(exception.code).to eq(special_code)
    end

    it 'handles numeric codes' do
      numeric_code = 12_345
      exception = described_class.new('Numeric code test', numeric_code)

      expect(exception.code).to eq(12_345)
      expect(exception.code).to be_a(Integer)
    end

    it 'handles boolean codes' do
      boolean_code = true
      exception = described_class.new('Boolean code test', boolean_code)

      expect(exception.code).to be true
    end
  end

  describe 'string representation' do
    it 'returns meaningful string representation' do
      exception = described_class.new('Test error', 'TEST_001')
      string_repr = exception.to_s

      expect(string_repr).to eq('Test error')
    end

    it 'handles nil message gracefully' do
      exception = described_class.new(nil, 'NO_MESSAGE')
      string_repr = exception.to_s

      expect(string_repr).to eq('WeChatPay::Exception::WeChatPayException')
    end
  end
end

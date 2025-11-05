# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Exception::InvalidArgumentException do
  describe 'inheritance' do
    it 'inherits from WeChatPayException' do
      expect(described_class.ancestors).to include(WeChatPay::Exception::WeChatPayException)
    end

    it 'inherits from StandardError through WeChatPayException' do
      expect(described_class.ancestors).to include(StandardError)
    end

    it 'can be raised and caught as WeChatPayException' do
      expect do
        raise described_class.new('Invalid argument')
      end.to raise_error(WeChatPay::Exception::WeChatPayException)
    end

    it 'can be raised and caught as StandardError' do
      expect do
        raise described_class.new('Invalid argument')
      end.to raise_error(StandardError)
    end

    it 'can be raised and caught as InvalidArgumentException' do
      expect do
        raise described_class.new('Invalid argument', 'INVALID_ARG')
      end.to raise_error(described_class) do |error|
        expect(error.message).to eq('Invalid argument')
        expect(error.code).to eq('INVALID_ARG')
      end
    end
  end

  describe '#initialize' do
    it 'creates exception with message only' do
      exception = described_class.new('Invalid parameter value')

      expect(exception.message).to eq('Invalid parameter value')
      expect(exception.code).to be_nil
    end

    it 'creates exception with message and code' do
      exception = described_class.new('Invalid parameter value', 'PARAM_INVALID')

      expect(exception.message).to eq('Invalid parameter value')
      expect(exception.code).to eq('PARAM_INVALID')
    end

    it 'creates exception with no parameters' do
      exception = described_class.new

      expect(exception.message).to be_nil
      expect(exception.code).to be_nil
    end
  end

  describe 'real-world validation scenarios' do
    it 'handles missing required parameters' do
      exception = described_class.new('Missing required parameter: mchid', 'MISSING_MCHID')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Missing required parameter')
        expect(error.code).to eq('MISSING_MCHID')
      end
    end

    it 'handles invalid parameter formats' do
      exception = described_class.new('Invalid phone number format', 'INVALID_PHONE_FORMAT')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Invalid phone number')
        expect(error.code).to eq('INVALID_PHONE_FORMAT')
      end
    end

    it 'handles parameter value out of range' do
      exception = described_class.new('Amount must be between 1 and 1000000', 'AMOUNT_OUT_OF_RANGE')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Amount must be between')
        expect(error.code).to eq('AMOUNT_OUT_OF_RANGE')
      end
    end

    it 'handles invalid enum values' do
      exception = described_class.new('Invalid trade type. Must be JSAPI, NATIVE, APP, or H5', 'INVALID_TRADE_TYPE')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Invalid trade type')
        expect(error.code).to eq('INVALID_TRADE_TYPE')
      end
    end

    it 'handles string length validation' do
      exception = described_class.new('Description must be between 1 and 127 characters', 'DESCRIPTION_LENGTH_INVALID')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Description must be between')
        expect(error.code).to eq('DESCRIPTION_LENGTH_INVALID')
      end
    end
  end

  describe 'exception hierarchy usage' do
    it 'can be caught specifically as InvalidArgumentException' do
      result = nil

      begin
        raise described_class.new('Invalid arg', 'INVALID')
      rescue described_class => e
        result = "Caught InvalidArgumentException: #{e.code}"
      rescue WeChatPay::Exception::WeChatPayException => e
        result = "Caught WeChatPayException: #{e.code}"
      rescue StandardError => e
        result = "Caught StandardError: #{e.message}"
      end

      expect(result).to eq('Caught InvalidArgumentException: INVALID')
    end

    it 'can be caught as parent WeChatPayException' do
      result = nil

      begin
        raise described_class.new('Invalid arg', 'INVALID')
      rescue WeChatPay::Exception::WeChatPayException => e
        result = "Caught WeChatPayException: #{e.code}"
      rescue StandardError => e
        result = "Caught StandardError: #{e.message}"
      end

      expect(result).to eq('Caught WeChatPayException: INVALID')
    end

    it 'differentiates from other WeChatPayException types' do
      # Test that InvalidArgumentException is a specific type
      invalid_arg_exception = described_class.new('Invalid arg')
      generic_exception = WeChatPay::Exception::WeChatPayException.new('Generic error')

      expect(invalid_arg_exception).to be_a(described_class)
      expect(invalid_arg_exception).to be_a(WeChatPay::Exception::WeChatPayException)

      expect(generic_exception).to be_a(WeChatPay::Exception::WeChatPayException)
      expect(generic_exception).not_to be_a(described_class)
    end
  end

  describe 'common validation patterns' do
    it 'validates required string parameters' do
      test_cases = [
        { value: nil, message: 'Parameter cannot be nil' },
        { value: '', message: 'Parameter cannot be empty' },
        { value: '   ', message: 'Parameter cannot be blank' }
      ]

      test_cases.each do |test_case|
        exception = described_class.new(test_case[:message], 'REQUIRED_PARAM_INVALID')

        expect do
          raise exception
        end.to raise_error(described_class) do |error|
          expect(error.message).to eq(test_case[:message])
        end
      end
    end

    it 'validates numeric parameters' do
      test_cases = [
        { message: 'Amount must be a positive integer', code: 'AMOUNT_NOT_POSITIVE' },
        { message: 'Amount must be greater than 0', code: 'AMOUNT_ZERO' },
        { message: 'Amount exceeds maximum allowed value', code: 'AMOUNT_TOO_LARGE' }
      ]

      test_cases.each do |test_case|
        exception = described_class.new(test_case[:message], test_case[:code])

        expect do
          raise exception
        end.to raise_error(described_class) do |error|
          expect(error.message).to eq(test_case[:message])
          expect(error.code).to eq(test_case[:code])
        end
      end
    end

    it 'validates array parameters' do
      exception = described_class.new('Array cannot be empty', 'EMPTY_ARRAY')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Array cannot be empty')
      end
    end

    it 'validates hash/object parameters' do
      exception = described_class.new('Missing required fields in object', 'MISSING_FIELDS')

      expect do
        raise exception
      end.to raise_error(described_class) do |error|
        expect(error.message).to include('Missing required fields')
      end
    end
  end

  describe 'error message formatting' do
    it 'provides clear error messages for developers' do
      exception = described_class.new(
        "Invalid configuration: 'timeout' must be a positive integer, got String",
        'CONFIG_INVALID'
      )

      expect(exception.message).to include('Invalid configuration')
      expect(exception.message).to include('timeout')
      expect(exception.message).to include('positive integer')
      expect(exception.message).to include('got String')
    end

    it 'includes context information in error messages' do
      exception = described_class.new(
        "Invalid parameter 'amount' in payment request: value '0' is not allowed",
        'PAYMENT_AMOUNT_INVALID'
      )

      expect(exception.message).to include('payment request')
      expect(exception.message).to include('amount')
      expect(exception.message).to include('not allowed')
    end
  end
end

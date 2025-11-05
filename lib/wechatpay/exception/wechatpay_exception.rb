# frozen_string_literal: true

module WeChatPay
  module Exception
    class WeChatPayException < StandardError
      attr_reader :code, :message

      def initialize(message = nil, code = nil)
        @message = message
        @code = code
        super(message)
      end
    end
  end
end

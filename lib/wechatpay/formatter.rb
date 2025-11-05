# frozen_string_literal: true

require 'securerandom'

module WeChatPay
  # Provides easy used methods using in this project
  class Formatter
    BASE62_CHARS = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'

    class << self
      # Generate a random BASE62 string aka nonce, similar as SecureRandom
      #
      # @param [Integer] size - Nonce string length, default is 32
      # @return [String] base62 random string
      def nonce(size = 32)
        raise ArgumentError, 'Size must be a positive integer' if size < 1

        SecureRandom.bytes(size).bytes.map do |byte|
          BASE62_CHARS[byte % 62]
        end.join
      end

      # Retrieve the current Unix timestamp
      #
      # @return [Integer] Epoch timestamp
      def timestamp
        Time.now.to_i
      end

      # Formatting for the heading Authorization value
      #
      # @param [String] mchid - The merchant ID
      # @param [String] nonce - The Nonce string
      # @param [String] signature - The base64-encoded Rsa.sign ciphertext
      # @param [String] timestamp - The Unix timestamp
      # @param [String] serial - The serial number of the merchant public certification
      # @return [String] The APIv3 Authorization header value
      def authorization(mchid, nonce, signature, timestamp, serial)
        format(
          'WECHATPAY2-SHA256-RSA2048 mchid="%s",serial_no="%s",timestamp="%s",nonce_str="%s",signature="%s"',
          mchid, serial, timestamp, nonce, signature
        )
      end

      # Formatting this HTTP request for Rsa.sign input
      #
      # @param [String] method - The HTTP verb, must be uppercase string
      # @param [String] uri - Combined string with URL pathname and search
      # @param [String] timestamp - The Unix timestamp, should be the one used in authorization
      # @param [String] nonce - The Nonce string, should be the one used in authorization
      # @param [String] body - The payload string, HTTP GET should be empty string
      # @return [String] The content for Rsa.sign
      def request(method, uri, timestamp, nonce, body = '')
        joined_by_line_feed(method, uri, timestamp, nonce, body)
      end

      # Formatting this HTTP response for Rsa.verify input
      #
      # @param [String] timestamp - The Unix timestamp from response headers[Wechatpay-Timestamp]
      # @param [String] nonce - The Nonce string from response headers[Wechatpay-Nonce]
      # @param [String] body - The response payload string, HTTP status(201, 204) should be empty
      # @return [String] The content for Rsa.verify
      def response(timestamp, nonce, body = '')
        joined_by_line_feed(timestamp, nonce, body)
      end

      # Join multipart contents with Line Feed
      #
      # @param [Array<String>] parts - The parts to join
      # @return [String] The joined string
      def joined_by_line_feed(*parts)
        (parts + ['']).join("\n")
      end

      # Sorting the parameter for signing
      #
      # @param [Hash] params - The parameters
      # @param [String] separator - The separator, default is &
      # @param [String] enclosure - The enclosure, default is empty
      # @return [String] The sorted and joined parameters
      def query_string_like(params, separator = '&', enclosure = '')
        params.reject { |_, v| v.nil? || v == '' }
              .sort
              .map { |k, v| "#{k}=#{enclosure}#{v}#{enclosure}" }
              .join(separator)
      end
    end
  end
end

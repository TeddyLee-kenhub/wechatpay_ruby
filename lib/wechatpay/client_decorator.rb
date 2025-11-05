# frozen_string_literal: true

require 'net/http'
require 'uri'
require 'json'
require 'openssl'
require 'digest/md5'
require 'zlib'
require 'stringio'

module WeChatPay
  # Decorate the HTTP client instance
  class ClientDecorator
    WECHATPAY_USER_AGENT_FORMAT = 'WeChatPay-Ruby-SDK/%s (%s) Ruby/%s'

    attr_reader :config, :v2_client, :v3_client

    DEFAULT_CONFIG = {
      base_url_v2: 'https://api.mch.weixin.qq.com',
      base_url_v3: 'https://api.mch.weixin.qq.com',
      timeout: 30,
      certs: {},
      mchid: nil,
      private_key: nil,
      secret: nil,
      serial: nil
    }.freeze

    def initialize(config = {})
      raise TypeError, 'config must be a Hash' if config.nil?

      @config = with_defaults(config)
      @v2_client = build_v2_client
      @v3_client = build_v3_client
    end

    # Send GET request
    #
    # @param [String] uri - Request URI
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def get(uri, options = {})
      request(:get, uri, options)
    end

    # Send POST request
    #
    # @param [String] uri - Request URI
    # @param [Hash] options - Request options including body
    # @return [Hash] Response data
    def post(uri, options = {})
      request(:post, uri, options)
    end

    # Send PUT request
    #
    # @param [String] uri - Request URI
    # @param [Hash] options - Request options including body
    # @return [Hash] Response data
    def put(uri, options = {})
      request(:put, uri, options)
    end

    # Send PATCH request
    #
    # @param [String] uri - Request URI
    # @param [Hash] options - Request options including body
    # @return [Hash] Response data
    def patch(uri, options = {})
      request(:patch, uri, options)
    end

    # Send DELETE request
    #
    # @param [String] uri - Request URI
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def delete(uri, options = {})
      request(:delete, uri, options)
    end

    def verify_request_signature(request)
      sign_body = {
        timestamp: request.headers['Wechatpay-Timestamp'],
        nonce: request.headers['Wechatpay-Nonce'],
        signature: request.headers['Wechatpay-Signature'],
        serial: request.headers['Wechatpay-Serial']
      }
      verify_signature(sign_body, request.body.read)
    end

    def verify_response_signature(response)
      sign_body = {
        timestamp: response['Wechatpay-Timestamp'],
        nonce: response['Wechatpay-Nonce'],
        signature: response['Wechatpay-Signature'],
        serial: response['Wechatpay-Serial']
      }
      # Use the raw response body for signature verification (before decompression)
      verify_signature(sign_body, response.body)
    end

    def sign_jsapi_request(package, app_id)
      params = {
        :appId =>  app_id,
        :timeStamp => Formatter.timestamp.to_s,
        :nonceStr =>  Formatter.nonce,
        :package => package,
        :signType => 'RSA'
      }

      params[:paySign] = generate_signature(params)

      params
    end

    private

    # Generate WeChat Pay signature
    def generate_signature(params)
      sign_data = Formatter.joined_by_line_feed(params[:appId], params[:timeStamp], params[:nonceStr], params[:package])
      signature = Crypto::Rsa.sign(sign_data, @config[:private_key])
      signature
    end

    def request(method, uri, options = {})
      # Determine if this is a v2 or v3 API call
      client = uri.start_with?('v3/') ? @v3_client : @v2_client

      # Build request
      full_uri = build_full_uri(uri, client)
      http_uri = URI(full_uri)

      http = Net::HTTP.new(http_uri.host, http_uri.port)
      http.use_ssl = true
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      # Disable automatic decompression to ensure we get raw body for signature verification
      http.set_debug_output($stdout) if ENV['DEBUG_HTTP']

      # Create request
      request_class = case method
                      when :get then Net::HTTP::Get
                      when :post then Net::HTTP::Post
                      when :put then Net::HTTP::Put
                      when :patch then Net::HTTP::Patch
                      when :delete then Net::HTTP::Delete
                      end

      request = request_class.new(http_uri)

      # Set body for non-GET requests FIRST (important for signature calculation)
      if %i[post put patch].include?(method) && options[:body]
        request.body = options[:body].is_a?(String) ? options[:body] : options[:body].to_json
        request['Content-Type'] = 'application/json' unless request['Content-Type']
      end

      # Set headers AFTER body is set
      set_headers(request, method, uri, options)

      # Send request
      response = http.request(request)

      # Verify response signature for v3 APIs BEFORE decompressing
      # The signature verification should use the raw response body
      verify_response_signature(response) if uri.start_with?('v3/')

      # Parse response
      parse_response(response)
    end

    def build_full_uri(uri, client)
      base_url = client[:base_url]
      uri.start_with?('http') ? uri : "#{base_url}/#{uri}"
    end

    def set_headers(request, method, uri, options)
      # Common headers
      request['User-Agent'] = build_user_agent
      request['Accept'] = 'application/json, text/plain, application/x-gzip'
      # Explicitly don't request compression to avoid decompression issues
      # This ensures we always get the raw response body for signature verification
      request['Accept-Encoding'] = 'identity'

      # API v3 specific headers
      if uri.start_with?('v3/')
        set_v3_headers(request, method, uri, options)
      else
        set_v2_headers(request, method, uri, options)
      end

      # Custom headers from options
      options[:headers]&.each { |k, v| request[k] = v }
    end


    def set_v3_headers(request, method, uri, options)
      timestamp = Formatter.timestamp.to_s
      nonce = Formatter.nonce

      # Get body from the actual request object (already set at this point)
      body_str = request.body || ''

      # Create signature - use the request's path and query as request target
      # In PHP version: $request->getRequestTarget() returns the path + query
      # For Net::HTTP, request.path contains the path + query string
      request_target = request.path

      sign_data = Formatter.request(method.to_s.upcase, request_target, timestamp, nonce, body_str)
      signature = Crypto::Rsa.sign(sign_data, @config[:private_key])

      # Set authorization header
      authorization = Formatter.authorization(
        @config[:mchid],
        nonce,
        signature,
        timestamp,
        @config[:serial]
      )

      request['Authorization'] = authorization
      request['Wechatpay-Serial'] = @config[:serial]
    end

    def set_v2_headers(request, method, uri, options)
      # V2 API uses different authentication method
      # Implementation would go here based on v2 requirements
    end

    def parse_response(response)
      # Handle compressed response body
      body = decompress_response_body(response)
      
      case response.code.to_i
      when 200..299
        body.empty? ? {} : JSON.parse(body)
      when 400..499, 500..599
        error_body = body.empty? ? '{}' : body
        raise Exception::WeChatPayException, "HTTP #{response.code}: #{error_body}"
      else
        raise Exception::WeChatPayException, "Unexpected HTTP response: #{response.code}"
      end
    end

    def build_user_agent
      format(
        WECHATPAY_USER_AGENT_FORMAT,
        WeChatPay::VERSION,
        RUBY_PLATFORM,
        RUBY_VERSION
      )
    end

    def decompress_response_body(response)
      body = response.body
      encoding = response['Content-Encoding']
      
      # Return original body if no compression is indicated
      return body unless encoding
      
      # Skip decompression for empty or very short bodies
      return body if body.nil? || body.length < 10

      case encoding.downcase
      when 'gzip'
        begin
          # Check for gzip magic header (1f 8b)
          return body unless body.bytes[0..1] == [0x1f, 0x8b]
          Zlib::GzipReader.new(StringIO.new(body)).read
        rescue Zlib::Error => e
          # If decompression fails, return original body
          # This handles cases where content is not actually compressed
          puts "Warning: Gzip decompression failed: #{e.message}" if ENV['DEBUG']
          body
        end
      when 'deflate'
        begin
          Zlib::Inflate.inflate(body)
        rescue Zlib::Error => e
          # If decompression fails, return original body
          puts "Warning: Deflate decompression failed: #{e.message}" if ENV['DEBUG']
          body
        end
      else
        body
      end
    end

    def with_defaults(config)
      raise TypeError, 'config must be a Hash' if config.nil?

      DEFAULT_CONFIG.merge(config.transform_keys(&:to_sym))
    end

    def build_v2_client
      {
        base_url: @config[:base_url_v2]
      }
    end

    def build_v3_client
      {
        base_url: @config[:base_url_v3]
      }
    end

    def verify_signature(sign_body, body)
      # Extract signature
      timestamp = sign_body[:timestamp]
      nonce = sign_body[:nonce]
      signature = sign_body[:signature]
      serial = sign_body[:serial]

      return unless timestamp && nonce && signature && serial

      # Get platform certificate for verification
      cert = @config[:certs][serial]
      return unless cert

      # Verify signature
      sign_data = Formatter.response(timestamp, nonce, body)
      return if Crypto::Rsa.verify(sign_data, signature, cert)

      raise Exception::WeChatPayException, 'Signature verification failed'
    end
  end
end
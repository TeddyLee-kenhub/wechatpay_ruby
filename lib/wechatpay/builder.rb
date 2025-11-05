# frozen_string_literal: true

require_relative 'client_decorator'

module WeChatPay
  # Chainable builder for sending HTTP requests
  class Builder
    attr_reader :client, :path_segments

    def initialize(path_segments = [], client = nil)
      @path_segments = path_segments
      @client = client
    end

    # Factory method to create a new builder instance
    #
    # @param [Hash] config - Configuration for ClientDecorator
    # @return [Builder] New builder instance
    def self.factory(config = {})
      client = ClientDecorator.new(config)
      new([], client)
    end

    # Chain URI segments
    #
    # @param [String] segment - URI segment to add
    # @return [Builder] New builder instance with added segment
    def chain(segment)
      new_segments = @path_segments + [segment.to_s]
      Builder.new(new_segments, @client)
    end

    # Handle dynamic method calls for chaining
    #
    # @param [Symbol] method_name - Method name (becomes URI segment)
    # @param [Array] args - Arguments (not used in chaining)
    # @return [Builder] New builder instance with method name as segment
    def method_missing(method_name, *args, &block)
      # Convert method name to URI segment (CamelCase to kebab-case)
      segment = method_name.to_s.gsub(/([A-Z])/, '_\1').downcase.gsub(/^_/, '')
      chain(segment)
    end

    def respond_to_missing?(method_name, include_private = false)
      true
    end

    # Build the full URI path
    #
    # @return [String] The constructed URI path
    def uri_path
      @path_segments.join('/')
    end

    def sign_jsapi(package, app_id)
      @client.sign_jsapi_request(package, app_id)
    end

    # Verify response signature
    #
    # @param [Hash] response - HTTP response object
    # @return [Boolean] True if signature is valid
    def verify_webhook_signature(request)
      @client.verify_request_signature(request)
    end

    # Send GET request
    #
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def get(options = {})
      @client.get(uri_path, options)
    end

    # Send POST request
    #
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def post(options = {})
      @client.post(uri_path, options)
    end

    # Send PUT request
    #
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def put(options = {})
      @client.put(uri_path, options)
    end

    # Send PATCH request
    #
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def patch(options = {})
      @client.patch(uri_path, options)
    end

    # Send DELETE request
    #
    # @param [Hash] options - Request options
    # @return [Hash] Response data
    def delete(options = {})
      @client.delete(uri_path, options)
    end

    # Async support (placeholder for future implementation)
    def get_async(options = {})
      # Future: return a promise-like object
      get(options)
    end

    def post_async(options = {})
      # Future: return a promise-like object
      post(options)
    end

    def put_async(options = {})
      # Future: return a promise-like object
      put(options)
    end

    def patch_async(options = {})
      # Future: return a promise-like object
      patch(options)
    end

    def delete_async(options = {})
      # Future: return a promise-like object
      delete(options)
    end

    # Provide v2 and v3 convenience accessors
    def v2
      chain('v2')
    end

    def v3
      chain('v3')
    end
  end
end

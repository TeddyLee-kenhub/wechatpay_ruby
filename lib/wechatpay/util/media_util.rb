# frozen_string_literal: true

require 'digest'
require 'base64'

module WeChatPay
  module Util
    # Media utility methods for handling file uploads
    class MediaUtil
      class << self
        # Calculate file hash
        #
        # @param [String] file_path - Path to file
        # @param [String] algorithm - Hash algorithm (md5, sha1, sha256)
        # @return [String] File hash in hex format
        def file_hash(file_path, algorithm = 'sha256')
          content = File.binread(file_path)

          case algorithm.downcase
          when 'md5'
            Digest::MD5.hexdigest(content)
          when 'sha1'
            Digest::SHA1.hexdigest(content)
          when 'sha256'
            Digest::SHA256.hexdigest(content)
          else
            raise ArgumentError, "Unsupported algorithm: #{algorithm}"
          end
        end

        # Get file mime type
        #
        # @param [String] file_path - Path to file
        # @return [String] MIME type
        def mime_type(file_path)
          extension = File.extname(file_path).downcase

          case extension
          when '.jpg', '.jpeg'
            'image/jpeg'
          when '.png'
            'image/png'
          when '.gif'
            'image/gif'
          when '.pdf'
            'application/pdf'
          when '.txt'
            'text/plain'
          when '.json'
            'application/json'
          when '.xml'
            'application/xml'
          when '.zip'
            'application/zip'
          else
            'application/octet-stream'
          end
        end

        # Encode file to base64
        #
        # @param [String] file_path - Path to file
        # @return [String] Base64 encoded content
        def encode_base64(file_path)
          content = File.binread(file_path)
          Base64.strict_encode64(content)
        end

        # Decode base64 to file
        #
        # @param [String] base64_content - Base64 encoded content
        # @param [String] output_path - Output file path
        def decode_base64_to_file(base64_content, output_path)
          content = Base64.strict_decode64(base64_content)
          File.binwrite(output_path, content)
        end

        # Get file size
        #
        # @param [String] file_path - Path to file
        # @return [Integer] File size in bytes
        def file_size(file_path)
          File.size(file_path)
        end

        # Check if file exists and readable
        #
        # @param [String] file_path - Path to file
        # @return [Boolean] True if file is accessible
        def file_accessible?(file_path)
          File.exist?(file_path) && File.readable?(file_path)
        end
      end
    end
  end
end

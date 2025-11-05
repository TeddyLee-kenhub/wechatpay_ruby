# frozen_string_literal: true

require 'rexml/document'
require 'json'

module WeChatPay
  # Transform data between different formats
  class Transformer
    class << self
      # Convert hash to XML string
      #
      # @param [Hash] hash - Hash to convert
      # @param [String] root - Root element name
      # @return [String] XML string
      def hash_to_xml(hash, root = 'xml')
        doc = REXML::Document.new
        root_element = doc.add_element(root)

        hash_to_xml_recursive(hash, root_element)

        output = String.new
        doc.write(output, 0)
        output
      end

      # Convert XML string to hash
      #
      # @param [String] xml - XML string to parse
      # @return [Hash] Parsed hash
      def xml_to_hash(xml)
        doc = REXML::Document.new(xml)
        xml_element_to_hash(doc.root)
      end

      # Convert hash to query string
      #
      # @param [Hash] hash - Hash to convert
      # @return [String] Query string
      def hash_to_query_string(hash)
        Formatter.query_string_like(hash)
      end

      # Parse query string to hash
      #
      # @param [String] query_string - Query string to parse
      # @return [Hash] Parsed hash
      def query_string_to_hash(query_string)
        require 'uri'
        params = {}
        query_string.split('&').each do |param|
          key, value = param.split('=', 2)
          params[URI.decode_www_form_component(key)] = URI.decode_www_form_component(value) if key && value
        end
        params
      end

      private

      def hash_to_xml_recursive(hash, parent_element)
        hash.each do |key, value|
          element = parent_element.add_element(key.to_s)

          case value
          when Hash
            hash_to_xml_recursive(value, element)
          when Array
            value.each do |item|
              if item.is_a?(Hash)
                item_element = element.add_element('item')
                hash_to_xml_recursive(item, item_element)
              else
                item_element = element.add_element('item')
                item_element.text = item.to_s
              end
            end
          else
            element.text = value.to_s
          end
        end
      end

      def xml_element_to_hash(element)
        return element.text || '' if element.elements.empty?

        result = {}
        element.elements.each do |child|
          key = child.name
          value = xml_element_to_hash(child)

          if result[key]
            # Convert to array if multiple elements with same name
            result[key] = [result[key]] unless result[key].is_a?(Array)
            result[key] << value
          else
            result[key] = value
          end
        end

        result
      end
    end
  end
end

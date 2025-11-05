# frozen_string_literal: true

require 'openssl'

module WeChatPay
  module Util
    # PEM utility methods
    class PemUtil
      class << self
        # Load certificate from file or string
        #
        # @param [String] pem - PEM content or file path
        # @return [OpenSSL::X509::Certificate] Certificate object
        def load_certificate(pem)
          content = pem.start_with?('file://') ? File.read(pem.sub('file://', '')) : pem
          OpenSSL::X509::Certificate.new(content)
        end

        # Get certificate serial number
        #
        # @param [OpenSSL::X509::Certificate, String] cert - Certificate object or PEM string
        # @return [String] Serial number in hex format
        def get_serial_number(cert)
          certificate = cert.is_a?(OpenSSL::X509::Certificate) ? cert : load_certificate(cert)
          certificate.serial.to_s(16).upcase
        end

        # Get certificate subject
        #
        # @param [OpenSSL::X509::Certificate, String] cert - Certificate object or PEM string
        # @return [String] Certificate subject
        def get_subject(cert)
          certificate = cert.is_a?(OpenSSL::X509::Certificate) ? cert : load_certificate(cert)
          certificate.subject.to_s
        end

        # Get certificate issuer
        #
        # @param [OpenSSL::X509::Certificate, String] cert - Certificate object or PEM string
        # @return [String] Certificate issuer
        def get_issuer(cert)
          certificate = cert.is_a?(OpenSSL::X509::Certificate) ? cert : load_certificate(cert)
          certificate.issuer.to_s
        end

        # Check if certificate is expired
        #
        # @param [OpenSSL::X509::Certificate, String] cert - Certificate object or PEM string
        # @return [Boolean] True if expired
        def expired?(cert)
          certificate = cert.is_a?(OpenSSL::X509::Certificate) ? cert : load_certificate(cert)
          certificate.not_after < Time.now
        end

        # Check if certificate is valid at a specific time
        #
        # @param [OpenSSL::X509::Certificate, String] cert - Certificate object or PEM string
        # @param [Time] time - Time to check validity (defaults to current time)
        # @return [Boolean] True if valid at the specified time
        def valid_at?(cert, time = Time.now)
          certificate = cert.is_a?(OpenSSL::X509::Certificate) ? cert : load_certificate(cert)
          time >= certificate.not_before && time <= certificate.not_after
        end

        # Get certificate expiration date
        #
        # @param [OpenSSL::X509::Certificate, String] cert - Certificate object or PEM string
        # @return [Time] Expiration date
        def expiration_date(cert)
          certificate = cert.is_a?(OpenSSL::X509::Certificate) ? cert : load_certificate(cert)
          certificate.not_after
        end
      end
    end
  end
end

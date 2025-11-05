# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Util::PemUtil do
  let(:private_key) { OpenSSL::PKey::RSA.generate(2048) }
  let(:certificate) do
    cert = OpenSSL::X509::Certificate.new
    cert.version = 2
    cert.serial = 1
    cert.subject = OpenSSL::X509::Name.parse('/CN=Test Certificate/O=Test Organization')
    cert.issuer = cert.subject
    cert.public_key = private_key.public_key
    cert.not_before = Time.now
    cert.not_after = Time.now + 365 * 24 * 60 * 60 # 1 year
    cert.sign(private_key, OpenSSL::Digest.new('SHA256'))
    cert
  end
  let(:certificate_pem) { certificate.to_pem }

  describe '.load_certificate' do
    it 'loads certificate from PEM string' do
      result = described_class.load_certificate(certificate_pem)

      expect(result).to be_a(OpenSSL::X509::Certificate)
      expect(result.subject.to_s).to eq(certificate.subject.to_s)
    end

    it 'loads certificate from file path with file:// prefix' do
      temp_file = '/tmp/test_cert.pem'
      File.write(temp_file, certificate_pem)

      begin
        result = described_class.load_certificate("file://#{temp_file}")

        expect(result).to be_a(OpenSSL::X509::Certificate)
        expect(result.subject.to_s).to eq(certificate.subject.to_s)
      ensure
        File.delete(temp_file) if File.exist?(temp_file)
      end
    end

    it 'raises error for invalid PEM' do
      invalid_pem = 'invalid certificate data'
      expect { described_class.load_certificate(invalid_pem) }.to raise_error(OpenSSL::X509::CertificateError)
    end

    it 'raises error for non-existent file' do
      expect { described_class.load_certificate('file:///non/existent/file.pem') }.to raise_error(Errno::ENOENT)
    end
  end

  describe '.get_serial_number' do
    it 'extracts serial number from certificate object' do
      result = described_class.get_serial_number(certificate)

      expect(result).to be_a(String)
      expect(result).to eq('01') # Our test certificate has serial = 1 in hex format
    end

    it 'extracts serial number from PEM string' do
      result = described_class.get_serial_number(certificate_pem)

      expect(result).to be_a(String)
      expect(result).to eq('01')
    end

    it 'returns hex format for larger serial numbers' do
      large_serial_cert = certificate.dup
      large_serial_cert.serial = 255

      result = described_class.get_serial_number(large_serial_cert)
      expect(result).to eq('FF')
    end

    it 'handles zero serial number' do
      zero_serial_cert = certificate.dup
      zero_serial_cert.serial = 0

      result = described_class.get_serial_number(zero_serial_cert)
      expect(result).to eq('0')
    end
  end

  describe '.get_subject' do
    it 'extracts subject from certificate object' do
      result = described_class.get_subject(certificate)

      expect(result).to be_a(String)
      expect(result).to include('CN=Test Certificate')
      expect(result).to include('O=Test Organization')
    end

    it 'extracts subject from PEM string' do
      result = described_class.get_subject(certificate_pem)

      expect(result).to be_a(String)
      expect(result).to include('CN=Test Certificate')
      expect(result).to include('O=Test Organization')
    end
  end

  describe '.get_issuer' do
    it 'extracts issuer from certificate object' do
      result = described_class.get_issuer(certificate)

      expect(result).to be_a(String)
      expect(result).to include('CN=Test Certificate')
      expect(result).to include('O=Test Organization')
    end

    it 'extracts issuer from PEM string' do
      result = described_class.get_issuer(certificate_pem)

      expect(result).to be_a(String)
      expect(result).to include('CN=Test Certificate')
      expect(result).to include('O=Test Organization')
    end

    it 'handles different issuer than subject' do
      # Create a certificate with different issuer
      different_issuer_cert = certificate.dup
      different_issuer_cert.issuer = OpenSSL::X509::Name.parse('/CN=Different Issuer/O=CA Organization')
      different_issuer_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      subject_result = described_class.get_subject(different_issuer_cert)
      issuer_result = described_class.get_issuer(different_issuer_cert)

      expect(subject_result).to include('CN=Test Certificate')
      expect(issuer_result).to include('CN=Different Issuer')
      expect(subject_result).not_to eq(issuer_result)
    end
  end

  describe '.expired?' do
    it 'returns false for valid certificate' do
      result = described_class.expired?(certificate)
      expect(result).to be false
    end

    it 'returns false for certificate from PEM string' do
      result = described_class.expired?(certificate_pem)
      expect(result).to be false
    end

    it 'returns true for expired certificate' do
      expired_cert = certificate.dup
      expired_cert.not_before = Time.now - 2 * 365 * 24 * 60 * 60 # 2 years ago
      expired_cert.not_after = Time.now - 365 * 24 * 60 * 60 # 1 year ago
      expired_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      result = described_class.expired?(expired_cert)
      expect(result).to be true
    end

    it 'returns false for certificate that starts in the future' do
      future_cert = certificate.dup
      future_cert.not_before = Time.now + 24 * 60 * 60 # 1 day in future
      future_cert.not_after = Time.now + 2 * 365 * 24 * 60 * 60 # 2 years in future
      future_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      # Certificate not yet valid, but not expired
      result = described_class.expired?(future_cert)
      expect(result).to be false
    end
  end

  describe '.valid_at?' do
    it 'returns true for currently valid certificate' do
      result = described_class.valid_at?(certificate)
      expect(result).to be true
    end

    it 'returns true for certificate valid at specific time' do
      specific_time = Time.now + 30 * 24 * 60 * 60 # 30 days from now
      result = described_class.valid_at?(certificate, specific_time)
      expect(result).to be true
    end

    it 'returns false for certificate not yet valid' do
      future_cert = certificate.dup
      future_cert.not_before = Time.now + 24 * 60 * 60 # 1 day in future
      future_cert.not_after = Time.now + 2 * 365 * 24 * 60 * 60
      future_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      result = described_class.valid_at?(future_cert)
      expect(result).to be false
    end

    it 'returns false for expired certificate' do
      expired_cert = certificate.dup
      expired_cert.not_before = Time.now - 2 * 365 * 24 * 60 * 60
      expired_cert.not_after = Time.now - 365 * 24 * 60 * 60
      expired_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      result = described_class.valid_at?(expired_cert)
      expect(result).to be false
    end

    it 'works with PEM string input' do
      result = described_class.valid_at?(certificate_pem)
      expect(result).to be true
    end
  end

  describe 'edge cases' do
    it 'handles certificate with very large serial number' do
      large_serial = 2**128 - 1 # Very large number
      large_serial_cert = certificate.dup
      large_serial_cert.serial = large_serial

      result = described_class.get_serial_number(large_serial_cert)
      expect(result).to be_a(String)
      expect(result.length).to be > 10
    end

    it 'handles certificate with empty subject components' do
      minimal_cert = certificate.dup
      minimal_cert.subject = OpenSSL::X509::Name.parse('/CN=')
      minimal_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      result = described_class.get_subject(minimal_cert)
      expect(result).to be_a(String)
    end

    it 'handles certificate with special characters in subject' do
      special_cert = certificate.dup
      special_cert.subject = OpenSSL::X509::Name.parse('/CN=测试证书/O=Test Org (Special)')
      special_cert.sign(private_key, OpenSSL::Digest.new('SHA256'))

      subject = described_class.get_subject(special_cert)
      # OpenSSL returns escaped UTF-8 in hex format
      expect(subject).to include('\\xE6\\xB5\\x8B\\xE8\\xAF\\x95\\xE8\\xAF\\x81\\xE4\\xB9\\xA6')
      expect(subject).to include('Test Org')
    end
  end
end

# frozen_string_literal: true

require 'spec_helper'

RSpec.describe WeChatPay::Util::MediaUtil do
  let(:test_file_path) { '/tmp/test_media_file.txt' }
  let(:test_content) { 'Hello, WeChat Pay! This is test file content.' }

  before do
    File.write(test_file_path, test_content)
  end

  after do
    File.delete(test_file_path) if File.exist?(test_file_path)
  end

  describe '.file_hash' do
    it 'calculates SHA256 hash by default' do
      result = described_class.file_hash(test_file_path)

      expect(result).to be_a(String)
      expect(result.length).to eq(64) # SHA256 produces 64 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'calculates MD5 hash when specified' do
      result = described_class.file_hash(test_file_path, 'md5')

      expect(result).to be_a(String)
      expect(result.length).to eq(32) # MD5 produces 32 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'calculates SHA1 hash when specified' do
      result = described_class.file_hash(test_file_path, 'sha1')

      expect(result).to be_a(String)
      expect(result.length).to eq(40) # SHA1 produces 40 character hex string
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'calculates SHA256 hash when specified' do
      result = described_class.file_hash(test_file_path, 'sha256')

      expect(result).to be_a(String)
      expect(result.length).to eq(64)
      expect(result).to match(/\A[0-9a-f]+\z/)
    end

    it 'is case insensitive for algorithm parameter' do
      result_lower = described_class.file_hash(test_file_path, 'sha256')
      result_upper = described_class.file_hash(test_file_path, 'SHA256')
      result_mixed = described_class.file_hash(test_file_path, 'ShA256')

      expect(result_lower).to eq(result_upper)
      expect(result_upper).to eq(result_mixed)
    end

    it 'produces consistent results for same file' do
      result1 = described_class.file_hash(test_file_path)
      result2 = described_class.file_hash(test_file_path)

      expect(result1).to eq(result2)
    end

    it 'produces different hashes for different files' do
      another_file = '/tmp/another_test_file.txt'
      File.write(another_file, 'Different content')

      begin
        result1 = described_class.file_hash(test_file_path)
        result2 = described_class.file_hash(another_file)

        expect(result1).not_to eq(result2)
      ensure
        File.delete(another_file) if File.exist?(another_file)
      end
    end

    it 'handles binary files' do
      binary_file = '/tmp/binary_file.bin'
      binary_content = "\x00\x01\x02\xFF\xFE\xFD"
      File.binwrite(binary_file, binary_content)

      begin
        result = described_class.file_hash(binary_file)
        expect(result).to be_a(String)
        expect(result.length).to eq(64)
      ensure
        File.delete(binary_file) if File.exist?(binary_file)
      end
    end

    it 'handles empty files' do
      empty_file = '/tmp/empty_file.txt'
      File.write(empty_file, '')

      begin
        result = described_class.file_hash(empty_file)
        expect(result).to be_a(String)
        expect(result.length).to eq(64)
      ensure
        File.delete(empty_file) if File.exist?(empty_file)
      end
    end

    it 'raises error for unsupported algorithm' do
      expect do
        described_class.file_hash(test_file_path, 'unsupported')
      end.to raise_error(ArgumentError, /Unsupported algorithm/)
    end

    it 'raises error for non-existent file' do
      expect { described_class.file_hash('/non/existent/file.txt') }.to raise_error(Errno::ENOENT)
    end
  end

  describe '.mime_type' do
    it 'detects JPEG image type' do
      expect(described_class.mime_type('image.jpg')).to eq('image/jpeg')
      expect(described_class.mime_type('photo.jpeg')).to eq('image/jpeg')
      expect(described_class.mime_type('IMAGE.JPG')).to eq('image/jpeg') # Case insensitive
    end

    it 'detects PNG image type' do
      expect(described_class.mime_type('image.png')).to eq('image/png')
      expect(described_class.mime_type('LOGO.PNG')).to eq('image/png')
    end

    it 'detects GIF image type' do
      expect(described_class.mime_type('animation.gif')).to eq('image/gif')
      expect(described_class.mime_type('MEME.GIF')).to eq('image/gif')
    end

    it 'detects PDF document type' do
      expect(described_class.mime_type('document.pdf')).to eq('application/pdf')
      expect(described_class.mime_type('REPORT.PDF')).to eq('application/pdf')
    end

    it 'detects plain text type' do
      expect(described_class.mime_type('readme.txt')).to eq('text/plain')
      expect(described_class.mime_type('LOG.TXT')).to eq('text/plain')
    end

    it 'detects JSON type' do
      expect(described_class.mime_type('config.json')).to eq('application/json')
      expect(described_class.mime_type('DATA.JSON')).to eq('application/json')
    end

    it 'detects XML type' do
      expect(described_class.mime_type('config.xml')).to eq('application/xml')
      expect(described_class.mime_type('SITEMAP.XML')).to eq('application/xml')
    end

    it 'detects ZIP archive type' do
      expect(described_class.mime_type('archive.zip')).to eq('application/zip')
      expect(described_class.mime_type('BACKUP.ZIP')).to eq('application/zip')
    end

    it 'returns default type for unknown extensions' do
      expect(described_class.mime_type('unknown.xyz')).to eq('application/octet-stream')
      expect(described_class.mime_type('file.unknown')).to eq('application/octet-stream')
    end

    it 'handles files without extension' do
      expect(described_class.mime_type('filename')).to eq('application/octet-stream')
    end

    it 'handles paths with directories' do
      expect(described_class.mime_type('/path/to/image.jpg')).to eq('image/jpeg')
      expect(described_class.mime_type('../relative/path/document.pdf')).to eq('application/pdf')
    end

    it 'handles complex file names' do
      expect(described_class.mime_type('my-file.name.with.dots.jpg')).to eq('image/jpeg')
      expect(described_class.mime_type('file_with_underscores.png')).to eq('image/png')
    end
  end

  describe '.file_size' do
    it 'returns file size in bytes' do
      result = described_class.file_size(test_file_path)

      expect(result).to be_a(Integer)
      expect(result).to eq(test_content.bytesize)
    end

    it 'returns 0 for empty files' do
      empty_file = '/tmp/empty_test.txt'
      File.write(empty_file, '')

      begin
        result = described_class.file_size(empty_file)
        expect(result).to eq(0)
      ensure
        File.delete(empty_file) if File.exist?(empty_file)
      end
    end

    it 'handles large files' do
      large_file = '/tmp/large_test.txt'
      large_content = 'A' * 10_000 # 10KB content
      File.write(large_file, large_content)

      begin
        result = described_class.file_size(large_file)
        expect(result).to eq(10_000)
      ensure
        File.delete(large_file) if File.exist?(large_file)
      end
    end

    it 'raises error for non-existent file' do
      expect { described_class.file_size('/non/existent/file.txt') }.to raise_error(Errno::ENOENT)
    end
  end

  describe '.encode_base64' do
    it 'encodes file content to base64' do
      result = described_class.encode_base64(test_file_path)

      expect(result).to be_a(String)
      decoded = Base64.strict_decode64(result)
      expect(decoded).to eq(test_content)
    end

    it 'handles binary files' do
      binary_file = '/tmp/binary_test.bin'
      binary_content = "\x00\x01\x02\xFF\xFE\xFD"
      File.binwrite(binary_file, binary_content)

      begin
        result = described_class.encode_base64(binary_file)
        decoded = Base64.strict_decode64(result)
        expect(decoded.dup.force_encoding('ASCII-8BIT')).to eq(binary_content.dup.force_encoding('ASCII-8BIT'))
      ensure
        File.delete(binary_file) if File.exist?(binary_file)
      end
    end

    it 'handles empty files' do
      empty_file = '/tmp/empty_encode_test.txt'
      File.write(empty_file, '')

      begin
        result = described_class.encode_base64(empty_file)
        expect(result).to eq('')
      ensure
        File.delete(empty_file) if File.exist?(empty_file)
      end
    end
  end

  describe '.decode_base64_to_file' do
    let(:output_file) { '/tmp/decoded_output.txt' }

    after do
      File.delete(output_file) if File.exist?(output_file)
    end

    it 'decodes base64 content to file' do
      base64_content = Base64.strict_encode64(test_content)
      described_class.decode_base64_to_file(base64_content, output_file)

      expect(File.exist?(output_file)).to be true
      decoded_content = File.read(output_file)
      expect(decoded_content).to eq(test_content)
    end

    it 'handles empty base64 content' do
      described_class.decode_base64_to_file('', output_file)

      expect(File.exist?(output_file)).to be true
      expect(File.size(output_file)).to eq(0)
    end

    it 'handles binary content' do
      binary_content = "\x00\x01\x02\xFF\xFE\xFD"
      base64_content = Base64.strict_encode64(binary_content)
      described_class.decode_base64_to_file(base64_content, output_file)

      decoded_content = File.binread(output_file)
      expect(decoded_content.dup.force_encoding('ASCII-8BIT')).to eq(binary_content.dup.force_encoding('ASCII-8BIT'))
    end
  end

  describe '.file_accessible?' do
    it 'returns true for existing readable file' do
      result = described_class.file_accessible?(test_file_path)
      expect(result).to be true
    end

    it 'returns false for non-existent file' do
      result = described_class.file_accessible?('/non/existent/file.txt')
      expect(result).to be false
    end

    it 'handles directory path' do
      result = described_class.file_accessible?('/tmp')
      expect(result).to be true # Directory exists and is readable
    end
  end

  describe 'integration tests' do
    it 'works with real image file characteristics' do
      # Simulate a small JPEG file
      jpeg_file = '/tmp/test.jpg'
      jpeg_content = "\xFF\xD8\xFF\xE0" + 'fake jpeg content' # JPEG magic bytes + content
      File.binwrite(jpeg_file, jpeg_content)

      begin
        mime_type = described_class.mime_type(jpeg_file)
        file_hash = described_class.file_hash(jpeg_file)
        file_size = described_class.file_size(jpeg_file)

        expect(mime_type).to eq('image/jpeg')
        expect(file_hash).to be_a(String)
        expect(file_hash.length).to eq(64)
        expect(file_size).to eq(jpeg_content.bytesize)
      ensure
        File.delete(jpeg_file) if File.exist?(jpeg_file)
      end
    end

    it 'handles file operations consistently' do
      # Test that multiple operations on same file are consistent
      hash1 = described_class.file_hash(test_file_path)
      size1 = described_class.file_size(test_file_path)

      # Operations should not modify file
      hash2 = described_class.file_hash(test_file_path)
      size2 = described_class.file_size(test_file_path)

      expect(hash1).to eq(hash2)
      expect(size1).to eq(size2)
    end
  end
end

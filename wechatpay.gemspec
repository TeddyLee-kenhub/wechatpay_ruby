# frozen_string_literal: true

require_relative 'lib/wechatpay/version'

Gem::Specification.new do |spec|
  spec.name = 'wechatpay'
  spec.version = WeChatPay::VERSION
  spec.authors = ['Teddy']
  spec.email = ['teddy.leo.zz@gmail.com']

  spec.summary = 'Ruby SDK for WeChat Pay OpenAPI'
  spec.description = 'A Ruby SDK for WeChat Pay OpenAPI v2 & v3, supporting chainable requests, crypto operations, and signature verification'
  spec.homepage = 'https://github.com/teddyleozz/wechatpay-ruby'
  spec.license = 'Apache-2.0'
  spec.required_ruby_version = '>= 2.6.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = 'https://github.com/teddyleozz/wechatpay-ruby'
  spec.metadata['changelog_uri'] = 'https://github.com/teddyleozz/wechatpay-ruby/blob/main/CHANGELOG.md'

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z 2>/dev/null`.split("\x0").reject do |f|
      (f == __FILE__) || f.match(%r{\A(?:(?:bin|test|spec|features)/|\.(?:git|travis|circleci)|appveyor)})
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  # Runtime dependencies
  spec.add_dependency 'rexml', '~> 3.2'

  # Development dependencies
  spec.add_development_dependency 'rake', '~> 13.0'
  spec.add_development_dependency 'rspec', '~> 3.0'
  spec.add_development_dependency 'rubocop', '~> 1.21'

  # For more information and examples about making a new gem, check out our
  # guide at: https://bundler.io/guides/creating_gem.html
end

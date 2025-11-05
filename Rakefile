# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

task default: %i[spec rubocop]

desc 'Run console with the gem loaded'
task :console do
  require 'bundler/setup'
  require 'wechatpay'
  require 'irb'
  IRB.start
end

desc 'Run example usage script'
task :example do
  load 'examples/basic_usage.rb'
end

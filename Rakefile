# frozen_string_literal: true

require 'rake/clean'

task :default => :test
task :test do
  exec 'ruby test/run.rb'
end

task :release do
  require_relative './lib/invent/version'
  version = Invent::VERSION

  puts 'Building invent...'
  `gem build invent.gemspec`

  puts "Pushing invent #{version}..."
  `gem push invent-#{version}.gem`

  puts "Cleaning up..."
  `rm *.gem`
end

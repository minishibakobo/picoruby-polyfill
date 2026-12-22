load File.expand_path("../generated/polyfillability/boot.rb", __dir__)
environment = ENV.to_hash
ENV["BUNDLE_GEMFILE"] = File.expand_path("../../Gemfile", __dir__)
require "bundler/setup"
ENV.replace(environment)

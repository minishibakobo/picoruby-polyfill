module Concurrent
  module Utility
    module EngineDetector
      def on_cruby? = RUBY_ENGINE == "ruby" || RUBY_ENGINE == "mruby"

      def on_jruby? = RUBY_ENGINE == "jruby"

      def on_truffleruby? = RUBY_ENGINE == "truffleruby"

      def on_windows? = !(RbConfig::CONFIG["host_os"] =~ /mswin|mingw|cygwin/).nil?

      def on_osx? = !(RbConfig::CONFIG["host_os"] =~ /darwin|mac os/).nil?

      def on_linux? = !(RbConfig::CONFIG["host_os"] =~ /linux/).nil?

      def ruby_version(version = RUBY_VERSION, comparison, major, minor, patch)
        result = (version.split(".").map(&:to_i) <=> [major, minor, patch])
        comparisons = { :== => [0],
                        :>= => [1, 0],
                        :<= => [-1, 0],
                        :> => [1],
                        :< => [-1] }
        comparisons.fetch(comparison).include? result
      end
    end
  end

  extend Utility::EngineDetector
end

module Skiptrace
  POLYFILL_DIRECTORY = "#{__dir__}/"
  WRITTEN_IN_RUBY = {}
  private_constant :POLYFILL_DIRECTORY, :WRITTEN_IN_RUBY

  def self.current_bindings
    __without_core_methods(FrameNative.bindings)
  end

  def self.__without_core_methods(bindings)
    bindings.reject do |binding|
      path = binding.source_location.to_a[0].to_s
      WRITTEN_IN_RUBY[path] = __core_method_file?(path) unless WRITTEN_IN_RUBY.key?(path)
      WRITTEN_IN_RUBY[path]
    end
  end

  def self.__core_method_file?(path)
    path.empty? || path.start_with?(POLYFILL_DIRECTORY) || (path.end_with?(".rb") && !path.include?("/") && !File.exist?(path))
  end

  def self.__record(exception)
    return if exception.frozen? || exception.instance_variable_defined?(:@__bindings)
    exception.instance_variable_set(:@__bindings, FrameNative.bindings)
  end

  private_class_method :__core_method_file?, :__record
end

class Exception
  def bindings
    @__bindings ? Skiptrace.__without_core_methods(@__bindings) : []
  end
end

PicorubyPolyfillRaise.on_raise = Skiptrace.method(:__record)

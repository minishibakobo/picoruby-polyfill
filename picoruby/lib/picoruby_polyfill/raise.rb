module PicorubyPolyfillRaise
  BACKTRACE_MESSAGE = "backtrace must be an Array of String or an Array of Thread::Backtrace::Location"

  class << self
    attr_accessor :on_raise
  end

  def self.locations?(trace)
    Array === trace && !trace.empty? && trace.all? { |line| Thread::Backtrace::Location === line }
  end

  def self.backtrace_error(trace)
    return nil if String === trace
    return nil if Array === trace && (trace.all? { |line| String === line } || locations?(trace))
    TypeError.new(BACKTRACE_MESSAGE)
  end

  def self.exception_from(args)
    first = args[0]
    if args.size == 1
      return RuntimeError.new(first) if String === first
      return TypeError.new("exception class/object expected") unless first.respond_to?(:exception)
      made = first.exception
    else
      return TypeError.new("exception class/object expected") unless first.respond_to?(:exception)
      made = first.exception(args[1])
    end
    Exception === made ? made : TypeError.new("exception object expected")
  end
end

class Exception
  alias __set_backtrace_of_array set_backtrace

  def set_backtrace(trace)
    return nil if trace.nil?
    error = PicorubyPolyfillRaise.backtrace_error(trace)
    raise error.class, error.message, caller_locations if error
    return __set_locations(trace) if PicorubyPolyfillRaise.locations?(trace)
    @__backtrace_locations = backtrace_locations
    result = __set_backtrace_of_array(String === trace ? [trace] : trace)
    @__backtrace_given = true
    result
  end

  def __set_locations(locations)
    lines = locations.map(&:to_s)
    __set_backtrace_of_array(lines)
    @__backtrace_locations = locations
    @__backtrace_given = true
    lines
  end

  def instance_variables
    super - [:@__backtrace_given, :@__backtrace_locations, :@__bindings]
  end
end

module Kernel
  alias __raise_without_backtrace raise

  def raise(*args, **opts)
    extra = opts.reject { |name, _| name == :cause }
    args << extra unless extra.empty?
    cause_given = opts.key?(:cause)
    if args.empty?
      exc = if cause_given
        cause_given = false
        ArgumentError.new("only cause is given with no arguments")
      elsif $!
        $!
      else
        RuntimeError.new("")
      end
    elsif args.size > 3
      exc = ArgumentError.new("wrong number of arguments (given #{args.size}, expected 0..3)")
    else
      exc = PicorubyPolyfillRaise.exception_from(args)
      if exc.is_a?(Exception) && args.size == 3 && !args[2].nil?
        error = PicorubyPolyfillRaise.backtrace_error(args[2])
        if error
          exc = error
        else
          exc.set_backtrace(args[2])
        end
      end
    end
    exc.__set_locations(caller_locations) if exc.backtrace.nil? && !exc.frozen?
    PicorubyPolyfillRaise.on_raise.call(exc) if PicorubyPolyfillRaise.on_raise && Exception === exc
    if cause_given
      __raise_without_backtrace(exc, cause: opts[:cause])
    else
      __raise_without_backtrace(exc)
    end
  end

  alias fail raise

  module_function :raise, :fail
end

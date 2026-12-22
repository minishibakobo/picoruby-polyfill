module PicorubyPolyfillBacktrace
  CORE_METHODS = "#{__dir__}/"

  def self.without_core_methods(locations)
    locations.reject { |location| location.path.start_with?(CORE_METHODS) }
  end

  def self.levels(locations)
    [locations.first] + without_core_methods(locations.drop(1))
  end

  def self.format(line)
    return line unless String === line
    return line if line.start_with?("(unknown):")
    if (match = /\A(.+?:\d+):in ([^'`].*)\z/.match(line))
      "#{match[1]}:in '#{match[2]}'"
    elsif /\A.+:\d+\z/.match?(line)
      "#{line}:in '<main>'"
    else
      line
    end
  end

  def self.format_all(lines)
    lines && lines.reject { |line| String === line && line.start_with?(CORE_METHODS) }.map { |line| format(line) }
  end

  def self.select(lines, args)
    if args.empty?
      start = 1
      length = nil
    elsif Range === args[0]
      return lines[args[0]]
    else
      start = args[0]
      length = args[1]
    end
    raise ArgumentError, "negative level (#{start})" if start < 0
    return nil if start > lines.size
    length.nil? ? lines[start..] : lines[start, length]
  end
end

module Kernel
  def caller(*args)
    lines = PicorubyPolyfillBacktrace.levels(__caller_locations_with_core_methods(1)).map(&:to_s)
    PicorubyPolyfillBacktrace.select(lines, args)
  end

  def caller_locations(*args)
    locations = PicorubyPolyfillBacktrace.levels(__caller_locations_with_core_methods(1))
    PicorubyPolyfillBacktrace.select(locations, args)
  end

  module_function :caller, :caller_locations
end

class Exception
  alias __backtrace_without_format backtrace

  def backtrace
    lines = __backtrace_without_format
    return lines if @__backtrace_given
    PicorubyPolyfillBacktrace.format_all(lines)
  end

  alias __backtrace_locations_of_vm backtrace_locations

  def backtrace_locations
    return @__backtrace_locations if @__backtrace_given || @__backtrace_locations
    locations = __backtrace_locations_of_vm
    locations = PicorubyPolyfillBacktrace.without_core_methods(locations) if locations
    @__backtrace_locations = locations if locations && !frozen?
    locations
  end
end

class Thread::Backtrace::Location
  alias __to_s_without_format to_s
  alias __label_without_main label
  alias __base_label_without_main base_label

  def to_s
    PicorubyPolyfillBacktrace.format(__to_s_without_format)
  end

  def inspect
    to_s.inspect
  end

  def label
    __label_without_main || "<main>"
  end

  def base_label
    __base_label_without_main || "<main>"
  end
end
